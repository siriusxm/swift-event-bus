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
import Foundation
import Testing

// Macro integration declarations and their end-to-end tests intentionally stay in one fixture file.
// swiftlint:disable file_length

@SimpleBusEventTypes
enum MacroSimpleEvent: SimpleBusEventType {
    typealias Payload = String
}

extension MacroSimpleEvent.TrackedEvent {
    func macroSimpleMarker() -> String {
        "simple macro alias works"
    }
}

enum MacroPayloadShadowing {
    typealias Payload = String
    typealias RequestPayload = String
    typealias ResponsePayload = String
    typealias TriggerEventPayload = String

    @SimpleBusEventTypes
    enum TypesOnly: SimpleBusEventType {}

    @SimpleBusEventPayloadAndTypes
    final class PayloadAndTypes: SimpleBusEventType {}

    @SimpleBusEventTypes
    protocol EventProtocol: SimpleBusEventType {}

    enum ProtocolEvent: EventProtocol {}

    @RequestResponseHandlerTypes
    enum RequestResponseHandler: RequestResponsePayloadHandler {}

    @ResponseHandlerPayloadAndTypes
    enum ResponseHandler: ResponsePayloadHandler {
        typealias TriggerEvent = TypesOnly
    }
}

private extension MacroPayloadShadowing.TypesOnly.TrackedEvent {
    func isTypesOnlyEvent() -> Bool {
        busEvent.eventType == MacroPayloadShadowing.TypesOnly.eventType
    }
}

private extension MacroPayloadShadowing.PayloadAndTypes.TrackedEvent {
    func isPayloadAndTypesEvent() -> Bool {
        busEvent.eventType == MacroPayloadShadowing.PayloadAndTypes.eventType
    }
}

enum MacroResponseTriggerEvent: SimpleBusEventType {}

struct MacroSimplePayload {
    let message: String
    let count: Int

    @BusEventPayloadInit
    init(message: String, count: Int = 1) {
        self.message = message
        self.count = count
    }
}

@SimpleBusEventPayloadAndTypes("message", "count")
enum MacroPayloadDrivenEvent: SimpleBusEventType {}

extension MacroPayloadDrivenEvent {
    typealias Payload = MacroSimplePayload
}

private extension MacroPayloadDrivenEvent.TrackedEvent {
    func message() -> String { busEvent.payload.message }
}

struct MacroLabeledPayload {
    let value: String
    let apiValue: Int
    let repeated: Bool

    @BusEventPayloadInit
    init(_ value: String, payload localValue: Int, `repeat`: Bool = false) {
        self.value = value
        apiValue = localValue
        repeated = `repeat`
    }
}

@SimpleBusEventPayloadAndTypes("value", "payload", "repeat")
enum MacroLabeledPayloadEvent: SimpleBusEventType {
    typealias Payload = MacroLabeledPayload
}

enum MacroResponsePayloadTriggerEvent: SimpleBusEventType {
    typealias Payload = MacroSimplePayload
}

@ResponseHandlerPayloadAndTypes(triggerEvent: ["message", "count"])
enum MacroPayloadResponseHandler: ResponsePayloadHandler {
    typealias TriggerEvent = MacroResponsePayloadTriggerEvent
    typealias ResponsePayload = String
}

@ResponseHandlerPayloadAndTypes(triggerEvent: ["message", "count"])
enum MacroTrackedResponseHandler: ResponseTrackedBusEventHandler {
    typealias TriggerEvent = MacroResponsePayloadTriggerEvent
    typealias ResponsePayload = String
}

@ResponseHandlerTypes
enum MacroResponseHandler: ResponsePayloadHandler {
    typealias TriggerEvent = MacroResponseTriggerEvent
    typealias ResponsePayload = String
}

extension MacroResponseHandler.TrackedTriggerEvent {
    func macroResponseTriggerMarker() -> String {
        "response trigger alias works"
    }
}

extension MacroResponseHandler.TrackedResponse {
    func macroResponseMarker() -> String {
        "response alias works"
    }
}

@RequestResponseHandlerTypes
enum MacroRequestResponseHandler: RequestResponsePayloadHandler {
    typealias RequestPayload = String
    typealias ResponsePayload = Int
}

@RequestResponseHandlerPayloadAndTypes(request: ["message", "count"])
enum MacroPayloadRequestResponseHandler: RequestResponsePayloadHandler {
    typealias RequestPayload = MacroSimplePayload
    typealias ResponsePayload = String
}

@RequestResponseHandlerPayloadAndTypes(request: ["message", "count"])
enum MacroTrackedRequestResponseHandler: RequestResponseTrackedBusEventHandler {
    typealias RequestPayload = MacroSimplePayload
    typealias ResponsePayload = String
}

extension MacroRequestResponseHandler.TrackedRequest {
    func macroRequestMarker() -> String {
        "request alias works"
    }
}

extension MacroRequestResponseHandler.TrackedResponse {
    func macroRequestResponseMarker() -> String {
        "request response alias works"
    }
}

struct MacroResponseData {
    let label: String
    let score: Int

    @BusEventPayloadInit
    init(label: String, score: Int = 0) {
        self.label = label
        self.score = score
    }
}

@ResponseHandlerPayloadAndTypes(triggerEvent: ["message", "count"], response: ["label", "score"])
enum MacroResponseBuilderHandler: ResponseTrackedBusEventHandler {
    typealias TriggerEvent = MacroResponsePayloadTriggerEvent
    typealias ResponsePayload = MacroResponseData
}

@RequestResponseHandlerPayloadAndTypes(request: ["message", "count"], response: ["label", "score"])
enum MacroRequestResponseBuilderHandler: RequestResponseTrackedBusEventHandler {
    typealias RequestPayload = MacroSimplePayload
    typealias ResponsePayload = MacroResponseData
}

enum MacroReportResponseEvent: SimpleBusEventType {
    typealias Payload = MacroResponseData
}

@LinkedEventHandlerPayloadAndTypes(triggerEvent: ["message", "count"], response: ["label", "score"])
enum MacroLinkedPayloadBuilderHandler: LinkedEventPayloadHandler {
    typealias TriggerEvent = MacroResponsePayloadTriggerEvent
    typealias ResponseEvent = MacroReportResponseEvent
}

struct MacroOriginResponsePayload {
    let originID: ObjectIdentifier
    let result: String
    let responseID: ObjectIdentifier

    @BusEventPayloadInit
    init(_ originID: ObjectIdentifier, result: String, responseID: ObjectIdentifier) {
        self.originID = originID
        self.result = result
        self.responseID = responseID
    }
}

struct MacroSingleFieldPayload {
    let message: String

    @BusEventPayloadInit
    init(message: String) {
        self.message = message
    }
}

@SimpleBusEventPayloadAndTypes("message")
enum MacroSingleFieldEvent: SimpleBusEventType {
    typealias Payload = MacroSingleFieldPayload
}

@RequestResponseHandlerPayloadAndTypes(request: ["message"], response: ["message"])
enum MacroSingleFieldHandler: RequestResponsePayloadHandler {
    typealias RequestPayload = MacroSingleFieldPayload
    typealias ResponsePayload = MacroSingleFieldPayload
}

@RequestResponseHandlerPayloadAndTypes(response: [
    BusEventPayloadArgument.derived("originID", from: .handlerRequestID),
    "result",
    .derived("responseID", from: .handlerResponseID),
])
enum MacroDerivedRequestResponseHandler: RequestResponsePayloadHandler {
    typealias ResponsePayload = MacroOriginResponsePayload
}

enum MacroOriginResponseEvent: SimpleBusEventType {
    typealias Payload = MacroOriginResponsePayload
}

@LinkedEventHandlerPayloadAndTypes(response: [
    .derived("originID", from: .triggerEventType),
    .parameter("result"),
    .derived("responseID", from: .responseEventType),
])
enum MacroDerivedLinkedHandler: LinkedEventPayloadHandler {
    typealias TriggerEvent = MacroResponsePayloadTriggerEvent
    typealias ResponseEvent = MacroOriginResponseEvent
}

struct MacroEventIdentifiers {
    let originID: ObjectIdentifier
    let responseID: ObjectIdentifier

    @BusEventPayloadInit
    init(originID: ObjectIdentifier, responseID: ObjectIdentifier) {
        self.originID = originID
        self.responseID = responseID
    }
}

@ResponseHandlerPayloadAndTypes(response: [
    .derived("originID", from: .triggerEventType),
    .derived("responseID", from: .handlerResponseID),
])
enum MacroAllDerivedResponseHandler: ResponsePayloadHandler {
    typealias TriggerEvent = MacroResponsePayloadTriggerEvent
    typealias ResponsePayload = MacroEventIdentifiers
}

private enum MacroShadowingTriggerEvent: SimpleBusEventType {
    static let eventType = ObjectIdentifier(String.self)
}

private enum MacroShadowingLinkedResponseEvent: SimpleBusEventType {
    typealias Payload = MacroEventIdentifiers

    static let eventType = ObjectIdentifier(Int.self)
}

@LinkedEventHandlerPayloadAndTypes(response: [
    .derived("originID", from: .triggerEventType),
    .derived("responseID", from: .responseEventType),
])
private enum MacroShadowingLinkedHandler: LinkedEventPayloadHandler {
    typealias TriggerEvent = MacroShadowingTriggerEvent
    typealias ResponseEvent = MacroShadowingLinkedResponseEvent
}

@RequestResponseHandlerPayloadAndTypes(response: [
    .derived("originID", from: .handlerRequestID),
    .derived("responseID", from: .handlerResponseID),
])
private enum MacroShadowingRequestResponseHandler: RequestResponsePayloadHandler {
    typealias ResponsePayload = MacroEventIdentifiers

    static let requestID = ObjectIdentifier(String.self)
    static let responseID = ObjectIdentifier(Int.self)
}

@ResponseHandlerPayloadAndTypes(response: [
    .derived("originID", from: .triggerEventType),
    .derived("responseID", from: .handlerResponseID),
])
private enum MacroShadowingResponseHandler: ResponsePayloadHandler {
    typealias TriggerEvent = MacroShadowingTriggerEvent
    typealias ResponsePayload = MacroEventIdentifiers

    static let responseID = ObjectIdentifier(Int.self)
}

private struct MacroSinglePayloadField {
    let value: String

    @BusEventPayloadInit
    init(payload: String) {
        value = payload
    }
}

@RequestResponseHandlerPayloadAndTypes(response: [.parameter("payload")])
private enum MacroSinglePayloadFieldHandler: RequestResponsePayloadHandler {
    typealias ResponsePayload = MacroSinglePayloadField
}

private enum MacroLinkedSinglePayloadFieldResponse: SimpleBusEventType {
    typealias Payload = MacroSinglePayloadField
}

@LinkedEventHandlerPayloadAndTypes(response: [.parameter("payload")])
private enum MacroLinkedSinglePayloadFieldHandler: LinkedEventPayloadHandler {
    typealias TriggerEvent = MacroResponseTriggerEvent
    typealias ResponseEvent = MacroLinkedSinglePayloadFieldResponse
}

@RequestResponseHandlerPayloadAndTypes(response: ["payload"])
private enum MacroWholePayloadHandler: RequestResponsePayloadHandler {
    typealias ResponsePayload = String
}

private extension MacroResponseBuilderHandler.TrackedTriggerEvent {
    func responseBuilderTriggerMessage() -> String { busEvent.payload.message }
}

private extension MacroResponseBuilderHandler.TrackedResponse {
    func responseBuilderScore() -> Int { busEvent.payload.score }
}

private extension MacroRequestResponseBuilderHandler.TrackedRequest {
    func requestBuilderMessage() -> String { busEvent.payload.message }
}

private extension MacroRequestResponseBuilderHandler.TrackedResponse {
    func requestBuilderScore() -> Int { busEvent.payload.score }
}

private extension MacroLinkedPayloadBuilderHandler.TrackedTriggerEvent {
    func linkedBuilderTriggerMessage() -> String { busEvent.payload.message }
}

private extension MacroLinkedPayloadBuilderHandler.TrackedResponse {
    func linkedBuilderScore() -> Int { busEvent.payload.score }
}

enum MacroLinkTriggerEvent: SimpleBusEventType {
    typealias Payload = String
}

enum MacroLinkResponseEvent: SimpleBusEventType {
    typealias Payload = Int
}

@LinkedEventHandlerTypes
enum MacroLinkedPayloadHandler: LinkedEventPayloadHandler {
    typealias TriggerEvent = MacroLinkTriggerEvent
    typealias ResponseEvent = MacroLinkResponseEvent
}

enum MacroLinkTrackedTriggerEvent: SimpleBusEventType {
    typealias Payload = Double
}

enum MacroLinkTrackedResponseEvent: SimpleBusEventType {
    typealias Payload = Bool
}

@LinkedEventHandlerTypes
enum MacroLinkedTrackedHandler: LinkedTrackedBusEventHandler {
    typealias TriggerEvent = MacroLinkTrackedTriggerEvent
    typealias ResponseEvent = MacroLinkTrackedResponseEvent
}

extension MacroLinkedPayloadHandler.TrackedTriggerEvent {
    func macroLinkTriggerMarker() -> String {
        "link trigger alias works"
    }
}

extension MacroLinkedPayloadHandler.TrackedResponse {
    func macroLinkResponseMarker() -> String {
        "link response alias works"
    }
}

extension MacroLinkedTrackedHandler.TrackedTriggerEvent {
    func macroLinkTrackedTriggerMarker() -> String {
        "link tracked trigger alias works"
    }
}

extension MacroLinkedTrackedHandler.TrackedResponse {
    func macroLinkTrackedResponseMarker() -> String {
        "link tracked response alias works"
    }
}

// MARK: - Support for send / sendAndWaitForResponse coverage

/// Records handler invocations so fire-and-forget `send(...)` variants are observable in order.
actor MacroSendLog {
    private(set) var entries: [String] = []
    func append(_ entry: String) {
        entries.append(entry)
    }
}

/// A `Void`-request controller used to drive `inputEvent:`-based typed sends from inside a handler.
@RequestResponseHandlerTypes
enum MacroTypedSendController: RequestResponseTrackedBusEventHandler {
    typealias ResponsePayload = String
}

/// Serial handler so fire-and-forget request sends are processed in a deterministic order for assertions.
@RequestResponseHandlerPayloadAndTypes(request: ["message", "count"])
enum MacroSerialCaptureHandler: RequestResponseTrackedBusEventHandler {
    typealias RequestPayload = MacroSimplePayload
    typealias ResponsePayload = String
    static let concurrencyType: EventBus.ConcurrencyType = .serial
}

/// Serial observer of `MacroPayloadDrivenEvent` (a `SimpleBusEventType`) used to exercise its typed `send(...)`.
@ResponseHandlerTypes
enum MacroDrivenEventObserver: ResponseTrackedBusEventHandler {
    typealias TriggerEvent = MacroPayloadDrivenEvent
    typealias ResponsePayload = Int
    static let concurrencyType: EventBus.ConcurrencyType = .serial
}

private extension MacroTypedSendController.TrackedRequest {
    func isTypedSendControllerRequest() -> Bool { busEvent.eventType == MacroTypedSendController.requestID }
}

private extension MacroTypedSendController.TrackedResponse {
    func typedSendControllerMessage() -> String { busEvent.payload }
}

private extension MacroDrivenEventObserver.TrackedTriggerEvent {
    func observedMessageCount() -> Int { busEvent.payload.count }
}

private extension MacroDrivenEventObserver.TrackedResponse {
    func observerResponseCount() -> Int { busEvent.payload }
}

@Suite("EventBusTests")
// swiftlint:disable:next type_body_length
struct EventBusTypeMacroIntegrationTests {
    @Test
    func simpleBusEventTypeMacroSupportsTrackedEventExtension() {
        let eventBus = EventBus()
        let trackedEvent = MacroSimpleEvent.TrackedEvent(
            busEvent: MacroSimpleEvent.event(payload: "hello"),
            eventBus: eventBus
        )

        #expect(trackedEvent.macroSimpleMarker() == "simple macro alias works")
    }

    @Test
    func trackedAliasesUseDefaultVoidPayloadsInAShadowingScope() {
        let voidTrackedEvent = TrackedBusEvent<ObjectIdentifier, Void>.self

        #expect(MacroPayloadShadowing.TypesOnly.TrackedEvent.self == voidTrackedEvent)
        #expect(MacroPayloadShadowing.PayloadAndTypes.TrackedEvent.self == voidTrackedEvent)
        #expect(MacroPayloadShadowing.ProtocolEvent.TrackedEvent.self == voidTrackedEvent)
        #expect(MacroPayloadShadowing.RequestResponseHandler.TrackedRequest.self == voidTrackedEvent)
        #expect(MacroPayloadShadowing.RequestResponseHandler.TrackedResponse.self == voidTrackedEvent)
        #expect(MacroPayloadShadowing.ResponseHandler.TrackedTriggerEvent.self == voidTrackedEvent)
        #expect(MacroPayloadShadowing.ResponseHandler.TrackedResponse.self == voidTrackedEvent)
    }

    @Test
    func simpleEventMacrosSupportExtensionsWithDefaultVoidPayloads() {
        let eventBus = EventBus()
        let typesOnly = MacroPayloadShadowing.TypesOnly.TrackedEvent(
            busEvent: MacroPayloadShadowing.TypesOnly.event(),
            eventBus: eventBus
        )
        let payloadAndTypes = MacroPayloadShadowing.PayloadAndTypes.TrackedEvent(
            busEvent: MacroPayloadShadowing.PayloadAndTypes.event(),
            eventBus: eventBus
        )

        #expect(typesOnly.isTypesOnlyEvent())
        #expect(payloadAndTypes.isPayloadAndTypesEvent())
    }

    @Test
    func busEventPayloadInitMacroAddsCanonicalPayloadInitializerHelpers() {
        let payload = MacroSimplePayload._eventBusPayloadInit(message: "hello")

        #expect(payload.message == "hello")
        #expect(payload.count == 1)
    }

    @Test
    func simpleBusEventPayloadAndTypesMacroAddsTypedEventConveniences() {
        let payload = MacroPayloadDrivenEvent.payload(message: "direct", count: 2)
        #expect(payload.message == "direct")
        #expect(payload.count == 2)

        let eventBus = EventBus()
        let trackedEvent = MacroPayloadDrivenEvent.TrackedEvent(
            busEvent: MacroPayloadDrivenEvent.event(message: "hello", count: 3),
            eventBus: eventBus
        )

        #expect(trackedEvent.message() == "hello")
        #expect(trackedEvent.busEvent.payload.count == 3)
    }

    @Test
    func payloadMacrosSupportUnlabeledSeparateAndKeywordInitializerLabels() {
        let payload = MacroLabeledPayload._eventBusPayloadInit(value: "default", payload: 1)
        #expect(payload.repeated == false)

        let event = MacroLabeledPayloadEvent.event(value: "value", payload: 2, repeat: true)
        #expect(event.payload.value == "value")
        #expect(event.payload.apiValue == 2)
        #expect(event.payload.repeated)

        let directPayload = MacroLabeledPayloadEvent.payload(value: "factory", payload: 3, repeat: true)
        #expect(directPayload.value == "factory")
        #expect(directPayload.apiValue == 3)
        #expect(directPayload.repeated)
    }

    @Test
    func responseHandlerPayloadAndTypesMacroAddsTypedTriggerEventConveniences() async throws {
        let busEvent = MacroPayloadResponseHandler.event(message: "hello", count: 3)

        #expect(busEvent.payload.message == "hello")
        #expect(busEvent.payload.count == 3)

        let eventBus = EventBus()
        eventBus.register(
            handlers: [
                MacroPayloadResponseHandler.handlerRegistration { payload in
                    "\(payload.message)-\(payload.count)"
                },
            ]
        )

        let result = try await MacroPayloadResponseHandler.sendAndWaitForResponse(
            eventBus: eventBus,
            message: "hello",
            count: 3
        )

        #expect(result.busEvent.payload == "hello-3")
    }

    @Test
    func responseTrackedBusEventHandlerPayloadMacroAddsTypedTriggerEventConveniences() async throws {
        let eventBus = EventBus()
        eventBus.register(
            handlers: [
                MacroTrackedResponseHandler.handlerRegistration { inputEvent in
                    await inputEvent.appendEvent(
                        MacroTrackedResponseHandler.response(
                            payload: "\(inputEvent.busEvent.payload.message)-\(inputEvent.busEvent.payload.count)"
                        )
                    )
                },
            ]
        )

        let result = try await MacroTrackedResponseHandler.sendAndWaitForResponse(
            eventBus: eventBus,
            message: "world",
            count: 4
        )

        #expect(result.busEvent.payload == "world-4")
    }

    @Test
    func responseHandlerTypeMacroSupportsTrackedAliasExtensions() {
        let eventBus = EventBus()
        let trackedTrigger = MacroResponseHandler.TrackedTriggerEvent(
            busEvent: MacroResponseTriggerEvent.event(),
            eventBus: eventBus
        )
        let trackedResponse = MacroResponseHandler.TrackedResponse(
            busEvent: MacroResponseHandler.response(payload: "done"),
            eventBus: eventBus
        )

        #expect(trackedTrigger.macroResponseTriggerMarker() == "response trigger alias works")
        #expect(trackedResponse.macroResponseMarker() == "response alias works")
    }

    @Test
    func requestResponseHandlerTypeMacroSupportsTrackedAliasExtensions() {
        let eventBus = EventBus()
        let trackedRequest = MacroRequestResponseHandler.TrackedRequest(
            busEvent: MacroRequestResponseHandler.request(payload: "value"),
            eventBus: eventBus
        )
        let trackedResponse = MacroRequestResponseHandler.TrackedResponse(
            busEvent: MacroRequestResponseHandler.response(payload: 7),
            eventBus: eventBus
        )

        #expect(trackedRequest.macroRequestMarker() == "request alias works")
        #expect(trackedResponse.macroRequestResponseMarker() == "request response alias works")
    }

    @Test
    func requestResponseHandlerPayloadAndTypesMacroAddsTypedRequestConveniences() async throws {
        let request = MacroPayloadRequestResponseHandler.request(message: "hello", count: 5)

        #expect(request.payload.message == "hello")
        #expect(request.payload.count == 5)

        let eventBus = EventBus()
        eventBus.register(
            handlers: [
                MacroPayloadRequestResponseHandler.handlerRegistration { payload in
                    "\(payload.message)-\(payload.count)"
                },
            ]
        )

        let result = try await MacroPayloadRequestResponseHandler.sendAndWaitForResponse(
            eventBus: eventBus,
            message: "hello",
            count: 5
        )

        #expect(result.busEvent.payload == "hello-5")
    }

    @Test
    func requestResponseTrackedBusEventHandlerPayloadMacroAddsTypedRequestConveniences() async throws {
        let eventBus = EventBus()
        eventBus.register(
            handlers: [
                MacroTrackedRequestResponseHandler.handlerRegistration { inputEvent in
                    await inputEvent.appendEvent(
                        MacroTrackedRequestResponseHandler.response(
                            payload: "\(inputEvent.busEvent.payload.message)-\(inputEvent.busEvent.payload.count)"
                        )
                    )
                },
            ]
        )

        let result = try await MacroTrackedRequestResponseHandler.sendAndWaitForResponse(
            eventBus: eventBus,
            message: "world",
            count: 6
        )

        #expect(result.busEvent.payload == "world-6")
    }

    @Test
    func responseHandlerPayloadAndTypesMacroAddsTypedResponseBuilder() {
        let triggerPayload = MacroResponseBuilderHandler.triggerPayload(message: "trigger", count: 2)
        let responsePayload = MacroResponseBuilderHandler.payload(label: "response", score: 4)
        #expect(triggerPayload.message == "trigger")
        #expect(triggerPayload.count == 2)
        #expect(responsePayload.label == "response")
        #expect(responsePayload.score == 4)

        let eventBus = EventBus()
        let trigger = MacroResponseBuilderHandler.TrackedTriggerEvent(
            busEvent: MacroResponseBuilderHandler.event(message: "hello", count: 3),
            eventBus: eventBus
        )
        let response = MacroResponseBuilderHandler.TrackedResponse(
            busEvent: MacroResponseBuilderHandler.response(label: "done", score: 5),
            eventBus: eventBus
        )

        #expect(trigger.responseBuilderTriggerMessage() == "hello")
        #expect(trigger.busEvent.payload.count == 3)
        #expect(response.busEvent.payload.label == "done")
        #expect(response.responseBuilderScore() == 5)
    }

    @Test
    func requestResponseHandlerPayloadAndTypesMacroAddsTypedResponseBuilder() {
        let requestPayload = MacroRequestResponseBuilderHandler.requestPayload(message: "request", count: 3)
        let responsePayload = MacroRequestResponseBuilderHandler.payload(label: "response", score: 4)
        #expect(requestPayload.message == "request")
        #expect(requestPayload.count == 3)
        #expect(responsePayload.label == "response")
        #expect(responsePayload.score == 4)

        let eventBus = EventBus()
        let request = MacroRequestResponseBuilderHandler.TrackedRequest(
            busEvent: MacroRequestResponseBuilderHandler.request(message: "hello", count: 2),
            eventBus: eventBus
        )
        let response = MacroRequestResponseBuilderHandler.TrackedResponse(
            busEvent: MacroRequestResponseBuilderHandler.response(label: "ok", score: 9),
            eventBus: eventBus
        )

        #expect(request.requestBuilderMessage() == "hello")
        #expect(request.busEvent.payload.count == 2)
        #expect(response.busEvent.payload.label == "ok")
        #expect(response.requestBuilderScore() == 9)
    }

    @Test
    func linkedEventHandlerPayloadAndTypesMacroAddsTypedBuilders() {
        let triggerPayload = MacroLinkedPayloadBuilderHandler.triggerPayload(message: "trigger", count: 3)
        let responsePayload = MacroLinkedPayloadBuilderHandler.payload(label: "response", score: 4)
        #expect(triggerPayload.message == "trigger")
        #expect(triggerPayload.count == 3)
        #expect(responsePayload.label == "response")
        #expect(responsePayload.score == 4)

        let eventBus = EventBus()
        let trigger = MacroLinkedPayloadBuilderHandler.TrackedTriggerEvent(
            busEvent: MacroLinkedPayloadBuilderHandler.event(message: "hello", count: 4),
            eventBus: eventBus
        )
        let response = MacroLinkedPayloadBuilderHandler.TrackedResponse(
            busEvent: MacroLinkedPayloadBuilderHandler.response(label: "done", score: 7),
            eventBus: eventBus
        )

        #expect(trigger.linkedBuilderTriggerMessage() == "hello")
        #expect(trigger.busEvent.payload.count == 4)
        #expect(response.busEvent.payload.label == "done")
        #expect(response.linkedBuilderScore() == 7)
    }

    @Test
    func singlePayloadArgumentsAreUnlabeledInFactoriesBuildersAndSendHelpers() async throws {
        let eventBus = EventBus()
        eventBus.register(handlers: [
            MacroSingleFieldHandler.handlerRegistration { request in
                MacroSingleFieldHandler.payload("Received \(request.message)")
            },
        ])

        #expect(MacroSingleFieldEvent.payload("event").message == "event")
        #expect(MacroSingleFieldEvent.event("event").payload.message == "event")
        #expect(MacroSingleFieldHandler.requestPayload("request").message == "request")
        #expect(MacroSingleFieldHandler.request("request").payload.message == "request")
        #expect(MacroSingleFieldHandler.response("response").payload.message == "response")

        let response = try await MacroSingleFieldHandler.sendAndWaitForResponse(
            eventBus: eventBus,
            "request",
            timeout: .seconds(1)
        )
        #expect(response.busEvent.payload.message == "Received request")

        let inputEvent = MacroSingleFieldEvent.TrackedEvent(
            busEvent: MacroSingleFieldEvent.event("trigger"),
            eventBus: eventBus
        )
        await MacroSingleFieldEvent.send(eventBus: eventBus, "from bus")
        await MacroSingleFieldEvent.send(inputEvent: inputEvent, "from input")

        let chainedResponse = try await MacroSingleFieldHandler.sendAndWaitForResponse(
            inputEvent: inputEvent,
            "chained request",
            timeout: .seconds(1)
        )
        #expect(chainedResponse?.busEvent.payload.message == "Received chained request")
    }

    @Test
    func derivedResponsePayloadsUseTheIdentifierFromTheirHandler() {
        let requestPayload = MacroDerivedRequestResponseHandler.payload("request-response")
        let requestResponse = MacroDerivedRequestResponseHandler.response("request-response")
        #expect(requestPayload.originID == MacroDerivedRequestResponseHandler.requestID)
        #expect(requestPayload.result == "request-response")
        #expect(requestPayload.responseID == MacroDerivedRequestResponseHandler.responseID)
        #expect(requestResponse.payload.originID == requestPayload.originID)
        #expect(requestResponse.payload.result == requestPayload.result)
        #expect(requestResponse.payload.responseID == requestPayload.responseID)

        let linkedPayload = MacroDerivedLinkedHandler.payload("linked")
        let linkedResponse = MacroDerivedLinkedHandler.response("linked")
        #expect(linkedPayload.originID == MacroResponsePayloadTriggerEvent.eventType)
        #expect(linkedPayload.result == "linked")
        #expect(linkedPayload.responseID == MacroOriginResponseEvent.eventType)
        #expect(linkedResponse.payload.originID == linkedPayload.originID)
        #expect(linkedResponse.payload.result == linkedPayload.result)
        #expect(linkedResponse.payload.responseID == linkedPayload.responseID)
        #expect(linkedResponse.eventType == MacroOriginResponseEvent.eventType)
        #expect(linkedResponse.eventType != linkedPayload.originID)
    }

    @Test
    func derivedIDsMatchTheEventsWhenHandlerPropertiesShadowThem() {
        let request = MacroShadowingRequestResponseHandler.request()
        let requestResponse = MacroShadowingRequestResponseHandler.response()
        let response = MacroShadowingResponseHandler.response()

        #expect(requestResponse.payload.originID == request.eventType)
        #expect(requestResponse.payload.responseID == requestResponse.eventType)
        #expect(response.payload.responseID == response.eventType)
        #expect(response.payload.originID == MacroShadowingTriggerEvent.event().eventType)
    }

    @Test
    func linkedDerivedIDsMatchTheRoutedEventsWhenEventTypesShadowThem() async throws {
        let eventBus = EventBus()
        eventBus.register(handlers: [
            MacroShadowingLinkedHandler.handlerRegistration { MacroShadowingLinkedHandler.payload() },
        ])
        let trigger = MacroShadowingTriggerEvent.event()
        let response = try await MacroShadowingLinkedHandler.sendAndWaitForResponse(
            eventBus: eventBus,
            timeout: .seconds(1)
        )

        #expect(response.busEvent.payload.originID == trigger.eventType)
        #expect(response.busEvent.payload.responseID == response.busEvent.eventType)
    }

    @Test
    func explicitSinglePayloadFieldBuildsThePayloadForTheExistingResponseOverload() {
        let payload = MacroSinglePayloadFieldHandler.payload("field value")
        let response = MacroSinglePayloadFieldHandler.response(payload: payload)
        let wholePayloadResponse = MacroWholePayloadHandler.response(payload: "whole payload")

        #expect(payload.value == "field value")
        #expect(response.payload.value == payload.value)
        #expect(wholePayloadResponse.payload == "whole payload")
    }

    @Test
    func linkedResponseConvenienceBuildsTheDeclaredResponseEvent() {
        let payload = MacroLinkedSinglePayloadFieldHandler.payload("field value")
        let response = MacroLinkedSinglePayloadFieldHandler.response(payload: payload)
        let directResponse = MacroLinkedSinglePayloadFieldHandler.ResponseEvent.event(payload: payload)

        #expect(response.eventType == directResponse.eventType)
        #expect(response.payload.value == "field value")
        #expect(response.payload.value == directResponse.payload.value)
    }

    @Test
    func fullyDerivedResponseHasZeroArgumentFactories() {
        let payload = MacroAllDerivedResponseHandler.payload()
        let response = MacroAllDerivedResponseHandler.response()

        #expect(payload.originID == MacroResponsePayloadTriggerEvent.eventType)
        #expect(payload.responseID == MacroAllDerivedResponseHandler.responseID)
        #expect(response.payload.originID == payload.originID)
        #expect(response.payload.responseID == payload.responseID)
    }

    @Test
    func linkedEventPayloadHandlerTypeMacroSupportsTrackedAliasExtensions() {
        let eventBus = EventBus()
        let trackedTrigger = MacroLinkedPayloadHandler.TrackedTriggerEvent(
            busEvent: MacroLinkTriggerEvent.event(payload: "hello"),
            eventBus: eventBus
        )
        let trackedResponse = MacroLinkedPayloadHandler.TrackedResponse(
            busEvent: MacroLinkResponseEvent.event(payload: 7),
            eventBus: eventBus
        )

        #expect(trackedTrigger.macroLinkTriggerMarker() == "link trigger alias works")
        #expect(trackedResponse.macroLinkResponseMarker() == "link response alias works")
    }

    @Test
    func linkedTrackedBusEventHandlerTypeMacroSupportsTrackedAliasExtensions() {
        let eventBus = EventBus()
        let trackedTrigger = MacroLinkedTrackedHandler.TrackedTriggerEvent(
            busEvent: MacroLinkTrackedTriggerEvent.event(payload: 1.5),
            eventBus: eventBus
        )
        let trackedResponse = MacroLinkedTrackedHandler.TrackedResponse(
            busEvent: MacroLinkTrackedResponseEvent.event(payload: true),
            eventBus: eventBus
        )

        #expect(trackedTrigger.macroLinkTrackedTriggerMarker() == "link tracked trigger alias works")
        #expect(trackedResponse.macroLinkTrackedResponseMarker() == "link tracked response alias works")
    }

    // MARK: - Typed send / sendAndWaitForResponse coverage

    @Test
    func simpleBusEventPayloadMacroSupportsTypedSends() async throws {
        let eventBus = EventBus(defaultTimeout: .seconds(1))
        let log = MacroSendLog()
        eventBus.register(handlers: [
            MacroDrivenEventObserver.handlerRegistration { inputEvent in
                await log.append("\(inputEvent.busEvent.payload.message)-\(inputEvent.observedMessageCount())")
                return await inputEvent.appendEvent(
                    MacroDrivenEventObserver.response(payload: inputEvent.observedMessageCount())
                )
            },
            MacroTypedSendController.handlerRegistration { inputEvent in
                #expect(inputEvent.isTypedSendControllerRequest())
                // typed send(inputEvent:...) — fire-and-forget from within a handler
                await MacroPayloadDrivenEvent.send(inputEvent: inputEvent, message: "fromHandler", count: 20)
                return await inputEvent.appendEvent(MacroTypedSendController.response(payload: "done"))
            },
        ])

        // typed send(eventBus:...) — fire-and-forget from the bus
        await MacroPayloadDrivenEvent.send(eventBus: eventBus, message: "fromBus", count: 10)
        let controllerResponse = try await MacroTypedSendController.sendAndWaitForResponse(eventBus: eventBus)
        #expect(controllerResponse.typedSendControllerMessage() == "done")
        // serial observer guarantees prior sends are processed before this flush completes
        let observerResponse = try await MacroDrivenEventObserver.sendAndWaitForResponse(
            eventBus: eventBus,
            payload: MacroSimplePayload(message: "flush", count: 30)
        )
        #expect(observerResponse.observerResponseCount() == 30)

        let entries = await log.entries
        #expect(entries.contains("fromBus-10"))
        #expect(entries.contains("fromHandler-20"))
        #expect(entries.last == "flush-30")
    }

    @Test
    func responseHandlerPayloadMacroSupportsTypedSendAndWaitFromHandler() async throws {
        let eventBus = EventBus(defaultTimeout: .seconds(1))
        eventBus.register(handlers: [
            MacroTrackedResponseHandler.handlerRegistration { inputEvent in
                await inputEvent.appendEvent(
                    MacroTrackedResponseHandler.response(
                        payload: "\(inputEvent.busEvent.payload.message)-\(inputEvent.busEvent.payload.count)"
                    )
                )
            },
            MacroTypedSendController.handlerRegistration { inputEvent in
                // typed sendAndWaitForResponse(inputEvent:...)
                guard let downstream = try await MacroTrackedResponseHandler.sendAndWaitForResponse(
                    inputEvent: inputEvent,
                    message: "trigger",
                    count: 5
                ) else {
                    return nil
                }
                return await downstream.appendEvent(MacroTypedSendController.response(payload: downstream.busEvent.payload))
            },
        ])

        let result = try await MacroTypedSendController.sendAndWaitForResponse(eventBus: eventBus)
        #expect(result.busEvent.payload == "trigger-5")
    }

    @Test
    func requestResponseHandlerPayloadMacroSupportsTypedSendAndWaitFromHandler() async throws {
        let eventBus = EventBus(defaultTimeout: .seconds(1))
        eventBus.register(handlers: [
            MacroTrackedRequestResponseHandler.handlerRegistration { inputEvent in
                await inputEvent.appendEvent(
                    MacroTrackedRequestResponseHandler.response(
                        payload: "\(inputEvent.busEvent.payload.message)-\(inputEvent.busEvent.payload.count)"
                    )
                )
            },
            MacroTypedSendController.handlerRegistration { inputEvent in
                // typed sendAndWaitForResponse(inputEvent:...)
                guard let downstream = try await MacroTrackedRequestResponseHandler.sendAndWaitForResponse(
                    inputEvent: inputEvent,
                    message: "request",
                    count: 8
                ) else {
                    return nil
                }
                return await downstream.appendEvent(MacroTypedSendController.response(payload: downstream.busEvent.payload))
            },
        ])

        let result = try await MacroTypedSendController.sendAndWaitForResponse(eventBus: eventBus)
        #expect(result.busEvent.payload == "request-8")
    }

    @Test
    func requestResponseHandlerPayloadMacroSupportsTypedFireAndForgetSends() async throws {
        let eventBus = EventBus(defaultTimeout: .seconds(1))
        let log = MacroSendLog()
        eventBus.register(handlers: [
            MacroSerialCaptureHandler.handlerRegistration { inputEvent in
                await log.append("\(inputEvent.busEvent.payload.message)-\(inputEvent.busEvent.payload.count)")
                return await inputEvent.appendEvent(MacroSerialCaptureHandler.response(payload: "ok"))
            },
            MacroTypedSendController.handlerRegistration { inputEvent in
                // typed send(inputEvent:...) — fire-and-forget from within a handler
                await MacroSerialCaptureHandler.send(inputEvent: inputEvent, message: "fromHandler", count: 2)
                return await inputEvent.appendEvent(MacroTypedSendController.response(payload: "done"))
            },
        ])

        // typed send(eventBus:...) — fire-and-forget from the bus
        await MacroSerialCaptureHandler.send(eventBus: eventBus, message: "fromBus", count: 1)
        _ = try await MacroTypedSendController.sendAndWaitForResponse(eventBus: eventBus)
        // serial handler guarantees prior sends are processed before this flush completes
        _ = try await MacroSerialCaptureHandler.sendAndWaitForResponse(eventBus: eventBus, message: "flush", count: 3)

        let entries = await log.entries
        #expect(entries.contains("fromBus-1"))
        #expect(entries.contains("fromHandler-2"))
        #expect(entries.last == "flush-3")
    }

    @Test
    func linkedEventHandlerPayloadMacroSupportsTypedSendAndWait() async throws {
        let eventBus = EventBus(defaultTimeout: .seconds(1))
        eventBus.register(handlers: [
            MacroLinkedPayloadBuilderHandler.handlerRegistration { payload in
                MacroResponseData(label: payload.message, score: payload.count)
            },
            MacroTypedSendController.handlerRegistration { inputEvent in
                // typed sendAndWaitForResponse(inputEvent:...)
                guard let downstream = try await MacroLinkedPayloadBuilderHandler.sendAndWaitForResponse(
                    inputEvent: inputEvent,
                    message: "linked",
                    count: 3
                ) else {
                    return nil
                }
                return await downstream.appendEvent(MacroTypedSendController.response(payload: downstream.busEvent.payload.label))
            },
        ])

        // typed sendAndWaitForResponse(eventBus:...)
        let direct = try await MacroLinkedPayloadBuilderHandler.sendAndWaitForResponse(
            eventBus: eventBus,
            message: "hola",
            count: 9
        )
        #expect(direct.busEvent.payload.label == "hola")
        #expect(direct.busEvent.payload.score == 9)

        // typed sendAndWaitForResponse(inputEvent:...) via the controller
        let chained = try await MacroTypedSendController.sendAndWaitForResponse(eventBus: eventBus)
        #expect(chained.busEvent.payload == "linked")
    }
}
