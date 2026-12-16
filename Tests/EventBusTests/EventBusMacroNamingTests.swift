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

private enum NamingFixtures {
    typealias Payload = String

    enum QualifiedEvent: SimpleBusEventType {}

    struct Fields {
        let url: String
        let event: Int

        @BusEventPayloadInit
        init(URL: String, event: Int) {
            url = URL
            self.event = event
        }
    }

    @SimpleBusEventPayloadAndTypes("URL", "event")
    enum URL: SimpleBusEventType {
        typealias Payload = Fields
    }

    @SimpleBusEventPayloadAndTypes("URL", "event")
    enum TrackedEvent: SimpleBusEventType {
        typealias Payload = Fields
    }

    @SimpleBusEventPayloadAndTypes("URL", "event")
    final class ClassEvent: SimpleBusEventType {
        typealias Payload = Fields
    }

    struct TriggerFields {
        let value: String

        @BusEventPayloadInit
        init(TriggerEvent trigger: String, sendAndWaitForResponse: Bool) {
            value = trigger + String(sendAndWaitForResponse)
        }
    }

    struct ResponseFields {
        let value: String

        @BusEventPayloadInit
        init(ResponseEvent event: String, response: Int) {
            value = event + String(response)
        }
    }

    enum Trigger: SimpleBusEventType {
        typealias Payload = TriggerFields
    }

    enum Response: SimpleBusEventType {
        typealias Payload = ResponseFields
    }

    @LinkedEventHandlerPayloadAndTypes(
        triggerEvent: ["TriggerEvent", "sendAndWaitForResponse"],
        response: ["ResponseEvent", "response"]
    )
    enum LinkedHandler: LinkedEventPayloadHandler {
        typealias TriggerEvent = Trigger
        typealias ResponseEvent = Response
    }
}

@SimpleBusEventTypes
fileprivate extension NamingFixtures.QualifiedEvent {}

private extension NamingFixtures.QualifiedEvent.TrackedEvent {
    func matchesQualifiedEventType() -> Bool {
        busEvent.eventType == NamingFixtures.QualifiedEvent.eventType
    }
}

private extension NamingFixtures.TrackedEvent.TrackedEvent {
    func payloadURL() -> String { busEvent.payload.url }
}

struct EventBusMacroNamingTests {
    @Test
    func eventAndPayloadParameterCanShareAName() {
        let event = NamingFixtures.URL.event(URL: "https://example.com", event: 1)
        #expect(event.payload.url == "https://example.com")
        #expect(event.payload.event == 1)
    }

    @Test
    func eventCanShareItsGeneratedTrackedAliasName() {
        let event = NamingFixtures.TrackedEvent.event(URL: "https://example.com", event: 2)
        let tracked = NamingFixtures.TrackedEvent.TrackedEvent(busEvent: event, eventBus: EventBus())
        #expect(tracked.payloadURL() == "https://example.com")
    }

    @Test
    func qualifiedExtensionMacroUsesTheExtendedEventsDefaultPayload() {
        let tracked = NamingFixtures.QualifiedEvent.TrackedEvent(
            busEvent: NamingFixtures.QualifiedEvent.event(),
            eventBus: EventBus()
        )
        #expect(tracked.matchesQualifiedEventType())
    }

    @Test
    func classEventCanUseAParameterNamedEvent() {
        let event = NamingFixtures.ClassEvent.event(URL: "https://example.com", event: 3)
        #expect(event.payload.event == 3)
    }

    @Test
    func linkedPayloadParametersCanShareEventAliasNames() {
        let trigger = NamingFixtures.LinkedHandler.event(TriggerEvent: "trigger", sendAndWaitForResponse: true)
        let response = NamingFixtures.LinkedHandler.response(ResponseEvent: "response", response: 5)

        #expect(trigger.payload.value == "triggertrue")
        #expect(response.payload.value == "response5")
    }
}
