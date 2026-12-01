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

@testable import EventBus
import Testing

@Suite("EventBus handling instances storage tests")
struct EventBusHandlingInstancesStorageTests {
    @Test
    func serialHandlingNewerThanCutoffIsPreservedUntilLaterCancellation() async {
        enum InputEvent: Equatable, Sendable {
            case request
        }

        let handlingInstances = EventBusHandlingInstancesStorage()
        let handlerTask = Task<Void, Never> {
            do {
                try await Task.sleep(for: .seconds(EventBus.defaultThirtySecondsValue))
                Issue.record("Expected handler task to throw CancellationError")
            } catch is CancellationError {
                // Expected cancellation path.
            } catch {
                Issue.record("Expected CancellationError, got \(error)")
            }
        }
        defer { handlerTask.cancel() }

        let handlerID = handlingInstances.addSerialHandling(
            task: handlerTask,
            for: InputEvent.request,
            at: 2
        )
        #expect(handlerID != nil)

        handlingInstances.cancelHandlingTasks(for: InputEvent.request, through: 1)
        #expect(!handlerTask.isCancelled)

        handlingInstances.cancelHandlingTasks(for: InputEvent.request, through: 3)
        #expect(handlerTask.isCancelled)
        await handlerTask.value
    }
}
