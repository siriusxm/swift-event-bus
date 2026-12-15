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

import EventBus
import Testing

extension MacroPayloadShadowing {
    @ResponseHandlerTypes
    enum TrackedResponseHandler: ResponseTrackedBusEventHandler {
        typealias TriggerEvent = TypesOnly
    }

    @ResponseHandlerPayloadAndTypes(triggerEvent: ["message", "count"])
    enum VoidResponseHandler: ResponseTrackedBusEventHandler {
        typealias TriggerEvent = MacroResponsePayloadTriggerEvent
    }

    @RequestResponseHandlerPayloadAndTypes
    enum TrackedRequestResponseHandler: RequestResponseTrackedBusEventHandler {}

    @RequestResponseHandlerPayloadAndTypes(request: ["message", "count"])
    enum VoidRequestResponseHandler: RequestResponsePayloadHandler {
        typealias RequestPayload = MacroSimplePayload
    }

    @LinkedEventHandlerTypes
    enum LinkedPayloadHandler: LinkedEventPayloadHandler {
        typealias TriggerEvent = TypesOnly
        typealias ResponseEvent = PayloadAndTypes
    }

    @LinkedEventHandlerPayloadAndTypes
    enum LinkedTrackedHandler: LinkedTrackedBusEventHandler {
        typealias TriggerEvent = TypesOnly
        typealias ResponseEvent = PayloadAndTypes
    }

    @LinkedEventHandlerPayloadAndTypes(response: ["label", "score"])
    enum LinkedVoidTriggerHandler: LinkedEventPayloadHandler {
        typealias TriggerEvent = TypesOnly
        typealias ResponseEvent = MacroReportResponseEvent
    }

    @LinkedEventHandlerPayloadAndTypes(triggerEvent: ["message", "count"])
    enum LinkedVoidResponseHandler: LinkedTrackedBusEventHandler {
        typealias TriggerEvent = MacroResponsePayloadTriggerEvent
        typealias ResponseEvent = PayloadAndTypes
    }
}

private extension MacroPayloadShadowing.ResponseHandler.TrackedTriggerEvent {
    func isResponseHandlerTrigger() -> Bool { busEvent.eventType == MacroPayloadShadowing.TypesOnly.eventType }
}

private extension MacroPayloadShadowing.ResponseHandler.TrackedResponse {
    func isResponseHandlerResponse() -> Bool { busEvent.eventType == MacroPayloadShadowing.ResponseHandler.responseID }
}

private extension MacroPayloadShadowing.TrackedResponseHandler.TrackedTriggerEvent {
    func isTrackedResponseHandlerTrigger() -> Bool { busEvent.eventType == MacroPayloadShadowing.TypesOnly.eventType }
}

private extension MacroPayloadShadowing.TrackedResponseHandler.TrackedResponse {
    func isTrackedResponseHandlerResponse() -> Bool { busEvent.eventType == MacroPayloadShadowing.TrackedResponseHandler.responseID }
}

private extension MacroPayloadShadowing.VoidResponseHandler.TrackedTriggerEvent {
    func voidResponseHandlerTriggerValue() -> String { busEvent.payload.message }
}

private extension MacroPayloadShadowing.VoidResponseHandler.TrackedResponse {
    func isVoidResponseHandlerResponse() -> Bool { busEvent.eventType == MacroPayloadShadowing.VoidResponseHandler.responseID }
}

private extension MacroPayloadShadowing.RequestResponseHandler.TrackedRequest {
    func isRequestResponseHandlerRequest() -> Bool { busEvent.eventType == MacroPayloadShadowing.RequestResponseHandler.requestID }
}

private extension MacroPayloadShadowing.RequestResponseHandler.TrackedResponse {
    func isRequestResponseHandlerResponse() -> Bool { busEvent.eventType == MacroPayloadShadowing.RequestResponseHandler.responseID }
}

private extension MacroPayloadShadowing.TrackedRequestResponseHandler.TrackedRequest {
    func isTrackedRequestResponseHandlerRequest() -> Bool { busEvent.eventType == MacroPayloadShadowing.TrackedRequestResponseHandler.requestID }
}

private extension MacroPayloadShadowing.TrackedRequestResponseHandler.TrackedResponse {
    func isTrackedRequestResponseHandlerResponse() -> Bool { busEvent.eventType == MacroPayloadShadowing.TrackedRequestResponseHandler.responseID }
}

private extension MacroPayloadShadowing.VoidRequestResponseHandler.TrackedRequest {
    func voidRequestResponseHandlerRequestValue() -> String { busEvent.payload.message }
}

private extension MacroPayloadShadowing.VoidRequestResponseHandler.TrackedResponse {
    func isVoidRequestResponseHandlerResponse() -> Bool { busEvent.eventType == MacroPayloadShadowing.VoidRequestResponseHandler.responseID }
}

private extension MacroPayloadShadowing.LinkedPayloadHandler.TrackedTriggerEvent {
    func isLinkedPayloadHandlerTrigger() -> Bool { busEvent.eventType == MacroPayloadShadowing.TypesOnly.eventType }
}

private extension MacroPayloadShadowing.LinkedPayloadHandler.TrackedResponse {
    func isLinkedPayloadHandlerResponse() -> Bool { busEvent.eventType == MacroPayloadShadowing.PayloadAndTypes.eventType }
}

private extension MacroPayloadShadowing.LinkedTrackedHandler.TrackedTriggerEvent {
    func isLinkedTrackedHandlerTrigger() -> Bool { busEvent.eventType == MacroPayloadShadowing.TypesOnly.eventType }
}

private extension MacroPayloadShadowing.LinkedTrackedHandler.TrackedResponse {
    func isLinkedTrackedHandlerResponse() -> Bool { busEvent.eventType == MacroPayloadShadowing.PayloadAndTypes.eventType }
}

private extension MacroPayloadShadowing.LinkedVoidTriggerHandler.TrackedTriggerEvent {
    func isLinkedVoidTriggerHandlerTrigger() -> Bool { busEvent.eventType == MacroPayloadShadowing.TypesOnly.eventType }
}

private extension MacroPayloadShadowing.LinkedVoidTriggerHandler.TrackedResponse {
    func linkedVoidTriggerHandlerResponseValue() -> Int { busEvent.payload.score }
}

private extension MacroPayloadShadowing.LinkedVoidResponseHandler.TrackedTriggerEvent {
    func linkedVoidResponseHandlerTriggerValue() -> String { busEvent.payload.message }
}

private extension MacroPayloadShadowing.LinkedVoidResponseHandler.TrackedResponse {
    func isLinkedVoidResponseHandlerResponse() -> Bool { busEvent.eventType == MacroPayloadShadowing.PayloadAndTypes.eventType }
}

struct EventBusTypeMacroHandlerExtensionTests {
    private typealias Fixtures = MacroPayloadShadowing

    @Test
    func responseHandlerTrackedAliasExtensions() {
        let eventBus = EventBus()

        let responseHandlerTrigger = Fixtures.ResponseHandler.TrackedTriggerEvent(
            busEvent: Fixtures.TypesOnly.event(),
            eventBus: eventBus
        )
        #expect(responseHandlerTrigger.isResponseHandlerTrigger())
        let responseHandlerResponse = Fixtures.ResponseHandler.TrackedResponse(
            busEvent: Fixtures.ResponseHandler.response(),
            eventBus: eventBus
        )
        #expect(responseHandlerResponse.isResponseHandlerResponse())

        let trackedResponseHandlerTrigger = Fixtures.TrackedResponseHandler.TrackedTriggerEvent(
            busEvent: Fixtures.TypesOnly.event(),
            eventBus: eventBus
        )
        #expect(trackedResponseHandlerTrigger.isTrackedResponseHandlerTrigger())
        let trackedResponseHandlerResponse = Fixtures.TrackedResponseHandler.TrackedResponse(
            busEvent: Fixtures.TrackedResponseHandler.response(),
            eventBus: eventBus
        )
        #expect(trackedResponseHandlerResponse.isTrackedResponseHandlerResponse())

        let voidResponseHandlerTrigger = Fixtures.VoidResponseHandler.TrackedTriggerEvent(
            busEvent: Fixtures.VoidResponseHandler.event(message: "trigger", count: 2),
            eventBus: eventBus
        )
        #expect(voidResponseHandlerTrigger.voidResponseHandlerTriggerValue() == "trigger")
        let voidResponseHandlerResponse = Fixtures.VoidResponseHandler.TrackedResponse(
            busEvent: Fixtures.VoidResponseHandler.response(),
            eventBus: eventBus
        )
        #expect(voidResponseHandlerResponse.isVoidResponseHandlerResponse())
    }

    @Test
    func requestResponseHandlerTrackedAliasExtensions() {
        let eventBus = EventBus()

        let requestResponseHandlerRequest = Fixtures.RequestResponseHandler.TrackedRequest(
            busEvent: Fixtures.RequestResponseHandler.request(),
            eventBus: eventBus
        )
        #expect(requestResponseHandlerRequest.isRequestResponseHandlerRequest())
        let requestResponseHandlerResponse = Fixtures.RequestResponseHandler.TrackedResponse(
            busEvent: Fixtures.RequestResponseHandler.response(),
            eventBus: eventBus
        )
        #expect(requestResponseHandlerResponse.isRequestResponseHandlerResponse())

        let trackedRequestResponseHandlerRequest = Fixtures.TrackedRequestResponseHandler.TrackedRequest(
            busEvent: Fixtures.TrackedRequestResponseHandler.request(),
            eventBus: eventBus
        )
        #expect(trackedRequestResponseHandlerRequest.isTrackedRequestResponseHandlerRequest())
        let trackedRequestResponseHandlerResponse = Fixtures.TrackedRequestResponseHandler.TrackedResponse(
            busEvent: Fixtures.TrackedRequestResponseHandler.response(),
            eventBus: eventBus
        )
        #expect(trackedRequestResponseHandlerResponse.isTrackedRequestResponseHandlerResponse())

        let voidRequestResponseHandlerRequest = Fixtures.VoidRequestResponseHandler.TrackedRequest(
            busEvent: Fixtures.VoidRequestResponseHandler.request(message: "request", count: 2),
            eventBus: eventBus
        )
        #expect(voidRequestResponseHandlerRequest.voidRequestResponseHandlerRequestValue() == "request")
        let voidRequestResponseHandlerResponse = Fixtures.VoidRequestResponseHandler.TrackedResponse(
            busEvent: Fixtures.VoidRequestResponseHandler.response(),
            eventBus: eventBus
        )
        #expect(voidRequestResponseHandlerResponse.isVoidRequestResponseHandlerResponse())
    }

    @Test
    func linkedHandlerTrackedAliasExtensions() {
        let eventBus = EventBus()

        let linkedPayloadHandlerTrigger = Fixtures.LinkedPayloadHandler.TrackedTriggerEvent(
            busEvent: Fixtures.TypesOnly.event(),
            eventBus: eventBus
        )
        #expect(linkedPayloadHandlerTrigger.isLinkedPayloadHandlerTrigger())
        let linkedPayloadHandlerResponse = Fixtures.LinkedPayloadHandler.TrackedResponse(
            busEvent: Fixtures.PayloadAndTypes.event(),
            eventBus: eventBus
        )
        #expect(linkedPayloadHandlerResponse.isLinkedPayloadHandlerResponse())

        let linkedTrackedHandlerTrigger = Fixtures.LinkedTrackedHandler.TrackedTriggerEvent(
            busEvent: Fixtures.TypesOnly.event(),
            eventBus: eventBus
        )
        #expect(linkedTrackedHandlerTrigger.isLinkedTrackedHandlerTrigger())
        let linkedTrackedHandlerResponse = Fixtures.LinkedTrackedHandler.TrackedResponse(
            busEvent: Fixtures.PayloadAndTypes.event(),
            eventBus: eventBus
        )
        #expect(linkedTrackedHandlerResponse.isLinkedTrackedHandlerResponse())

        let linkedVoidTriggerHandlerTrigger = Fixtures.LinkedVoidTriggerHandler.TrackedTriggerEvent(
            busEvent: Fixtures.TypesOnly.event(),
            eventBus: eventBus
        )
        #expect(linkedVoidTriggerHandlerTrigger.isLinkedVoidTriggerHandlerTrigger())
        let linkedVoidTriggerHandlerResponse = Fixtures.LinkedVoidTriggerHandler.TrackedResponse(
            busEvent: Fixtures.LinkedVoidTriggerHandler.response(label: "linked", score: 5),
            eventBus: eventBus
        )
        #expect(linkedVoidTriggerHandlerResponse.linkedVoidTriggerHandlerResponseValue() == 5)

        let linkedVoidResponseHandlerTrigger = Fixtures.LinkedVoidResponseHandler.TrackedTriggerEvent(
            busEvent: Fixtures.LinkedVoidResponseHandler.event(message: "linked", count: 3),
            eventBus: eventBus
        )
        #expect(linkedVoidResponseHandlerTrigger.linkedVoidResponseHandlerTriggerValue() == "linked")
        let linkedVoidResponseHandlerResponse = Fixtures.LinkedVoidResponseHandler.TrackedResponse(
            busEvent: Fixtures.PayloadAndTypes.event(),
            eventBus: eventBus
        )
        #expect(linkedVoidResponseHandlerResponse.isLinkedVoidResponseHandlerResponse())
    }
}
