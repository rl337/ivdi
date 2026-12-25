/// What a binding is registered under: a type, plus an optional set of tags.
///
/// ## What
///
/// A ``Key`` pairs a Swift type with a set of string tags. Two keys are equal when both match.
///
/// ## Why this exists
///
/// Real programs need two of the same thing: a `"primary"` and a `"replica"` database, or a
/// `"fast"` and a `"safe"` serializer. Tags let one type have several bindings without wrapper
/// types, and let a request ask for the closest match (see ``Injector/inject(_:tags:)``).
///
/// ## Example
///
/// ```swift
/// protocol Greeter { func greet() -> String }
/// struct English: Greeter { func greet() -> String { "hello" } }
/// let plain = Key((any Greeter).self)
/// let tagged = Key((any Greeter).self, tags: ["formal"])
/// assert(plain != tagged)
/// ```
public struct Key: Hashable, CustomStringConvertible, @unchecked Sendable {
    let identifier: ObjectIdentifier
    /// The type's name, for error messages.
    public let typeName: String
    /// The tags this key carries (empty for an untagged key).
    public let tags: Set<String>

    /// Creates a key for `type` with optional `tags`.
    public init<T>(_ type: T.Type, tags: Set<String> = []) {
        self.identifier = ObjectIdentifier(type)
        self.typeName = String(describing: type)
        self.tags = tags
    }

    public var description: String {
        tags.isEmpty ? typeName : "\(typeName)[\(tags.sorted().joined(separator: ","))]"
    }
}
