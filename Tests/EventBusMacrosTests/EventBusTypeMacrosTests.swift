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

// Expansion snapshots preserve generated formatting and intentionally keep related cases together.
// swiftlint:disable file_length

#if os(macOS)
@testable import EventBusMacros
import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import XCTest

// swiftlint:disable:next type_body_length
final class EventBusTypeMacrosTests: XCTestCase {
    func testBusEventPayloadInitExpansion() {
        assertMacroExpansion(
            """
            struct ExamplePayload {
                @BusEventPayloadInit
                init(message: String, count: Int = 1) {}
            }
            """,
            expandedSource: """
            struct ExamplePayload {
                init(message: String, count: Int = 1) {}

                enum _EventBusPayloadInitMetadata_message_count {
                    typealias `message` = String

                    typealias `count` = Int

                    static var `default_count`: `count` {
                        1
                    }
                }

                // swiftlint:disable:next function_parameter_count
                static func _eventBusPayloadInit(message: String, count: Int = 1) -> Self {
                    Self(message: message, count: count)
                }
            }
            """,
            macros: [
                "BusEventPayloadInit": BusEventPayloadInitMacro.self,
            ]
        )
    }

    // Expansion snapshot preserves generated single-line convenience signatures.
    // swiftlint:disable line_length
    func testSimpleBusEventPayloadAndTypesExpansion() {
        assertMacroExpansion(
            """
            @SimpleBusEventPayloadAndTypes("message", "count")
            enum MyEvent: SimpleBusEventType {
                typealias Payload = ExamplePayload
            }
            """,
            expandedSource: """
            enum MyEvent: SimpleBusEventType {
                typealias Payload = ExamplePayload

                typealias TrackedEvent = TrackedBusEvent<ObjectIdentifier, Self.Payload>

                // swiftlint:disable:next function_parameter_count
                static func payload(message: Self.Payload._EventBusPayloadInitMetadata_message_count.`message`, count: Self.Payload._EventBusPayloadInitMetadata_message_count.`count`) -> Self.Payload {
                    Self.Payload._eventBusPayloadInit(message: message, count: count)
                }

                // swiftlint:disable:next function_parameter_count
                static func event(message: Self.Payload._EventBusPayloadInitMetadata_message_count.`message`, count: Self.Payload._EventBusPayloadInitMetadata_message_count.`count`) -> Event {
                    Self.event(payload: Self.payload(message: message, count: count))
                }

                // swiftlint:disable:next function_parameter_count
                static func send(inputEvent: AnyTrackedBusEventType, message: Self.Payload._EventBusPayloadInitMetadata_message_count.`message`, count: Self.Payload._EventBusPayloadInitMetadata_message_count.`count`) async {
                    await Self.send(inputEvent: inputEvent, payload: Self.payload(message: message, count: count))
                }

                // swiftlint:disable:next function_parameter_count
                static func send(eventBus: EventBus, message: Self.Payload._EventBusPayloadInitMetadata_message_count.`message`, count: Self.Payload._EventBusPayloadInitMetadata_message_count.`count`) async {
                    await Self.send(eventBus: eventBus, payload: Self.payload(message: message, count: count))
                }
            }
            """,
            macros: [
                "SimpleBusEventPayloadAndTypes": SimpleBusEventPayloadAndTypesMacro.self,
            ]
        )
    }
    // swiftlint:enable line_length

    func testSimpleBusEventPayloadAndTypesSkipsDuplicatePayloadHelpers() {
        assertMacroExpansion(
            """
            @SimpleBusEventPayloadAndTypes("payload")
            enum MyEvent: SimpleBusEventType {
                typealias Payload = String
            }
            """,
            expandedSource: """
            enum MyEvent: SimpleBusEventType {
                typealias Payload = String

                typealias TrackedEvent = TrackedBusEvent<ObjectIdentifier, Self.Payload>
            }
            """,
            macros: [
                "SimpleBusEventPayloadAndTypes": SimpleBusEventPayloadAndTypesMacro.self,
            ]
        )
    }

    func testSimpleEventMacrosUseDefaultVoidPayloadWithoutAnAlias() {
        assertMacroExpansion(
            """
            enum Scope {
                typealias Payload = String

                @SimpleBusEventTypes
                enum TypesOnly: SimpleBusEventType {
                }

                @SimpleBusEventPayloadAndTypes()
                final class PayloadAndTypes: SimpleBusEventType {
                }
            }
            """,
            expandedSource: """
            enum Scope {
                typealias Payload = String
                enum TypesOnly: SimpleBusEventType {

                    typealias TrackedEvent = TrackedBusEvent<ObjectIdentifier, Self.Payload>
                }
                final class PayloadAndTypes: SimpleBusEventType {

                    typealias TrackedEvent = TrackedBusEvent<ObjectIdentifier, PayloadAndTypes.Payload>
                }
            }
            """,
            macros: [
                "SimpleBusEventTypes": SimpleBusEventTypesMacro.self,
                "SimpleBusEventPayloadAndTypes": SimpleBusEventPayloadAndTypesMacro.self,
            ]
        )
    }

    func testSimpleBusEventTypesExpansion() {
        assertMacroExpansion(
            """
            @SimpleBusEventTypes
            enum MyEvent: SimpleBusEventType {
                typealias Payload = String
            }
            """,
            expandedSource: """
            enum MyEvent: SimpleBusEventType {
                typealias Payload = String

                typealias TrackedEvent = TrackedBusEvent<ObjectIdentifier, Self.Payload>
            }
            """,
            macros: [
                "SimpleBusEventTypes": SimpleBusEventTypesMacro.self,
            ]
        )
    }

    // Expansion snapshot preserves generated single-line payload parameter lists.
    // swiftlint:disable line_length
    func testResponseHandlerPayloadAndTypesExpansion() {
        assertMacroExpansion(
            """
            @ResponseHandlerPayloadAndTypes(triggerEvent: ["message", "count"])
            enum MyHandler: ResponsePayloadHandler {
                typealias TriggerEvent = ExampleTriggerEvent
                typealias ResponsePayload = String
            }
            """,
            expandedSource: """
            enum MyHandler: ResponsePayloadHandler {
                typealias TriggerEvent = ExampleTriggerEvent
                typealias ResponsePayload = String

                typealias TrackedTriggerEvent = TrackedBusEvent<ObjectIdentifier, Self.TriggerEventPayload>

                typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, Self.ResponsePayload>

                // swiftlint:disable:next function_parameter_count
                static func triggerPayload(message: Self.TriggerEventPayload._EventBusPayloadInitMetadata_message_count.`message`, count: Self.TriggerEventPayload._EventBusPayloadInitMetadata_message_count.`count`) -> Self.TriggerEventPayload {
                    Self.TriggerEventPayload._eventBusPayloadInit(message: message, count: count)
                }

                // swiftlint:disable:next function_parameter_count
                static func event(message: Self.TriggerEventPayload._EventBusPayloadInitMetadata_message_count.`message`, count: Self.TriggerEventPayload._EventBusPayloadInitMetadata_message_count.`count`) -> TriggerEvent.Event {
                    Self.event(payload: Self.triggerPayload(message: message, count: count))
                }

                // swiftlint:disable:next function_parameter_count
                static func sendAndWaitForResponse(
                    inputEvent: AnyTrackedBusEventType,
                    message: Self.TriggerEventPayload._EventBusPayloadInitMetadata_message_count.`message`, count: Self.TriggerEventPayload._EventBusPayloadInitMetadata_message_count.`count`,
                    timeout: Duration? = nil
                ) async throws -> TrackedResponse? {
                    try await Self.sendAndWaitForResponse(
                        inputEvent: inputEvent,
                        payload: Self.triggerPayload(message: message, count: count),
                        timeout: timeout
                    )
                }

                // swiftlint:disable:next function_parameter_count
                static func sendAndWaitForResponse(
                    eventBus: EventBus,
                    message: Self.TriggerEventPayload._EventBusPayloadInitMetadata_message_count.`message`, count: Self.TriggerEventPayload._EventBusPayloadInitMetadata_message_count.`count`,
                    timeout: Duration? = nil
                ) async throws -> TrackedResponse {
                    try await Self.sendAndWaitForResponse(
                        eventBus: eventBus,
                        payload: Self.triggerPayload(message: message, count: count),
                        timeout: timeout
                    )
                }
            }
            """,
            macros: [
                "ResponseHandlerPayloadAndTypes": ResponseHandlerPayloadAndTypesMacro.self,
            ]
        )
    }
    // swiftlint:enable line_length

    func testResponseHandlerTypesExpansion() {
        assertMacroExpansion(
            """
            @ResponseHandlerTypes
            enum MyHandler: ResponsePayloadHandler {
                typealias TriggerEvent = MyTriggerEvent
                typealias ResponsePayload = String
            }
            """,
            expandedSource: """
            enum MyHandler: ResponsePayloadHandler {
                typealias TriggerEvent = MyTriggerEvent
                typealias ResponsePayload = String

                typealias TrackedTriggerEvent = TrackedBusEvent<ObjectIdentifier, Self.TriggerEventPayload>

                typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, Self.ResponsePayload>
            }
            """,
            macros: [
                "ResponseHandlerTypes": ResponseHandlerTypesMacro.self,
            ]
        )
    }

    func testRequestResponseHandlerTypesExpansion() {
        assertMacroExpansion(
            """
            @RequestResponseHandlerTypes
            enum MyHandler: RequestResponsePayloadHandler {
                typealias RequestPayload = String
                typealias ResponsePayload = Int
            }
            """,
            expandedSource: """
            enum MyHandler: RequestResponsePayloadHandler {
                typealias RequestPayload = String
                typealias ResponsePayload = Int

                typealias TrackedRequest = TrackedBusEvent<ObjectIdentifier, Self.RequestPayload>

                typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, Self.ResponsePayload>
            }
            """,
            macros: [
                "RequestResponseHandlerTypes": RequestResponseHandlerTypesMacro.self,
            ]
        )
    }

    func testLinkedEventHandlerTypesExpansion() {
        assertMacroExpansion(
            """
            @LinkedEventHandlerTypes
            enum MyHandler: LinkedEventPayloadHandler {
                typealias TriggerEvent = MyTriggerEvent
                typealias ResponseEvent = MyResponseEvent
            }
            """,
            expandedSource: """
            enum MyHandler: LinkedEventPayloadHandler {
                typealias TriggerEvent = MyTriggerEvent
                typealias ResponseEvent = MyResponseEvent

                typealias TrackedTriggerEvent = TrackedBusEvent<ObjectIdentifier, Self.TriggerEventPayload>

                typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, Self.ResponseEvent.Payload>
            }
            """,
            macros: [
                "LinkedEventHandlerTypes": LinkedEventHandlerTypesMacro.self,
            ]
        )
    }

    // Expansion snapshot preserves generated single-line payload parameter lists.
    // swiftlint:disable line_length
    func testRequestResponseHandlerPayloadAndTypesExpansion() {
        assertMacroExpansion(
            """
            @RequestResponseHandlerPayloadAndTypes(request: ["message", "count"])
            enum MyHandler: RequestResponsePayloadHandler {
                typealias RequestPayload = ExamplePayload
                typealias ResponsePayload = Int
            }
            """,
            expandedSource: """
            enum MyHandler: RequestResponsePayloadHandler {
                typealias RequestPayload = ExamplePayload
                typealias ResponsePayload = Int

                typealias TrackedRequest = TrackedBusEvent<ObjectIdentifier, Self.RequestPayload>

                typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, Self.ResponsePayload>

                // swiftlint:disable:next function_parameter_count
                static func requestPayload(message: Self.RequestPayload._EventBusPayloadInitMetadata_message_count.`message`, count: Self.RequestPayload._EventBusPayloadInitMetadata_message_count.`count`) -> Self.RequestPayload {
                    Self.RequestPayload._eventBusPayloadInit(message: message, count: count)
                }

                // swiftlint:disable:next function_parameter_count
                static func request(message: Self.RequestPayload._EventBusPayloadInitMetadata_message_count.`message`, count: Self.RequestPayload._EventBusPayloadInitMetadata_message_count.`count`) -> Request {
                    Self.request(payload: Self.requestPayload(message: message, count: count))
                }

                // swiftlint:disable:next function_parameter_count
                static func send(inputEvent: AnyTrackedBusEventType, message: Self.RequestPayload._EventBusPayloadInitMetadata_message_count.`message`, count: Self.RequestPayload._EventBusPayloadInitMetadata_message_count.`count`) async {
                    await Self.send(inputEvent: inputEvent, payload: Self.requestPayload(message: message, count: count))
                }

                // swiftlint:disable:next function_parameter_count
                static func send(eventBus: EventBus, message: Self.RequestPayload._EventBusPayloadInitMetadata_message_count.`message`, count: Self.RequestPayload._EventBusPayloadInitMetadata_message_count.`count`) async {
                    await Self.send(eventBus: eventBus, payload: Self.requestPayload(message: message, count: count))
                }

                // swiftlint:disable:next function_parameter_count
                static func sendAndWaitForResponse(
                    inputEvent: AnyTrackedBusEventType,
                    message: Self.RequestPayload._EventBusPayloadInitMetadata_message_count.`message`, count: Self.RequestPayload._EventBusPayloadInitMetadata_message_count.`count`,
                    timeout: Duration? = nil
                ) async throws -> TrackedResponse? {
                    try await Self.sendAndWaitForResponse(
                        inputEvent: inputEvent,
                        payload: Self.requestPayload(message: message, count: count),
                        timeout: timeout
                    )
                }

                // swiftlint:disable:next function_parameter_count
                static func sendAndWaitForResponse(
                    eventBus: EventBus,
                    message: Self.RequestPayload._EventBusPayloadInitMetadata_message_count.`message`, count: Self.RequestPayload._EventBusPayloadInitMetadata_message_count.`count`,
                    timeout: Duration? = nil
                ) async throws -> TrackedResponse {
                    try await Self.sendAndWaitForResponse(
                        eventBus: eventBus,
                        payload: Self.requestPayload(message: message, count: count),
                        timeout: timeout
                    )
                }
            }
            """,
            macros: [
                "RequestResponseHandlerPayloadAndTypes": RequestResponseHandlerPayloadAndTypesMacro.self,
            ]
        )
    }
    // swiftlint:enable line_length

    func testResponseHandlerPayloadAndTypesEmitsResponseBuilder() {
        assertMacroExpansion(
            """
            @ResponseHandlerPayloadAndTypes(response: ["status"])
            enum MyHandler: ResponsePayloadHandler {
                typealias TriggerEvent = MyTriggerEvent
                typealias ResponsePayload = ExampleResponse
            }
            """,
            expandedSource: """
            enum MyHandler: ResponsePayloadHandler {
                typealias TriggerEvent = MyTriggerEvent
                typealias ResponsePayload = ExampleResponse

                typealias TrackedTriggerEvent = TrackedBusEvent<ObjectIdentifier, Self.TriggerEventPayload>

                typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, Self.ResponsePayload>

                // swiftlint:disable:next function_parameter_count
                static func payload(status: Self.ResponsePayload._EventBusPayloadInitMetadata_status.`status`) -> Self.ResponsePayload {
                    Self.ResponsePayload._eventBusPayloadInit(status: status)
                }

                // swiftlint:disable:next function_parameter_count
                static func response(status: Self.ResponsePayload._EventBusPayloadInitMetadata_status.`status`) -> Response {
                    Self.response(payload: Self.payload(status: status))
                }
            }
            """,
            macros: [
                "ResponseHandlerPayloadAndTypes": ResponseHandlerPayloadAndTypesMacro.self,
            ]
        )
    }

    func testRequestResponseHandlerPayloadAndTypesEmitsResponseBuilder() {
        assertMacroExpansion(
            """
            @RequestResponseHandlerPayloadAndTypes(response: ["status"])
            enum MyHandler: RequestResponsePayloadHandler {
                typealias RequestPayload = ExampleRequest
                typealias ResponsePayload = ExampleResponse
            }
            """,
            expandedSource: """
            enum MyHandler: RequestResponsePayloadHandler {
                typealias RequestPayload = ExampleRequest
                typealias ResponsePayload = ExampleResponse

                typealias TrackedRequest = TrackedBusEvent<ObjectIdentifier, Self.RequestPayload>

                typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, Self.ResponsePayload>

                // swiftlint:disable:next function_parameter_count
                static func payload(status: Self.ResponsePayload._EventBusPayloadInitMetadata_status.`status`) -> Self.ResponsePayload {
                    Self.ResponsePayload._eventBusPayloadInit(status: status)
                }

                // swiftlint:disable:next function_parameter_count
                static func response(status: Self.ResponsePayload._EventBusPayloadInitMetadata_status.`status`) -> Response {
                    Self.response(payload: Self.payload(status: status))
                }
            }
            """,
            macros: [
                "RequestResponseHandlerPayloadAndTypes": RequestResponseHandlerPayloadAndTypesMacro.self,
            ]
        )
    }

    func testLinkedEventHandlerPayloadAndTypesExpansion() {
        assertMacroExpansion(
            """
            @LinkedEventHandlerPayloadAndTypes(triggerEvent: ["startTime"], response: ["summary"])
            enum ReportLunch: LinkedTrackedBusEventHandler {
                typealias TriggerEvent = LunchStarted
                typealias ResponseEvent = LunchReport
            }
            """,
            expandedSource: """
            enum ReportLunch: LinkedTrackedBusEventHandler {
                typealias TriggerEvent = LunchStarted
                typealias ResponseEvent = LunchReport

                typealias TrackedTriggerEvent = TrackedBusEvent<ObjectIdentifier, Self.TriggerEventPayload>

                typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, Self.ResponseEvent.Payload>

                // swiftlint:disable:next function_parameter_count
                static func triggerPayload(startTime: Self.TriggerEventPayload._EventBusPayloadInitMetadata_startTime.`startTime`) -> Self.TriggerEventPayload {
                    Self.TriggerEventPayload._eventBusPayloadInit(startTime: startTime)
                }

                // swiftlint:disable:next function_parameter_count
                static func event(startTime: Self.TriggerEventPayload._EventBusPayloadInitMetadata_startTime.`startTime`) -> TriggerEvent.Event {
                    Self.TriggerEvent.event(payload: Self.triggerPayload(startTime: startTime))
                }

                // swiftlint:disable:next function_parameter_count
                static func sendAndWaitForResponse(
                    inputEvent: AnyTrackedBusEventType,
                    startTime: Self.TriggerEventPayload._EventBusPayloadInitMetadata_startTime.`startTime`,
                    timeout: Duration? = nil
                ) async throws -> TrackedResponse? {
                    try await Self.sendAndWaitForResponse(
                        inputEvent: inputEvent,
                        payload: Self.triggerPayload(startTime: startTime),
                        timeout: timeout
                    )
                }

                // swiftlint:disable:next function_parameter_count
                static func sendAndWaitForResponse(
                    eventBus: EventBus,
                    startTime: Self.TriggerEventPayload._EventBusPayloadInitMetadata_startTime.`startTime`,
                    timeout: Duration? = nil
                ) async throws -> TrackedResponse {
                    try await Self.sendAndWaitForResponse(
                        eventBus: eventBus,
                        payload: Self.triggerPayload(startTime: startTime),
                        timeout: timeout
                    )
                }

                // swiftlint:disable:next function_parameter_count
                static func payload(summary: Self.ResponseEvent.Payload._EventBusPayloadInitMetadata_summary.`summary`) -> Self.ResponseEvent.Payload {
                    Self.ResponseEvent.Payload._eventBusPayloadInit(summary: summary)
                }

                // swiftlint:disable:next function_parameter_count
                static func response(summary: Self.ResponseEvent.Payload._EventBusPayloadInitMetadata_summary.`summary`) -> ResponseEvent.Event {
                    Self.ResponseEvent.event(payload: Self.payload(summary: summary))
                }
            }
            """,
            macros: [
                "LinkedEventHandlerPayloadAndTypes": LinkedEventHandlerPayloadAndTypesMacro.self,
            ]
        )
    }

    func testDerivedResponseFieldsAreOnlyPassedToThePayloadInitializer() {
        let handler = "(Self.self as any RequestResponseEventHandler.Type)"
        assertMacroExpansion(
            """
            @RequestResponseHandlerPayloadAndTypes(response: [
                BusEventPayloadArgument.derived("input", from: BusEventPayloadArgument.DerivedSource.handlerRequestID),
                "result",
                .derived("output", from: .handlerResponseID),
            ])
            enum Job: RequestResponsePayloadHandler {
                typealias ResponsePayload = JobResult
            }
            """,
            expandedSource: """
            enum Job: RequestResponsePayloadHandler {
                typealias ResponsePayload = JobResult

                typealias TrackedRequest = TrackedBusEvent<ObjectIdentifier, Self.RequestPayload>

                typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, Self.ResponsePayload>

                // swiftlint:disable:next function_parameter_count
                static func payload(result: Self.ResponsePayload._EventBusPayloadInitMetadata_input_result_output.`result`) -> Self.ResponsePayload {
                    Self.ResponsePayload._eventBusPayloadInit(input: \(handler).requestID, result: result, output: \(handler).responseID)
                }

                // swiftlint:disable:next function_parameter_count
                static func response(result: Self.ResponsePayload._EventBusPayloadInitMetadata_input_result_output.`result`) -> Response {
                    Self.response(payload: Self.payload(result: result))
                }
            }
            """,
            macros: ["RequestResponseHandlerPayloadAndTypes": RequestResponseHandlerPayloadAndTypesMacro.self]
        )
    }

    func testExplicitSinglePayloadFieldEmitsOnlyTheFactory() {
        assertMacroExpansion(
            """
            @LinkedEventHandlerPayloadAndTypes(response: [.parameter("payload")])
            enum Job: LinkedEventPayloadHandler {}
            """,
            expandedSource: """
            enum Job: LinkedEventPayloadHandler {

                typealias TrackedTriggerEvent = TrackedBusEvent<ObjectIdentifier, Self.TriggerEventPayload>

                typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, Self.ResponseEvent.Payload>

                // swiftlint:disable:next function_parameter_count
                static func payload(payload: Self.ResponseEvent.Payload._EventBusPayloadInitMetadata_payload.`payload`) -> Self.ResponseEvent.Payload {
                    Self.ResponseEvent.Payload._eventBusPayloadInit(payload: payload)
                }
            }
            """,
            macros: ["LinkedEventHandlerPayloadAndTypes": LinkedEventHandlerPayloadAndTypesMacro.self]
        )
    }

    func testDerivedLinkedResponseBuildsZeroArgumentHelpers() {
        let responseEventType = "(Self.ResponseEvent.self as any SimpleBusEventType.Type).eventType"
        assertMacroExpansion(
            """
            @LinkedEventHandlerPayloadAndTypes(response: [.derived("payload", from: .responseEventType)])
            enum Job: LinkedEventPayloadHandler {}
            """,
            expandedSource: """
            enum Job: LinkedEventPayloadHandler {

                typealias TrackedTriggerEvent = TrackedBusEvent<ObjectIdentifier, Self.TriggerEventPayload>

                typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, Self.ResponseEvent.Payload>

                // swiftlint:disable:next function_parameter_count
                static func payload() -> Self.ResponseEvent.Payload {
                    Self.ResponseEvent.Payload._eventBusPayloadInit(payload: \(responseEventType))
                }

                // swiftlint:disable:next function_parameter_count
                static func response() -> ResponseEvent.Event {
                    Self.ResponseEvent.event(payload: Self.payload())
                }
            }
            """,
            macros: ["LinkedEventHandlerPayloadAndTypes": LinkedEventHandlerPayloadAndTypesMacro.self]
        )
    }

    func testDerivedResponseRejectsSourcesUnavailableOnTheHandler() {
        struct Rejection {
            let macro: String
            let implementation: Macro.Type
            let source: String
            let supportedSources: String
        }

        let cases = [
            Rejection(
                macro: "ResponseHandlerPayloadAndTypes",
                implementation: ResponseHandlerPayloadAndTypesMacro.self,
                source: "handlerRequestID",
                supportedSources: "`.handlerResponseID` or `.triggerEventType`"
            ),
            Rejection(
                macro: "RequestResponseHandlerPayloadAndTypes",
                implementation: RequestResponseHandlerPayloadAndTypesMacro.self,
                source: "triggerEventType",
                supportedSources: "`.handlerRequestID` or `.handlerResponseID`"
            ),
            Rejection(
                macro: "LinkedEventHandlerPayloadAndTypes",
                implementation: LinkedEventHandlerPayloadAndTypesMacro.self,
                source: "handlerResponseID",
                supportedSources: "`.triggerEventType` or `.responseEventType`"
            ),
        ]

        for rejection in cases {
            let macro = rejection.macro
            let source = rejection.source
            assertMacroExpansion(
                """
                @\(macro)(response: [.derived("ownerID", from: .\(source))])
                enum Job {}
                """,
                expandedSource: "enum Job {}",
                diagnostics: [
                    DiagnosticSpec(
                        message: "@\(macro) does not support `.\(source)` in `response:`. Use \(rejection.supportedSources).",
                        line: 1,
                        column: 1
                    ),
                ],
                macros: [macro: rejection.implementation]
            )
        }
    }

    func testResponsePayloadBindingsRequireInlineEnumCases() {
        let macro = "RequestResponseHandlerPayloadAndTypes"
        let message = "@\(macro) `response:` entries must be written inline as string literals, "
            + "`.parameter(...)`, or `.derived(\"field\", from: ...)`."

        for binding in ["makeBinding()", ".derived(\"id\", from: source)", ".parameter(\"id\", \"extra\")"] {
            assertMacroExpansion(
                """
                @\(macro)(response: [\(binding)])
                enum Job {}
                """,
                expandedSource: "enum Job {}",
                diagnostics: [DiagnosticSpec(message: message, line: 1, column: 1)],
                macros: [macro: RequestResponseHandlerPayloadAndTypesMacro.self]
            )
        }
    }

    func testResponsePayloadBindingRejectsAConstantWithTheInlineDiagnostic() {
        assertMacroExpansion(
            """
            let binding = BusEventPayloadArgument.derived("id", from: .handlerResponseID)

            @RequestResponseHandlerPayloadAndTypes(response: [binding])
            enum Job {}
            """,
            expandedSource: """
            let binding = BusEventPayloadArgument.derived("id", from: .handlerResponseID)
            enum Job {}
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@RequestResponseHandlerPayloadAndTypes `response:` entries must be written inline as string literals, "
                        + "`.parameter(...)`, or `.derived(\"field\", from: ...)`.",
                    line: 3,
                    column: 1
                ),
            ],
            macros: ["RequestResponseHandlerPayloadAndTypes": RequestResponseHandlerPayloadAndTypesMacro.self]
        )
    }

    func testBusEventPayloadInitSupportsInitializerLabelsAndKeywords() {
        assertMacroExpansion(
            """
            struct ExamplePayload {
                @BusEventPayloadInit
                init(_ value: String, apiValue localValue: Int, `repeat`: Bool = false) {}
            }
            """,
            expandedSource: """
            struct ExamplePayload {
                init(_ value: String, apiValue localValue: Int, `repeat`: Bool = false) {}

                enum _EventBusPayloadInitMetadata_value_apiValue_repeat {
                    typealias `value` = String

                    typealias `apiValue` = Int

                    typealias `repeat` = Bool

                    static var `default_repeat`: `repeat` {
                        false
                    }
                }

                // swiftlint:disable:next function_parameter_count
                static func _eventBusPayloadInit(value: String, apiValue: Int, `repeat`: Bool = false) -> Self {
                    Self(value, apiValue: apiValue, repeat: `repeat`)
                }
            }
            """,
            macros: [
                "BusEventPayloadInit": BusEventPayloadInitMacro.self,
            ]
        )
    }

    // Diagnostic snapshot preserves the complete user-facing message.
    // swiftlint:disable line_length
    func testSimpleBusEventPayloadAndTypesRejectsLabeledAndNonStringArguments() {
        assertMacroExpansion(
            """
            @SimpleBusEventPayloadAndTypes(field: "message")
            enum MyEvent: SimpleBusEventType {
                typealias Payload = String
            }
            """,
            expandedSource: """
            enum MyEvent: SimpleBusEventType {
                typealias Payload = String
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@SimpleBusEventPayloadAndTypes accepts only unlabeled string parameter names, like `@SimpleBusEventPayloadAndTypes(\"query\", \"limit\")`.",
                    line: 1,
                    column: 1
                ),
            ],
            macros: [
                "SimpleBusEventPayloadAndTypes": SimpleBusEventPayloadAndTypesMacro.self,
            ]
        )

        assertMacroExpansion(
            """
            @SimpleBusEventPayloadAndTypes(42)
            enum MyEvent: SimpleBusEventType {
                typealias Payload = String
            }
            """,
            expandedSource: """
            enum MyEvent: SimpleBusEventType {
                typealias Payload = String
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@SimpleBusEventPayloadAndTypes parameters must be simple string literals.",
                    line: 1,
                    column: 1
                ),
            ],
            macros: [
                "SimpleBusEventPayloadAndTypes": SimpleBusEventPayloadAndTypesMacro.self,
            ]
        )
    }
    // swiftlint:enable line_length

    func testHandlerPayloadAndTypesRejectsNonArrayAndNonStringArguments() {
        assertMacroExpansion(
            """
            @ResponseHandlerPayloadAndTypes(triggerEvent: "message")
            enum MyHandler: ResponsePayloadHandler {}
            """,
            expandedSource: """
            enum MyHandler: ResponsePayloadHandler {}
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@ResponseHandlerPayloadAndTypes `triggerEvent:` must be an array literal of string names, like `triggerEvent: [\"x\", \"y\"]`.",
                    line: 1,
                    column: 1
                ),
            ],
            macros: [
                "ResponseHandlerPayloadAndTypes": ResponseHandlerPayloadAndTypesMacro.self,
            ]
        )

        assertMacroExpansion(
            """
            @LinkedEventHandlerPayloadAndTypes(response: [42])
            enum MyHandler: LinkedEventPayloadHandler {}
            """,
            expandedSource: """
            enum MyHandler: LinkedEventPayloadHandler {}
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@LinkedEventHandlerPayloadAndTypes `response:` entries must be written inline as string literals, "
                        + "`.parameter(...)`, or `.derived(\"field\", from: ...)`.",
                    line: 1,
                    column: 1
                ),
            ],
            macros: [
                "LinkedEventHandlerPayloadAndTypes": LinkedEventHandlerPayloadAndTypesMacro.self,
            ]
        )
    }

    func testPayloadMacrosRejectRepeatedNamesInTheSameList() {
        assertMacroExpansion(
            """
            @SimpleBusEventPayloadAndTypes("value", "value")
            enum MyEvent: SimpleBusEventType {}

            @ResponseHandlerPayloadAndTypes(triggerEvent: ["message", "message"])
            enum ResponseHandler: ResponsePayloadHandler {}

            @RequestResponseHandlerPayloadAndTypes(request: ["amount", "amount"])
            enum RequestHandler: RequestResponsePayloadHandler {}

            @LinkedEventHandlerPayloadAndTypes(response: ["result", .derived("result", from: .responseEventType)])
            enum LinkedHandler: LinkedEventPayloadHandler {}
            """,
            expandedSource: """
            enum MyEvent: SimpleBusEventType {}
            enum ResponseHandler: ResponsePayloadHandler {}
            enum RequestHandler: RequestResponsePayloadHandler {}
            enum LinkedHandler: LinkedEventPayloadHandler {}
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "@SimpleBusEventPayloadAndTypes lists payload parameter `value` more than once.",
                    line: 1,
                    column: 1
                ),
                DiagnosticSpec(
                    message: "@ResponseHandlerPayloadAndTypes lists payload parameter `message` more than once in `triggerEvent:`.",
                    line: 4,
                    column: 1
                ),
                DiagnosticSpec(
                    message: "@RequestResponseHandlerPayloadAndTypes lists payload parameter `amount` more than once in `request:`.",
                    line: 7,
                    column: 1
                ),
                DiagnosticSpec(
                    message: "@LinkedEventHandlerPayloadAndTypes lists payload parameter `result` more than once in `response:`.",
                    line: 10,
                    column: 1
                ),
            ],
            macros: [
                "SimpleBusEventPayloadAndTypes": SimpleBusEventPayloadAndTypesMacro.self,
                "ResponseHandlerPayloadAndTypes": ResponseHandlerPayloadAndTypesMacro.self,
                "RequestResponseHandlerPayloadAndTypes": RequestResponseHandlerPayloadAndTypesMacro.self,
                "LinkedEventHandlerPayloadAndTypes": LinkedEventHandlerPayloadAndTypesMacro.self,
            ]
        )
    }

    func testBusEventPayloadInitRejectsUnsupportedInitializers() {
        let message = "@BusEventPayloadInit requires a non-async, non-throwing, non-failable initializer with no variadic parameters."
        let macros = ["BusEventPayloadInit": BusEventPayloadInitMacro.self]

        for initializer in [
            "init(value: String) throws {}",
            "init(value: String) async {}",
            "init?(value: String) {}",
            "init(values: String...) {}",
        ] {
            assertMacroExpansion(
                """
                struct ExamplePayload {
                    @BusEventPayloadInit
                    \(initializer)
                }
                """,
                expandedSource: """
                struct ExamplePayload {
                    \(initializer)
                }
                """,
                diagnostics: [DiagnosticSpec(message: message, line: 2, column: 5)],
                macros: macros
            )
        }
    }

    func testPayloadHandlerMacrosSkipHelpersForEmptyAndPayloadNames() {
        assertMacroExpansion(
            """
            @ResponseHandlerPayloadAndTypes(triggerEvent: [], response: ["payload"])
            enum ResponseHandler: ResponsePayloadHandler {}

            @RequestResponseHandlerPayloadAndTypes(request: ["payload"], response: [])
            enum RequestHandler: RequestResponsePayloadHandler {}

            @LinkedEventHandlerPayloadAndTypes(triggerEvent: ["payload"], response: ["payload"])
            enum LinkedHandler: LinkedEventPayloadHandler {}
            """,
            expandedSource: """
            enum ResponseHandler: ResponsePayloadHandler {

                typealias TrackedTriggerEvent = TrackedBusEvent<ObjectIdentifier, Self.TriggerEventPayload>

                typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, Self.ResponsePayload>
            }
            enum RequestHandler: RequestResponsePayloadHandler {

                typealias TrackedRequest = TrackedBusEvent<ObjectIdentifier, Self.RequestPayload>

                typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, Self.ResponsePayload>
            }
            enum LinkedHandler: LinkedEventPayloadHandler {

                typealias TrackedTriggerEvent = TrackedBusEvent<ObjectIdentifier, Self.TriggerEventPayload>

                typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, Self.ResponseEvent.Payload>
            }
            """,
            macros: [
                "ResponseHandlerPayloadAndTypes": ResponseHandlerPayloadAndTypesMacro.self,
                "RequestResponseHandlerPayloadAndTypes": RequestResponseHandlerPayloadAndTypesMacro.self,
                "LinkedEventHandlerPayloadAndTypes": LinkedEventHandlerPayloadAndTypesMacro.self,
            ]
        )
    }
}
#endif
// swiftlint:enable file_length
