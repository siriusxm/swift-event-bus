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

private enum MultiHandlerCancellationConstants {
    static let defaultTimeout = Duration.seconds(1)
    static let longHandlerDuration = Duration.seconds(EventBus.defaultThirtySecondsValue)
    static let activePayload = 0
    static let firstQueuedPayload = 1
    static let secondQueuedPayload = 2
    static let postCancellationPayload = 3
}

extension CancellationHandlerTests {
    @Test
    func serialPayloadHandlersSkipQueuedEventsAfterCancellation() async throws {
        enum Handler: RequestResponsePayloadHandler {
            typealias RequestPayload = Int
            static let concurrencyType: EventBus.ConcurrencyType = .serial
        }
        enum HandlerInstance: CaseIterable, Hashable, Sendable {
            case first
            case second
        }
        struct HandlerObservation: Hashable, Sendable {
            let handler: HandlerInstance
            let payload: Int
        }

        let testBus = EventBus(defaultTimeout: MultiHandlerCancellationConstants.defaultTimeout)
        let enteredPayloads = LockIsolated<[HandlerInstance: [Int]]>([:])
        let (handlerEntered, entrySignal) = AsyncStream<HandlerObservation>.makeStream()
        let (handlerCompleted, completionSignal) = AsyncStream<HandlerObservation>.makeStream()

        testBus.register(handlers: [
            Handler.handlerRegistration { payload in
                enteredPayloads.withValue { $0[.first, default: []].append(payload) }
                entrySignal.yield(HandlerObservation(handler: .first, payload: payload))
                if payload == MultiHandlerCancellationConstants.activePayload {
                    try await Task.sleep(for: MultiHandlerCancellationConstants.longHandlerDuration)
                }
                completionSignal.yield(HandlerObservation(handler: .first, payload: payload))
            },
            Handler.handlerRegistration { payload in
                enteredPayloads.withValue { $0[.second, default: []].append(payload) }
                entrySignal.yield(HandlerObservation(handler: .second, payload: payload))
                if payload == MultiHandlerCancellationConstants.activePayload {
                    try await Task.sleep(for: MultiHandlerCancellationConstants.longHandlerDuration)
                }
                completionSignal.yield(HandlerObservation(handler: .second, payload: payload))
            },
        ])

        var entries = handlerEntered.makeAsyncIterator()
        await Handler.send(eventBus: testBus, payload: MultiHandlerCancellationConstants.activePayload)
        let activeEntries = [await entries.next(), await entries.next()].compactMap { $0 }
        #expect(Set(activeEntries) == Set(HandlerInstance.allCases.map {
            HandlerObservation(handler: $0, payload: MultiHandlerCancellationConstants.activePayload)
        }))

        await Handler.send(eventBus: testBus, payload: MultiHandlerCancellationConstants.firstQueuedPayload)
        await Handler.send(eventBus: testBus, payload: MultiHandlerCancellationConstants.secondQueuedPayload)
        await testBus.cancelHandlers(for: Handler.requestID)
        await Handler.send(eventBus: testBus, payload: MultiHandlerCancellationConstants.postCancellationPayload)

        let postCancellationCompletions = try await Task<Set<HandlerInstance>, Error>(
            maximumDuration: MultiHandlerCancellationConstants.defaultTimeout
        ) {
            var completions = handlerCompleted.makeAsyncIterator()
            let allHandlers = Set(HandlerInstance.allCases)
            var completedHandlers = Set<HandlerInstance>()
            while let completion = await completions.next() {
                if completion.payload == MultiHandlerCancellationConstants.postCancellationPayload {
                    completedHandlers.insert(completion.handler)
                }
                if completedHandlers == allHandlers {
                    return completedHandlers
                }
            }
            return completedHandlers
        }.value

        #expect(postCancellationCompletions == Set(HandlerInstance.allCases))
        #expect(enteredPayloads.value[.first] == [
            MultiHandlerCancellationConstants.activePayload,
            MultiHandlerCancellationConstants.postCancellationPayload,
        ])
        #expect(enteredPayloads.value[.second] == [
            MultiHandlerCancellationConstants.activePayload,
            MultiHandlerCancellationConstants.postCancellationPayload,
        ])
    }
}
