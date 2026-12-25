import Foundation

// On Apple platforms this file re-exports Combine, so `ObservableObject`, `@Published` and
// `objectWillChange` are Combine's own and SwiftUI binds to model objects unchanged.
// Everywhere else (Linux, headless runs) it declares stand-ins with the same names.
#if canImport(Combine)
@_exported import Combine
#else
/// The change notifier of an ``ObservableObject``.
/// ## What
/// A stand-in for Combine's `ObservableObjectPublisher` on platforms that have no Combine. It has
/// no subscribers, so ``send()`` does nothing.
/// ## Why this exists
/// A model class that is an `ObservableObject` on iOS should compile unchanged on Linux, where the
/// logic can be tested without a window. Nothing renders there, so nothing needs to listen.
/// ## Example
/// ```swift
/// final class Model: ObservableObject {
///     @Published var score = 0
/// }
/// let model = Model()
/// model.score += 1
/// model.objectWillChange.send()   // a no-op without Combine, Combine's publisher with it
/// assert(model.score == 1)
/// ```
public struct ObservableObjectPublisher {
    public init() {}
    /// Does nothing: there are no subscribers.
    public func send() {}
}

/// A class whose changes a view could observe.
/// ## What
/// A stand-in for Combine's `ObservableObject`: a class-only protocol with an ``objectWillChange`` property.
/// ## Why this exists
/// See ``ObservableObjectPublisher``.
public protocol ObservableObject: AnyObject {}

public extension ObservableObject {
    /// A publisher with no subscribers.
    var objectWillChange: ObservableObjectPublisher { ObservableObjectPublisher() }
}

/// A property that would publish its changes.
/// ## What
/// A stand-in for Combine's `@Published`: plain stored storage, with no publisher.
/// ## Why this exists
/// See ``ObservableObjectPublisher``.
@propertyWrapper
public struct Published<Value> {
    public var wrappedValue: Value
    public init(wrappedValue: Value) { self.wrappedValue = wrappedValue }
}
#endif
