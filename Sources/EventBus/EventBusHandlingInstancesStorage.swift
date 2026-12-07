//
//  Copyright 2026 Sirius XM Radio LLC
//
//  Licensed under the Apache License, Version 2.0 (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//  http://www.apache.org/licenses/LICENSE-2.0
//
//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//  See the License for the specific language governing permissions and
//  limitations under the License.
//

import ConcurrencyExtras
import Foundation

final class EventBusHandlingInstancesStorage: Sendable {
    typealias EventType = Equatable & Sendable

    struct SerialHandlerRegistration: Sendable {
        fileprivate let id = UUID()
    }

    private struct HandlerTask: Sendable {
        let inputEventType: any EventType
        let serialInputEventSequenceIndex: EventSequenceIndex?
        let task: Task<Void, Never>
    }

    private struct State: Sendable {
        var handlerTasks: [UUID: HandlerTask] = [:]
        var serialHandlerEventTypes: [UUID: any EventType] = [:]
        var serialCancellationCutoffs: [UUID: EventSequenceIndex] = [:]
    }

    private let state = LockIsolated(State())

    func addHandling(task: Task<Void, Never>, for event: any EventType) -> UUID {
        let uuid = UUID()
        state.withValue { state in
            state.handlerTasks[uuid] = HandlerTask(
                inputEventType: event,
                serialInputEventSequenceIndex: nil,
                task: task
            )
        }
        return uuid
    }

    func registerSerialHandler<T: EventType>(for event: T) -> SerialHandlerRegistration {
        let registration = SerialHandlerRegistration()
        state.withValue { state in
            state.serialHandlerEventTypes[registration.id] = event
        }
        return registration
    }

    func unregisterSerialHandler(_ registration: SerialHandlerRegistration) {
        state.withValue { state in
            state.serialHandlerEventTypes[registration.id] = nil
            state.serialCancellationCutoffs[registration.id] = nil
        }
    }

    func addSerialHandling(
        for registration: SerialHandlerRegistration,
        at eventSequenceIndex: EventSequenceIndex,
        operation: @escaping @Sendable () async -> Void
    ) -> (handlerID: UUID, task: Task<Void, Never>)? {
        let uuid = UUID()
        return state.withValue { state in
            guard let registeredEventType = state.serialHandlerEventTypes[registration.id] else {
                return nil
            }
            if state.serialCancellationCutoffs[registration.id].map({ eventSequenceIndex <= $0 }) ?? false {
                return nil
            }

            // Task construction is non-blocking and does not call operation inline, though it may begin concurrently.
            // Keep this critical section limited to the cutoff check, task construction, and registration so that
            // admission remains atomic with cancellation.
            let task = Task {
                await operation()
            }
            state.handlerTasks[uuid] = HandlerTask(
                inputEventType: registeredEventType,
                serialInputEventSequenceIndex: eventSequenceIndex,
                task: task
            )
            return (uuid, task)
        }
    }

    func removeHandlingTask(with uuid: UUID) {
        state.withValue { $0.handlerTasks[uuid] = nil }
    }

    func cancelHandlingTasks<T: EventType>(
        for event: T,
        through cancellationCutoff: EventSequenceIndex
    ) {
        state.withValue { state in
            let matchingRegistrationIDs = state.serialHandlerEventTypes.compactMap { id, inputEventType in
                eventsMatch(inputEventType, event) ? id : nil
            }
            for id in matchingRegistrationIDs {
                state.serialCancellationCutoffs[id] = max(
                    state.serialCancellationCutoffs[id] ?? cancellationCutoff,
                    cancellationCutoff
                )
            }
            let matchingUUIDs = state.handlerTasks.compactMap { uuid, handlerTask in
                if eventsMatch(handlerTask.inputEventType, event),
                   handlerTask.serialInputEventSequenceIndex.map({ $0 <= cancellationCutoff }) ?? true
                {
                    return uuid
                }
                return nil
            }

            for uuid in matchingUUIDs {
                state.handlerTasks[uuid]?.task.cancel()
                state.handlerTasks.removeValue(forKey: uuid)
            }
        }
    }

    func replaceAllHandlingTasks(with task: Task<Void, Never>, matching event: any EventType) -> UUID {
        cancelActiveHandlingTasks(for: event)
        return addHandling(task: task, for: event)
    }

    private func cancelActiveHandlingTasks<T: EventType>(for event: T) {
        state.withValue { state in
            let matchingUUIDs = state.handlerTasks.compactMap { uuid, handlerTask in
                eventsMatch(handlerTask.inputEventType, event) ? uuid : nil
            }

            for uuid in matchingUUIDs {
                state.handlerTasks[uuid]?.task.cancel()
                state.handlerTasks.removeValue(forKey: uuid)
            }
        }
    }

    private func eventsMatch<T: EventType>(_ storedEvent: any EventType, _ event: T) -> Bool {
        guard let typedStoredEvent = storedEvent as? T else {
            return false
        }
        return typedStoredEvent == event
    }
}
