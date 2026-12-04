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
@testable import EventBus
import Foundation
import Testing

private enum SerialCancellationStorageEvent: Equatable, Sendable {
    case request
}

extension EventBusHandlingInstancesStorageTests {
    @Test
    func unregisteringSerialHandlerPreservesActiveHandlingAndRejectsNewHandling() async {
        let storage = EventBusHandlingInstancesStorage()
        let registration = storage.registerSerialHandler(for: SerialCancellationStorageEvent.request)
        defer { storage.unregisterSerialHandler(registration) }
        let suspendedOperation = SingleUseSuspendedOperation()
        let operationCompleted = LockIsolated(false)
        let operationObservedCancellation = LockIsolated(false)
        guard let activeHandling = storage.addSerialHandling(
            for: registration,
            at: 1,
            operation: {
                await suspendedOperation.suspendUntilReleased()
                operationObservedCancellation.setValue(Task.isCancelled)
                operationCompleted.setValue(true)
            }
        ) else {
            Issue.record("Expected serial handling to be accepted")
            return
        }

        await suspendedOperation.waitUntilSuspended()
        storage.unregisterSerialHandler(registration)

        let newHandling = storage.addSerialHandling(
            for: registration,
            at: 2,
            operation: {}
        )
        #expect(newHandling == nil)
        #expect(!activeHandling.task.isCancelled)
        if let newHandling {
            newHandling.task.cancel()
            await newHandling.task.value
            storage.removeHandlingTask(with: newHandling.handlerID)
        }

        await suspendedOperation.release()
        await activeHandling.task.value
        storage.removeHandlingTask(with: activeHandling.handlerID)

        #expect(operationCompleted.value)
        #expect(!operationObservedCancellation.value)
    }

    @Test
    func concurrentSerialAdmissionAndCancellationRemainConsistent() async {
        let storage = EventBusHandlingInstancesStorage()
        let registration = storage.registerSerialHandler(for: SerialCancellationStorageEvent.request)
        defer { storage.unregisterSerialHandler(registration) }

        let addedCount = LockIsolated<Int>(0)
        let rejectedCount = LockIsolated<Int>(0)
        let acceptedHandlings = LockIsolated<[(handlerID: UUID, task: Task<Void, Never>)]>([])
        let operationCount = 100

        await withTaskGroup(of: Void.self) { group in
            for index in 1...operationCount {
                group.addTask {
                    let eventSequenceIndex = EventSequenceIndex(index)
                    if index.isMultiple(of: 2) {
                        if let handling = storage.addSerialHandling(
                            for: registration,
                            at: eventSequenceIndex,
                            operation: {}
                        ) {
                            acceptedHandlings.withValue { $0.append(handling) }
                            addedCount.withValue { $0 += 1 }
                        } else {
                            rejectedCount.withValue { $0 += 1 }
                        }
                    } else {
                        storage.cancelHandlingTasks(
                            for: SerialCancellationStorageEvent.request,
                            through: eventSequenceIndex
                        )
                    }
                }
            }
        }

        #expect(addedCount.value + rejectedCount.value == operationCount / 2)

        let finalCutoff = EventSequenceIndex(operationCount)
        storage.cancelHandlingTasks(for: SerialCancellationStorageEvent.request, through: finalCutoff)
        let handlingAtCutoff = storage.addSerialHandling(
            for: registration,
            at: finalCutoff,
            operation: {}
        )
        #expect(handlingAtCutoff == nil)

        guard let newerHandling = storage.addSerialHandling(
            for: registration,
            at: finalCutoff + 1,
            operation: {}
        ) else {
            Issue.record("Expected handling newer than the final cutoff to be accepted")
            return
        }

        await newerHandling.task.value
        storage.removeHandlingTask(with: newerHandling.handlerID)
        for handling in acceptedHandlings.value {
            await handling.task.value
            storage.removeHandlingTask(with: handling.handlerID)
        }
    }

    @Test
    func serialCancellationCutoffDoesNotDecrease() async {
        let storage = EventBusHandlingInstancesStorage()
        let registration = storage.registerSerialHandler(for: SerialCancellationStorageEvent.request)
        defer { storage.unregisterSerialHandler(registration) }

        storage.cancelHandlingTasks(for: SerialCancellationStorageEvent.request, through: 10)
        storage.cancelHandlingTasks(for: SerialCancellationStorageEvent.request, through: 5)

        let handlingNewerThanLowerCutoff = storage.addSerialHandling(
            for: registration,
            at: 6,
            operation: {}
        )
        #expect(handlingNewerThanLowerCutoff == nil)

        guard let handlingNewerThanHighestCutoff = storage.addSerialHandling(
            for: registration,
            at: 11,
            operation: {}
        ) else {
            Issue.record("Expected handling newer than the highest cutoff to be accepted")
            return
        }

        await handlingNewerThanHighestCutoff.task.value
        storage.removeHandlingTask(with: handlingNewerThanHighestCutoff.handlerID)
    }
}
