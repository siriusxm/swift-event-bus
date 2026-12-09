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

private enum PrimitiveSerialBufferEvent: Equatable, Sendable {
    case request
}

private enum DerivedSerialBufferTrigger: SimpleBusEventType {
    typealias Payload = Int
}

private enum DerivedSerialBufferHandler: ResponseTrackedBusEventHandler {
    typealias TriggerEvent = DerivedSerialBufferTrigger

    static let concurrencyType: EventBus.ConcurrencyType = .serial(
        bufferSize: 1,
        prefetch: .byRequest,
        whenFull: .dropOldest
    )
}

@Suite("Serial Buffer Configuration Tests")
struct SerialBufferConfigurationTests {
    @Test
    func bareSerialUsesExistingBufferDefaults() {
        let concurrencyType: EventBus.ConcurrencyType = .serial

        guard case let .serial(bufferSize, prefetch, whenFull) = concurrencyType else {
            Issue.record("Expected serial concurrency type")
            return
        }

        #expect(bufferSize == 1024)
        guard case .keepFull = prefetch else {
            Issue.record("Expected keepFull prefetching")
            return
        }
        guard case .dropNewest = whenFull else {
            Issue.record("Expected dropNewest overflow handling")
            return
        }
    }

    @Test
    func serialCanOverrideOnlyBufferSize() {
        let concurrencyType: EventBus.ConcurrencyType = .serial(bufferSize: 1)

        guard case let .serial(bufferSize, prefetch, whenFull) = concurrencyType else {
            Issue.record("Expected serial concurrency type")
            return
        }

        #expect(bufferSize == 1)
        guard case .keepFull = prefetch else {
            Issue.record("Expected default keepFull prefetching")
            return
        }
        guard case .dropNewest = whenFull else {
            Issue.record("Expected default dropNewest overflow handling")
            return
        }
    }

    @Test
    func serialConfigurationEqualityAndHashingUseResolvedSettings() {
        let defaults: EventBus.ConcurrencyType = .serial
        let explicitDefaults: EventBus.ConcurrencyType = .serial(
            bufferSize: 1024,
            prefetch: .keepFull,
            whenFull: .dropNewest
        )

        #expect(defaults == explicitDefaults)
        #expect(Set([defaults, explicitDefaults, .parallel, .restart]).count == 3)
        #expect(defaults != .serial(bufferSize: 1))
        #expect(defaults != .serial(prefetch: .byRequest))
        #expect(defaults != .serial(whenFull: .dropOldest))
    }

    @Test
    func serialCustomErrorStrategiesCompareByCase() {
        let first: EventBus.ConcurrencyType = .serial(whenFull: .customError { fatalError("First overflow") })
        let second: EventBus.ConcurrencyType = .serial(whenFull: .customError { fatalError("Second overflow") })

        #expect(first == second)
        #expect(Set([first, second]).count == 1)
        #expect(first != .serial)
    }

    @Test
    func primitiveSerialHandlerCanDropNewestBufferedEvent() async {
        let eventBus = EventBus()
        let suspendedOperations = [
            0: SingleUseSuspendedOperation(),
            1: SingleUseSuspendedOperation(),
        ]
        let handledPayloads = LockIsolated<[Int]>([])
        let (handlerEntries, entrySignal) = AsyncStream<Int>.makeStream()
        var entryIterator = handlerEntries.makeAsyncIterator()

        let handler = EventBusHandler(
            .serial(bufferSize: 1, prefetch: .byRequest, whenFull: .dropNewest),
            handler: { (payload: Int) in
                handledPayloads.withValue { $0.append(payload) }
                entrySignal.yield(payload)
                if let suspendedOperation = suspendedOperations[payload] {
                    await suspendedOperation.suspendUntilReleased()
                }
                return nil
            },
            eventType: PrimitiveSerialBufferEvent.request,
            serviceName: "Primitive serial buffer handler"
        )
        eventBus.register(handlers: [handler])

        await eventBus.send(BusEvent(eventType: PrimitiveSerialBufferEvent.request, payload: 0))
        #expect(await entryIterator.next() == 0)
        await suspendedOperations[0]?.waitUntilSuspended()

        await eventBus.send(BusEvent(eventType: PrimitiveSerialBufferEvent.request, payload: 1))
        await eventBus.send(BusEvent(eventType: PrimitiveSerialBufferEvent.request, payload: 2))
        await eventBus.send(BusEvent(eventType: PrimitiveSerialBufferEvent.request, payload: 3))

        await suspendedOperations[0]?.release()
        #expect(await entryIterator.next() == 1)
        await suspendedOperations[1]?.waitUntilSuspended()

        await eventBus.send(BusEvent(eventType: PrimitiveSerialBufferEvent.request, payload: 4))
        await suspendedOperations[1]?.release()
        #expect(await entryIterator.next() == 4)
        #expect(handledPayloads.value == [0, 1, 4])
    }

    @Test
    func derivedSerialHandlerCanDropOldestBufferedEvent() async {
        let eventBus = EventBus()
        let suspendedOperations = [
            0: SingleUseSuspendedOperation(),
            3: SingleUseSuspendedOperation(),
        ]
        let handledPayloads = LockIsolated<[Int]>([])
        let (handlerEntries, entrySignal) = AsyncStream<Int>.makeStream()
        var entryIterator = handlerEntries.makeAsyncIterator()

        eventBus.register(handlers: [DerivedSerialBufferHandler.handlerRegistration { inputEvent in
            let payload = inputEvent.busEvent.payload
            handledPayloads.withValue { $0.append(payload) }
            entrySignal.yield(payload)
            if let suspendedOperation = suspendedOperations[payload] {
                await suspendedOperation.suspendUntilReleased()
            }
            return await inputEvent.appendEvent(DerivedSerialBufferHandler.response())
        }])

        await DerivedSerialBufferTrigger.send(eventBus: eventBus, payload: 0)
        #expect(await entryIterator.next() == 0)
        await suspendedOperations[0]?.waitUntilSuspended()

        await DerivedSerialBufferTrigger.send(eventBus: eventBus, payload: 1)
        await DerivedSerialBufferTrigger.send(eventBus: eventBus, payload: 2)
        await DerivedSerialBufferTrigger.send(eventBus: eventBus, payload: 3)

        await suspendedOperations[0]?.release()
        #expect(await entryIterator.next() == 3)
        await suspendedOperations[3]?.waitUntilSuspended()

        await DerivedSerialBufferTrigger.send(eventBus: eventBus, payload: 4)
        await suspendedOperations[3]?.release()
        #expect(await entryIterator.next() == 4)
        #expect(handledPayloads.value == [0, 3, 4])
    }
}
