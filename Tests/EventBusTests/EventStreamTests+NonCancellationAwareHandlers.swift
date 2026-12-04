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

extension CancellationHandlerTests {
    @Test
    func serialNonCancellationAwareHandlerReturnsNormallyAfterCancellation() async {
        enum Handler: RequestResponsePayloadHandler {
            typealias RequestPayload = Duration
            static let concurrencyType: EventBus.ConcurrencyType = .serial
        }

        let testBus = EventBus()
        let operation = SingleUseSuspendedOperation()

        testBus.register(handlers: [Handler.handlerRegistration { _ in
            await operation.suspendUntilReleased()
            return ()
        }])

        let sendTask = Task<Result<Void, Error>, Never> {
            do {
                _ = try await Handler.sendAndWaitForResponse(eventBus: testBus, payload: .seconds(5))
                return .success(())
            } catch {
                return .failure(error)
            }
        }

        await operation.waitUntilSuspended()
        await testBus.cancelHandlers(for: Handler.requestID)
        await operation.release()

        if case let .failure(error) = await sendTask.value {
            Issue.record("Expected handler to return normally, got \(error)")
        }
    }

    @Test
    func parallelNonCancellationAwareHandlerReturnsNormallyAfterCancellation() async {
        enum Handler: RequestResponsePayloadHandler {
            typealias RequestPayload = Duration
        }

        let testBus = EventBus()
        let operation = SingleUseSuspendedOperation()

        testBus.register(handlers: [Handler.handlerRegistration { _ in
            await operation.suspendUntilReleased()
            return ()
        }])

        let sendTask = Task<Result<Void, Error>, Never> {
            do {
                _ = try await Handler.sendAndWaitForResponse(eventBus: testBus, payload: .seconds(5))
                return .success(())
            } catch {
                return .failure(error)
            }
        }

        await operation.waitUntilSuspended()
        await testBus.cancelHandlers(for: Handler.requestID)
        await operation.release()

        if case let .failure(error) = await sendTask.value {
            Issue.record("Expected handler to return normally, got \(error)")
        }
    }
}
