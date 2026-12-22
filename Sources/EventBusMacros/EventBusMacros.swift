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

import Foundation
import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxMacros

// Macro implementations intentionally live together so shared generation helpers stay private.
// swiftlint:disable file_length

private struct EventBusMacroError: Error, CustomStringConvertible {
    let description: String
}

private struct PayloadParameterSpec {
    let externalName: String
    let localName: String
    let typeDescription: String
    let defaultValue: String?

    var metadataName: String { externalName == "_" ? localName : externalName }

    var helperParameterDeclaration: String {
        let base = "\(metadataName.sourceIdentifier): \(typeDescription)"
        return defaultValue.map { "\(base) = \($0)" } ?? base
    }

    var initializerCallArgument: String {
        externalName == "_"
            ? metadataName.sourceIdentifier
            : "\(externalName): \(metadataName.sourceIdentifier)"
    }
}

private extension FunctionParameterSyntax {
    var payloadParameterSpec: PayloadParameterSpec {
        let externalName = firstName.text.trimmingCharacters(in: CharacterSet(charactersIn: "`"))
        let localName = (secondName?.text ?? firstName.text).trimmingCharacters(in: CharacterSet(charactersIn: "`"))

        return PayloadParameterSpec(
            externalName: externalName,
            localName: localName,
            typeDescription: type.trimmedDescription,
            defaultValue: defaultValue?.value.trimmedDescription
        )
    }
}

private extension String {
    var backtickedIfNeeded: String {
        "`\(self)`"
    }

    var sourceIdentifier: String {
        let keywords: Set<String> = [
            "as", "associatedtype", "break", "case", "catch", "class", "continue", "default", "defer",
            "deinit", "do", "else", "enum", "extension", "fallthrough", "false", "fileprivate", "for",
            "func", "guard", "if", "import", "in", "init", "inout", "internal", "is", "let", "nil",
            "open", "operator", "private", "protocol", "public", "repeat", "rethrows", "return", "self",
            "Self", "static", "struct", "subscript", "super", "switch", "throw", "throws", "true", "try",
            "typealias", "var", "where", "while",
        ]
        return keywords.contains(self) ? backtickedIfNeeded : self
    }
}

private extension InitializerDeclSyntax {
    var isSupportedEventBusPayloadInitializer: Bool {
        optionalMark == nil
            && signature.effectSpecifiers == nil
            && !signature.parameterClause.parameters.contains { parameter in
                parameter.ellipsis != nil
            }
    }

    var payloadParameterSpecs: [PayloadParameterSpec] {
        signature.parameterClause.parameters.map(\.payloadParameterSpec)
    }
}

private func metadataName(for parameterNames: [String]) -> String {
    "_EventBusPayloadInitMetadata_\(parameterNames.joined(separator: "_"))"
}

private func payloadMetadataDeclaration(for initializer: InitializerDeclSyntax) -> String {
    let parameterSpecs = initializer.payloadParameterSpecs
    let metadataTypeName = metadataName(for: parameterSpecs.map(\.metadataName))

    let typeAliases = parameterSpecs.map { parameter in
        "typealias \(parameter.metadataName.backtickedIfNeeded) = \(parameter.typeDescription)"
    }

    let defaultValues = parameterSpecs.compactMap { parameter -> String? in
        guard let defaultValue = parameter.defaultValue else {
            return nil
        }

        return "static var \("default_\(parameter.metadataName)".backtickedIfNeeded): \(parameter.metadataName.backtickedIfNeeded) { \(defaultValue) }"
    }

    let members = (typeAliases + defaultValues)
        .joined(separator: "\n\n")
        .split(separator: "\n", omittingEmptySubsequences: false)
        .map { "    \($0)" }
        .joined(separator: "\n")

    return
        """
        enum \(metadataTypeName) {
        \(members)
        }
        """
}

private func payloadInitializerHelperDeclaration(for initializer: InitializerDeclSyntax) -> String {
    let parameterSpecs = initializer.payloadParameterSpecs
    let parameterList = parameterSpecs
        .map(\.helperParameterDeclaration)
        .joined(separator: ", ")
    let payloadArguments = parameterSpecs
        .map(\.initializerCallArgument)
        .joined(separator: ", ")

    return
        """
        // swiftlint:disable:next function_parameter_count
        static func _eventBusPayloadInit(\(parameterList)) -> Self {
            Self(\(payloadArguments))
        }
        """
}

private func validateDistinctParameterNames(
    _ names: [String],
    macroName: String,
    label: String? = nil
) throws {
    var seen = Set<String>()
    for name in names {
        guard seen.insert(name).inserted else {
            let list = label.map { " in `\($0):`" } ?? ""
            throw EventBusMacroError(description: "@\(macroName) lists payload parameter `\(name)` more than once\(list).")
        }
    }
}

private func parameterNames(from attribute: AttributeSyntax, macroName: String) throws -> [String] {
    guard let arguments = attribute.arguments?.as(LabeledExprListSyntax.self) else {
        return []
    }

    let names = try arguments.map { argument in
        guard argument.label == nil else {
            throw EventBusMacroError(description: "@\(macroName) accepts only unlabeled string parameter names, like `@\(macroName)(\"query\", \"limit\")`.")
        }
        return try stringLiteralValue(argument.expression, macroName: macroName)
    }
    try validateDistinctParameterNames(names, macroName: macroName)
    return names
}

private func stringLiteralValue(_ expression: ExprSyntax, macroName: String) throws -> String {
    guard let stringLiteral = expression.as(StringLiteralExprSyntax.self),
          stringLiteral.segments.count == 1,
          case let .stringSegment(segment)? = stringLiteral.segments.first
    else {
        throw EventBusMacroError(description: "@\(macroName) parameters must be simple string literals.")
    }

    return segment.content.text
}

private func arrayArgumentExpressions(from attribute: AttributeSyntax, label: String, macroName: String) throws -> [ExprSyntax] {
    guard let arguments = attribute.arguments?.as(LabeledExprListSyntax.self),
          let argument = arguments.first(where: { $0.label?.text == label })
    else {
        return []
    }

    guard let array = argument.expression.as(ArrayExprSyntax.self) else {
        let entries = label == "response" ? "payload bindings" : "string names"
        throw EventBusMacroError(
            description: "@\(macroName) `\(label):` must be an array literal of \(entries), like `\(label): [\"x\", \"y\"]`."
        )
    }

    return array.elements.map(\.expression)
}

private func arrayParameterNames(from attribute: AttributeSyntax, label: String, macroName: String) throws -> [String] {
    let names = try arrayArgumentExpressions(from: attribute, label: label, macroName: macroName)
        .map { try stringLiteralValue($0, macroName: macroName) }
    try validateDistinctParameterNames(names, macroName: macroName, label: label)
    return names
}

// Matches the cases of EventBus.BusEventPayloadArgument.DerivedSource without a dependency on EventBus.
private enum DerivedPayloadSource: String {
    case handlerRequestID
    case handlerResponseID
    case triggerEventType
    case responseEventType

    func expression(handlerProtocol: String) -> String {
        switch self {
        case .handlerRequestID: "(Self.self as any \(handlerProtocol).Type).requestID"
        case .handlerResponseID: "(Self.self as any \(handlerProtocol).Type).responseID"
        case .triggerEventType: "(Self.TriggerEvent.self as any SimpleBusEventType.Type).eventType"
        case .responseEventType: "(Self.ResponseEvent.self as any SimpleBusEventType.Type).eventType"
        }
    }
}

private struct PayloadBinding {
    let name: String
    let derivedExpression: String?
    let isExplicitParameter: Bool

    init(_ name: String, derivedExpression: String? = nil, isExplicitParameter: Bool = false) {
        self.name = name
        self.derivedExpression = derivedExpression
        self.isExplicitParameter = isExplicitParameter
    }
}

private func literalMemberName(_ expression: ExprSyntax, of type: String) -> String? {
    guard let member = expression.as(MemberAccessExprSyntax.self) else { return nil }
    if let base = member.base?.trimmedDescription, base != type, base != "EventBus.\(type)" {
        return nil
    }
    return member.declName.baseName.text
}

private func responsePayloadBindings(
    from attribute: AttributeSyntax,
    macroName: String,
    handlerProtocol: String,
    sources: [DerivedPayloadSource]
) throws -> [PayloadBinding] {
    let syntaxError = EventBusMacroError(
        description: "@\(macroName) `response:` entries must be written inline as string literals, "
            + "`.parameter(...)`, or `.derived(\"field\", from: ...)`."
    )
    let bindings = try arrayArgumentExpressions(from: attribute, label: "response", macroName: macroName).map { expression in
        guard let call = expression.as(FunctionCallExprSyntax.self) else {
            guard let name = try? stringLiteralValue(expression, macroName: macroName) else {
                throw syntaxError
            }
            return PayloadBinding(name)
        }

        guard let kind = literalMemberName(call.calledExpression, of: "BusEventPayloadArgument"),
              let parameter = call.arguments.first, parameter.label == nil,
              call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty
        else {
            throw syntaxError
        }

        let name = try stringLiteralValue(parameter.expression, macroName: macroName)
        if kind == "parameter", call.arguments.count == 1 {
            return PayloadBinding(name, isExplicitParameter: true)
        }

        let derivedArgumentCount = 2
        guard kind == "derived", call.arguments.count == derivedArgumentCount,
              let sourceArgument = call.arguments.last, sourceArgument.label?.text == "from",
              let sourceName = literalMemberName(sourceArgument.expression, of: "BusEventPayloadArgument.DerivedSource"),
              let source = DerivedPayloadSource(rawValue: sourceName)
        else {
            throw syntaxError
        }

        guard sources.contains(source) else {
            let supported = sources.map { "`.\($0.rawValue)`" }.joined(separator: " or ")
            throw EventBusMacroError(description: "@\(macroName) does not support `.\(sourceName)` in `response:`. Use \(supported).")
        }
        return PayloadBinding(name, derivedExpression: source.expression(handlerProtocol: handlerProtocol))
    }
    try validateDistinctParameterNames(bindings.map(\.name), macroName: macroName, label: "response")
    return bindings
}

private struct PayloadTypeReference {
    let enclosingType: String
    let member: String

    var type: String { "\(enclosingType).\(member)" }
    var expression: String { "Self.\(member)" }
}

private struct PayloadFactory {
    let name: String
    let payloadType: PayloadTypeReference
    let bindings: [PayloadBinding]
    let isFactoryOnly: Bool
    private let callerParameters: [String]

    init?(name: String, payloadType: PayloadTypeReference, parameterNames: [String]) {
        self.init(name: name, payloadType: payloadType, bindings: parameterNames.map { PayloadBinding($0) })
    }

    init?(name: String, payloadType: PayloadTypeReference, bindings: [PayloadBinding]) {
        guard let first = bindings.first else {
            return nil
        }
        let isSinglePayloadField = bindings.count == 1 && first.name == "payload" && first.derivedExpression == nil
        guard !isSinglePayloadField || first.isExplicitParameter else {
            return nil
        }
        self.name = name
        self.payloadType = payloadType
        self.bindings = bindings
        isFactoryOnly = isSinglePayloadField
        callerParameters = bindings.filter { $0.derivedExpression == nil }.map(\.name)
    }

    private var omitsArgumentLabel: Bool { callerParameters.count == 1 }

    var signature: String {
        let metadataType = "\(payloadType.type).\(metadataName(for: bindings.map(\.name)))"
        let labelPrefix = omitsArgumentLabel ? "_ " : ""
        return callerParameters
            .map { "\(labelPrefix)\($0.sourceIdentifier): \(metadataType).\($0.backtickedIfNeeded)" }
            .joined(separator: ", ")
    }

    func forwardingParameter(
        _ label: String,
        in context: some MacroExpansionContext
    ) -> (declaration: String, localName: String) {
        guard callerParameters.contains(label) else { return (label, label) }

        let localName = context.makeUniqueName(label).trimmedDescription
        return ("\(label) \(localName)", localName)
    }

    var call: String {
        let arguments = callerParameters.map { parameter in
            let identifier = parameter.sourceIdentifier
            return omitsArgumentLabel ? identifier : "\(parameter): \(identifier)"
        }.joined(separator: ", ")
        return "Self.\(name)(\(arguments))"
    }

    var declaration: DeclSyntax {
        let arguments = bindings
            .map { "\($0.name): \($0.derivedExpression ?? $0.name.sourceIdentifier)" }
            .joined(separator: ", ")
        return """
        // swiftlint:disable:next function_parameter_count
        static func \(raw: name)(\(raw: signature)) -> \(raw: payloadType.type) {
            \(raw: payloadType.expression)._eventBusPayloadInit(\(raw: arguments))
        }
        """
    }
}

private func responsePayloadMembers(
    for factory: PayloadFactory?,
    responseType: String = "Response",
    wrapWith builder: String = "Self.response"
) -> [DeclSyntax] {
    guard let factory else { return [] }
    if factory.isFactoryOnly { return [factory.declaration] }
    return [
        factory.declaration,
        """
        // swiftlint:disable:next function_parameter_count
        static func response(\(raw: factory.signature)) -> \(raw: responseType) {
            \(raw: builder)(payload: \(raw: factory.call))
        }
        """,
    ]
}

private func enclosingTypeReference(for declaration: some DeclGroupSyntax) -> String {
    // Class type aliases cannot use covariant Self. Value types can use Self even when
    // their declared name is also used by one of the generated aliases.
    if declaration.is(ProtocolDeclSyntax.self) || declaration.is(EnumDeclSyntax.self) || declaration.is(StructDeclSyntax.self) {
        return "Self"
    }
    return declaration.asProtocol(NamedDeclSyntax.self)?.name.trimmedDescription
        ?? declaration.as(ExtensionDeclSyntax.self)?.extendedType.trimmedDescription
        ?? "Self"
}

public struct SimpleBusEventTypesMacro: MemberMacro {
    public static func expansion(
        of _: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo _: [TypeSyntax],
        in _: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        let eventType = enclosingTypeReference(for: declaration)
        return [
            "typealias TrackedEvent = TrackedBusEvent<ObjectIdentifier, \(raw: eventType).Payload>",
        ]
    }
}

public struct SimpleBusEventPayloadAndTypesMacro: MemberMacro {
    public static func expansion(
        of attribute: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo _: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        let parameterNames = try parameterNames(from: attribute, macroName: "SimpleBusEventPayloadAndTypes")
        let payloadType = PayloadTypeReference(enclosingType: enclosingTypeReference(for: declaration), member: "Payload")
        let trackedEventAlias: DeclSyntax = "typealias TrackedEvent = TrackedBusEvent<ObjectIdentifier, \(raw: payloadType.type)>"
        guard let factory = PayloadFactory(name: "payload", payloadType: payloadType, parameterNames: parameterNames) else {
            return [trackedEventAlias]
        }

        let inputEvent = factory.forwardingParameter("inputEvent", in: context)
        let eventBus = factory.forwardingParameter("eventBus", in: context)

        return [
            trackedEventAlias,
            factory.declaration,
            """
            // swiftlint:disable:next function_parameter_count
            static func event(\(raw: factory.signature)) -> Event {
                Self.event(payload: \(raw: factory.call))
            }
            """,
            """
            // swiftlint:disable:next function_parameter_count
            static func send(\(raw: inputEvent.declaration): AnyTrackedBusEventType, \(raw: factory.signature)) async {
                await Self.send(inputEvent: \(raw: inputEvent.localName), payload: \(raw: factory.call))
            }
            """,
            """
            // swiftlint:disable:next function_parameter_count
            static func send(\(raw: eventBus.declaration): EventBus, \(raw: factory.signature)) async {
                await Self.send(eventBus: \(raw: eventBus.localName), payload: \(raw: factory.call))
            }
            """,
        ]
    }
}

public struct BusEventPayloadInitMacro: PeerMacro {
    public static func expansion(
        of _: AttributeSyntax,
        providingPeersOf declaration: some DeclSyntaxProtocol,
        in _: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        guard let initializer = declaration.as(InitializerDeclSyntax.self),
              initializer.isSupportedEventBusPayloadInitializer
        else {
            throw EventBusMacroError(
                description: "@BusEventPayloadInit requires a non-async, non-throwing, non-failable initializer with no variadic parameters."
            )
        }

        return [
            DeclSyntax(stringLiteral: payloadMetadataDeclaration(for: initializer)),
            DeclSyntax(stringLiteral: payloadInitializerHelperDeclaration(for: initializer)),
        ]
    }
}

public struct ResponseHandlerPayloadAndTypesMacro: MemberMacro {
    public static func expansion(
        of attribute: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo _: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        let triggerParameterNames = try arrayParameterNames(from: attribute, label: "triggerEvent", macroName: "ResponseHandlerPayloadAndTypes")
        let responseBindings = try responsePayloadBindings(
            from: attribute,
            macroName: "ResponseHandlerPayloadAndTypes",
            handlerProtocol: "ResponseEventHandler",
            sources: [.handlerResponseID, .triggerEventType]
        )
        let handlerType = enclosingTypeReference(for: declaration)
        let triggerPayloadType = PayloadTypeReference(enclosingType: handlerType, member: "TriggerEventPayload")
        let responsePayloadType = PayloadTypeReference(enclosingType: handlerType, member: "ResponsePayload")
        let trackedTriggerAlias: DeclSyntax = "typealias TrackedTriggerEvent = TrackedBusEvent<ObjectIdentifier, \(raw: triggerPayloadType.type)>"
        let trackedResponseAlias: DeclSyntax = "typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, \(raw: responsePayloadType.type)>"

        var members: [DeclSyntax] = [trackedTriggerAlias, trackedResponseAlias]

        if let factory = PayloadFactory(name: "triggerPayload", payloadType: triggerPayloadType, parameterNames: triggerParameterNames) {
            let inputEvent = factory.forwardingParameter("inputEvent", in: context)
            let eventBus = factory.forwardingParameter("eventBus", in: context)
            let timeout = factory.forwardingParameter("timeout", in: context)

            members.append(factory.declaration)
            members.append("""
            // swiftlint:disable:next function_parameter_count
            static func event(\(raw: factory.signature)) -> TriggerEvent.Event {
                Self.event(payload: \(raw: factory.call))
            }
            """)
            members.append("""
            // swiftlint:disable:next function_parameter_count
            static func sendAndWaitForResponse(
                \(raw: inputEvent.declaration): AnyTrackedBusEventType,
                \(raw: factory.signature),
                \(raw: timeout.declaration): Duration? = nil
            ) async throws -> TrackedResponse? {
                try await Self.sendAndWaitForResponse(
                    inputEvent: \(raw: inputEvent.localName),
                    payload: \(raw: factory.call),
                    timeout: \(raw: timeout.localName)
                )
            }
            """)
            members.append("""
            // swiftlint:disable:next function_parameter_count
            static func sendAndWaitForResponse(
                \(raw: eventBus.declaration): EventBus,
                \(raw: factory.signature),
                \(raw: timeout.declaration): Duration? = nil
            ) async throws -> TrackedResponse {
                try await Self.sendAndWaitForResponse(
                    eventBus: \(raw: eventBus.localName),
                    payload: \(raw: factory.call),
                    timeout: \(raw: timeout.localName)
                )
            }
            """)
        }

        let responseFactory = PayloadFactory(name: "payload", payloadType: responsePayloadType, bindings: responseBindings)
        members.append(contentsOf: responsePayloadMembers(for: responseFactory))

        return members
    }
}

// Name mirrors the public macro declaration.
// swiftlint:disable:next type_name
public struct RequestResponseHandlerPayloadAndTypesMacro: MemberMacro {
    public static func expansion(
        of attribute: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo _: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        let requestParameterNames = try arrayParameterNames(from: attribute, label: "request", macroName: "RequestResponseHandlerPayloadAndTypes")
        let responseBindings = try responsePayloadBindings(
            from: attribute,
            macroName: "RequestResponseHandlerPayloadAndTypes",
            handlerProtocol: "RequestResponseEventHandler",
            sources: [.handlerRequestID, .handlerResponseID]
        )
        let handlerType = enclosingTypeReference(for: declaration)
        let requestPayloadType = PayloadTypeReference(enclosingType: handlerType, member: "RequestPayload")
        let responsePayloadType = PayloadTypeReference(enclosingType: handlerType, member: "ResponsePayload")
        let trackedRequestAlias: DeclSyntax = "typealias TrackedRequest = TrackedBusEvent<ObjectIdentifier, \(raw: requestPayloadType.type)>"
        let trackedResponseAlias: DeclSyntax = "typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, \(raw: responsePayloadType.type)>"

        var members: [DeclSyntax] = [trackedRequestAlias, trackedResponseAlias]

        if let factory = PayloadFactory(name: "requestPayload", payloadType: requestPayloadType, parameterNames: requestParameterNames) {
            let inputEvent = factory.forwardingParameter("inputEvent", in: context)
            let eventBus = factory.forwardingParameter("eventBus", in: context)
            let timeout = factory.forwardingParameter("timeout", in: context)

            members.append(factory.declaration)
            members.append("""
            // swiftlint:disable:next function_parameter_count
            static func request(\(raw: factory.signature)) -> Request {
                Self.request(payload: \(raw: factory.call))
            }
            """)
            members.append("""
            // swiftlint:disable:next function_parameter_count
            static func send(\(raw: inputEvent.declaration): AnyTrackedBusEventType, \(raw: factory.signature)) async {
                await Self.send(inputEvent: \(raw: inputEvent.localName), payload: \(raw: factory.call))
            }
            """)
            members.append("""
            // swiftlint:disable:next function_parameter_count
            static func send(\(raw: eventBus.declaration): EventBus, \(raw: factory.signature)) async {
                await Self.send(eventBus: \(raw: eventBus.localName), payload: \(raw: factory.call))
            }
            """)
            members.append("""
            // swiftlint:disable:next function_parameter_count
            static func sendAndWaitForResponse(
                \(raw: inputEvent.declaration): AnyTrackedBusEventType,
                \(raw: factory.signature),
                \(raw: timeout.declaration): Duration? = nil
            ) async throws -> TrackedResponse? {
                try await Self.sendAndWaitForResponse(
                    inputEvent: \(raw: inputEvent.localName),
                    payload: \(raw: factory.call),
                    timeout: \(raw: timeout.localName)
                )
            }
            """)
            members.append("""
            // swiftlint:disable:next function_parameter_count
            static func sendAndWaitForResponse(
                \(raw: eventBus.declaration): EventBus,
                \(raw: factory.signature),
                \(raw: timeout.declaration): Duration? = nil
            ) async throws -> TrackedResponse {
                try await Self.sendAndWaitForResponse(
                    eventBus: \(raw: eventBus.localName),
                    payload: \(raw: factory.call),
                    timeout: \(raw: timeout.localName)
                )
            }
            """)
        }

        let responseFactory = PayloadFactory(name: "payload", payloadType: responsePayloadType, bindings: responseBindings)
        members.append(contentsOf: responsePayloadMembers(for: responseFactory))

        return members
    }
}

public struct ResponseHandlerTypesMacro: MemberMacro {
    public static func expansion(
        of _: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo _: [TypeSyntax],
        in _: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        let handlerType = enclosingTypeReference(for: declaration)
        return [
            "typealias TrackedTriggerEvent = TrackedBusEvent<ObjectIdentifier, \(raw: handlerType).TriggerEventPayload>",
            "typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, \(raw: handlerType).ResponsePayload>",
        ]
    }
}

public struct RequestResponseHandlerTypesMacro: MemberMacro {
    public static func expansion(
        of _: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo _: [TypeSyntax],
        in _: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        let handlerType = enclosingTypeReference(for: declaration)
        return [
            "typealias TrackedRequest = TrackedBusEvent<ObjectIdentifier, \(raw: handlerType).RequestPayload>",
            "typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, \(raw: handlerType).ResponsePayload>",
        ]
    }
}

public struct LinkedEventHandlerTypesMacro: MemberMacro {
    public static func expansion(
        of _: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo _: [TypeSyntax],
        in _: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        let handlerType = enclosingTypeReference(for: declaration)
        return [
            "typealias TrackedTriggerEvent = TrackedBusEvent<ObjectIdentifier, \(raw: handlerType).TriggerEventPayload>",
            "typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, \(raw: handlerType).ResponseEvent.Payload>",
        ]
    }
}

public struct LinkedEventHandlerPayloadAndTypesMacro: MemberMacro {
    public static func expansion(
        of attribute: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo _: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        let triggerParameterNames = try arrayParameterNames(from: attribute, label: "triggerEvent", macroName: "LinkedEventHandlerPayloadAndTypes")
        let responseBindings = try responsePayloadBindings(
            from: attribute,
            macroName: "LinkedEventHandlerPayloadAndTypes",
            handlerProtocol: "SimpleBusEventLink",
            sources: [.triggerEventType, .responseEventType]
        )
        let handlerType = enclosingTypeReference(for: declaration)
        let triggerPayloadType = PayloadTypeReference(enclosingType: handlerType, member: "TriggerEventPayload")
        let responsePayloadType = PayloadTypeReference(enclosingType: handlerType, member: "ResponseEvent.Payload")

        var members: [DeclSyntax] = [
            "typealias TrackedTriggerEvent = TrackedBusEvent<ObjectIdentifier, \(raw: triggerPayloadType.type)>",
            "typealias TrackedResponse = TrackedBusEvent<ObjectIdentifier, \(raw: responsePayloadType.type)>",
        ]

        if let factory = PayloadFactory(name: "triggerPayload", payloadType: triggerPayloadType, parameterNames: triggerParameterNames) {
            let inputEvent = factory.forwardingParameter("inputEvent", in: context)
            let eventBus = factory.forwardingParameter("eventBus", in: context)
            let timeout = factory.forwardingParameter("timeout", in: context)

            members.append(factory.declaration)
            members.append("""
            // swiftlint:disable:next function_parameter_count
            static func event(\(raw: factory.signature)) -> TriggerEvent.Event {
                Self.TriggerEvent.event(payload: \(raw: factory.call))
            }
            """)
            members.append("""
            // swiftlint:disable:next function_parameter_count
            static func sendAndWaitForResponse(
                \(raw: inputEvent.declaration): AnyTrackedBusEventType,
                \(raw: factory.signature),
                \(raw: timeout.declaration): Duration? = nil
            ) async throws -> TrackedResponse? {
                try await Self.sendAndWaitForResponse(
                    inputEvent: \(raw: inputEvent.localName),
                    payload: \(raw: factory.call),
                    timeout: \(raw: timeout.localName)
                )
            }
            """)
            members.append("""
            // swiftlint:disable:next function_parameter_count
            static func sendAndWaitForResponse(
                \(raw: eventBus.declaration): EventBus,
                \(raw: factory.signature),
                \(raw: timeout.declaration): Duration? = nil
            ) async throws -> TrackedResponse {
                try await Self.sendAndWaitForResponse(
                    eventBus: \(raw: eventBus.localName),
                    payload: \(raw: factory.call),
                    timeout: \(raw: timeout.localName)
                )
            }
            """)
        }

        let responseFactory = PayloadFactory(name: "payload", payloadType: responsePayloadType, bindings: responseBindings)
        members.append(contentsOf: responsePayloadMembers(for: responseFactory, responseType: "ResponseEvent.Event", wrapWith: "Self.ResponseEvent.event"))

        return members
    }
}

@main
struct EventBusMacrosPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [
        SimpleBusEventTypesMacro.self,
        SimpleBusEventPayloadAndTypesMacro.self,
        BusEventPayloadInitMacro.self,
        ResponseHandlerPayloadAndTypesMacro.self,
        ResponseHandlerTypesMacro.self,
        RequestResponseHandlerPayloadAndTypesMacro.self,
        RequestResponseHandlerTypesMacro.self,
        LinkedEventHandlerTypesMacro.self,
        LinkedEventHandlerPayloadAndTypesMacro.self,
    ]
}
