public enum TypingMethod: String, CaseIterable, Codable, Sendable {
    case telex, simpleTelex, vni, viqr
}

public struct TypingOptions: Equatable, Sendable {
    public var method: TypingMethod
    public var modernTone: Bool
    public var freeMarking: Bool

    public init(method: TypingMethod = .telex, modernTone: Bool = false, freeMarking: Bool = true) {
        self.method = method
        self.modernTone = modernTone
        self.freeMarking = freeMarking
    }
}
