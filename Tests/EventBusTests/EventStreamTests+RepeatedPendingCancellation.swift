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

private enum RepeatedPendingCancellationConstants {
    static let defaultTimeout = Duration.seconds(1)
    static let longHandlerDuration = Duration.seconds(EventBus.defaultThirtySecondsValue)
    static let firstActivePayload = 0
    static let secondActivePayload = 1
    static let queuedPayload = 2
    static let postCancellationPayload = 3
}

private extension Result where Success == Void, Failure == Error {
    var isCancellationError: Bool {
        guard case let .failure(error) = self else {
            return false
        }
        return error is CancellationError
    }
}

private func nextRequestRecord<R: RequestResponsePayloadHandler>(
    of _: R.Type,
    from iterator: inout AsyncThrowingStream<BusEventProcessRecord, Error>.Iterator
) async throws -> BusEventProcessRecord? {
    while let record = try await iterator.next() {
        if record.busEvent is R.Request {
            return record
        }
    }
    return nil
}

extension CancellationHandlerTests {
    @Test
    func serialSecondCancellationAdvancesCutoff() async throws {
        enum Handler: RequestResponsePayloadHandler {
            typealias RequestPayload = Int
            typealias ResponsePayload = Int
            static let concurrencyType: EventBus.ConcurrencyType = .serial
        }

        let testBus = EventBus(defaultTimeout: RepeatedPendingCancellationConstants.defaultTimeout)
        let enteredPayloads = LockIsolated<[Int]>([])
        let (handlerEntered, entrySignal) = AsyncStream<Int>.makeStream()

        testBus.register(handlers: [Handler.handlerRegistration { payload in
            enteredPayloads.withValue { $0.append(payload) }
            entrySignal.yield(payload)
            if payload == RepeatedPendingCancellationConstants.firstActivePayload ||
                payload == RepeatedPendingCancellationConstants.secondActivePayload
            {
                try await Task.sleep(for: RepeatedPendingCancellationConstants.longHandlerDuration)
            }
            return payload
        }])

        // Create subscription before any cancellation to avoid latent race where
        // late round-1 records (like CancellationError events) reach a subscription
        // created after the cancel and pollute the iterator order.
        let allEvents = testBus.subject.bufferedValues
        var allEventIterator = allEvents.makeAsyncIterator()

        var entries = handlerEntered.makeAsyncIterator()
        let firstActiveTask = Task<Result<Void, Error>, Never> {
            do {
                _ = try await Handler.sendAndWaitForResponse(
                    eventBus: testBus,
                    payload: RepeatedPendingCancellationConstants.firstActivePayload
                )
                return .success(())
            } catch {
                return .failure(error)
            }
        }
        let firstActiveEventRecord = try await nextRequestRecord(of: Handler.self, from: &allEventIterator)
        #expect((firstActiveEventRecord?.busEvent as? Handler.Request)?.payload == RepeatedPendingCancellationConstants.firstActivePayload)
        #expect(await entries.next() == RepeatedPendingCancellationConstants.firstActivePayload)

        await testBus.cancelHandlers(for: Handler.requestID)
        #expect((await firstActiveTask.value).isCancellationError)

        // CancellationError records remain in the original iterator, so select the next request record.
        let secondActiveTask = Task<Result<Void, Error>, Never> {
            do {
                _ = try await Handler.sendAndWaitForResponse(
                    eventBus: testBus,
                    payload: RepeatedPendingCancellationConstants.secondActivePayload
                )
                return .success(())
            } catch {
                return .failure(error)
            }
        }
        let secondActiveEventRecord = try await nextRequestRecord(of: Handler.self, from: &allEventIterator)
        #expect((secondActiveEventRecord?.busEvent as? Handler.Request)?.payload == RepeatedPendingCancellationConstants.secondActivePayload)
        #expect(await entries.next() == RepeatedPendingCancellationConstants.secondActivePayload)

        let queuedTask = Task<Result<Void, Error>, Never> {
            do {
                _ = try await Handler.sendAndWaitForResponse(
                    eventBus: testBus,
                    payload: RepeatedPendingCancellationConstants.queuedPayload
                )
                return .success(())
            } catch {
                return .failure(error)
            }
        }
        let queuedEventRecord = try await nextRequestRecord(of: Handler.self, from: &allEventIterator)
        #expect((queuedEventRecord?.busEvent as? Handler.Request)?.payload == RepeatedPendingCancellationConstants.queuedPayload)

        await testBus.cancelHandlers(for: Handler.requestID)
        let postCancellationResponse = try await Handler.sendAndWaitForResponse(
            eventBus: testBus,
            payload: RepeatedPendingCancellationConstants.postCancellationPayload
        )

        #expect((await secondActiveTask.value).isCancellationError)
        #expect((await queuedTask.value).isCancellationError)
        #expect(postCancellationResponse.busEvent.payload == RepeatedPendingCancellationConstants.postCancellationPayload)
        #expect(enteredPayloads.value == [
            RepeatedPendingCancellationConstants.firstActivePayload,
            RepeatedPendingCancellationConstants.secondActivePayload,
            RepeatedPendingCancellationConstants.postCancellationPayload,
        ])
    }
}
