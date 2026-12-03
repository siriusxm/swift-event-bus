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
import Testing

@Suite("EventBus handling instances storage tests")
struct EventBusHandlingInstancesStorageTests {
    @Test
    func acceptedSerialHandlingCreatesAndRunsTask() async {
        enum InputEvent: Equatable, Sendable {
            case request
        }

        let handlingInstances = EventBusHandlingInstancesStorage()
        let registration = handlingInstances.registerSerialHandler(for: InputEvent.request)
        defer { handlingInstances.unregisterSerialHandler(registration) }
        let operationRan = LockIsolated(false)
        guard let handling = handlingInstances.addSerialHandling(
            for: registration,
            at: 1,
            operation: {
                operationRan.setValue(true)
            }
        ) else {
            Issue.record("Expected serial handling to be accepted")
            return
        }

        await handling.task.value
        handlingInstances.removeHandlingTask(with: handling.handlerID)

        #expect(operationRan.value)
    }

    @Test
    func cancelledSerialHandlingStillRunsOperation() async {
        enum InputEvent: Equatable, Sendable {
            case request
        }

        let handlingInstances = EventBusHandlingInstancesStorage()
        let registration = handlingInstances.registerSerialHandler(for: InputEvent.request)
        defer { handlingInstances.unregisterSerialHandler(registration) }
        let suspendedOperation = SingleUseSuspendedOperation()
        let operationCompleted = LockIsolated(false)
        let operationObservedCancellation = LockIsolated(false)
        guard let handling = handlingInstances.addSerialHandling(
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
        handlingInstances.cancelHandlingTasks(for: InputEvent.request, through: 1)
        await suspendedOperation.release()
        await handling.task.value

        #expect(operationCompleted.value)
        #expect(operationObservedCancellation.value)
    }

    @Test
    func serialHandlingAtCancellationCutoffIsRejected() {
        enum InputEvent: Equatable, Sendable {
            case request
        }

        let handlingInstances = EventBusHandlingInstancesStorage()
        let registration = handlingInstances.registerSerialHandler(for: InputEvent.request)
        defer { handlingInstances.unregisterSerialHandler(registration) }
        handlingInstances.cancelHandlingTasks(for: InputEvent.request, through: 1)

        let handling = handlingInstances.addSerialHandling(
            for: registration,
            at: 1,
            operation: {}
        )
        defer { handling?.task.cancel() }

        #expect(handling == nil)
    }

    @Test
    func serialHandlingNewerThanCutoffIsPreservedUntilLaterCancellation() async {
        enum InputEvent: Equatable, Sendable {
            case request
        }

        let handlingInstances = EventBusHandlingInstancesStorage()
        let registration = handlingInstances.registerSerialHandler(for: InputEvent.request)
        defer { handlingInstances.unregisterSerialHandler(registration) }
        guard let handling = handlingInstances.addSerialHandling(
            for: registration,
            at: 2,
            operation: {
                do {
                    try await Task.sleep(for: .seconds(EventBus.defaultThirtySecondsValue))
                    Issue.record("Expected handler task to throw CancellationError")
                } catch is CancellationError {
                    // Expected cancellation path.
                } catch {
                    Issue.record("Expected CancellationError, got \(error)")
                }
            }
        ) else {
            Issue.record("Expected serial handling newer than the cutoff to be accepted")
            return
        }
        defer { handling.task.cancel() }

        handlingInstances.cancelHandlingTasks(for: InputEvent.request, through: 1)
        #expect(!handling.task.isCancelled)

        handlingInstances.cancelHandlingTasks(for: InputEvent.request, through: 3)
        #expect(handling.task.isCancelled)
        await handling.task.value
    }

    @Test
    func newSerialHandlerRegistrationDoesNotInheritCancellationCutoff() async {
        enum InputEvent: Equatable, Sendable {
            case request
        }

        let handlingInstances = EventBusHandlingInstancesStorage()
        let cancelledRegistration = handlingInstances.registerSerialHandler(for: InputEvent.request)
        handlingInstances.cancelHandlingTasks(for: InputEvent.request, through: 1)
        handlingInstances.unregisterSerialHandler(cancelledRegistration)

        let newRegistration = handlingInstances.registerSerialHandler(for: InputEvent.request)
        defer { handlingInstances.unregisterSerialHandler(newRegistration) }
        let operationRan = LockIsolated(false)
        guard let handling = handlingInstances.addSerialHandling(
            for: newRegistration,
            at: 1,
            operation: {
                operationRan.setValue(true)
            }
        ) else {
            Issue.record("Expected a new serial handler registration to start without a cancellation cutoff")
            return
        }

        await handling.task.value
        handlingInstances.removeHandlingTask(with: handling.handlerID)

        #expect(operationRan.value)
    }

    @Test
    func unregisteredSerialHandlerRegistrationIsRejected() async {
        enum InputEvent: Equatable, Sendable {
            case request
        }

        let handlingInstances = EventBusHandlingInstancesStorage()
        let registration = handlingInstances.registerSerialHandler(for: InputEvent.request)
        handlingInstances.unregisterSerialHandler(registration)

        let handling = handlingInstances.addSerialHandling(
            for: registration,
            at: 1,
            operation: {}
        )

        #expect(handling == nil)
        if let handling {
            handling.task.cancel()
            await handling.task.value
            handlingInstances.removeHandlingTask(with: handling.handlerID)
        }
    }
}
