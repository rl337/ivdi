/// Guice-style dependency injection for Swift.
///
/// ## What Problem Does This Solve?
///
/// Applications that construct their own object graphs become hard to test
/// and hard to reconfigure. IVDI lets you register abstractions to
/// implementations once and resolve them by type.
///
/// ## Real-World Use Cases
///
/// - Swap a real database client for an in-memory double in tests.
/// - Share a single logger across an injector.
/// - Build different object graphs for different environments.
///
/// ## Examples
///
/// ```swift
/// let inj = Injector(bindings: ["Database": "postgres"])
/// print(try inj.inject("Database"))
/// // Prints: postgres
/// ```
public struct Injector {
    private let bindings: [String: String]

    /// Creates an injector with the given bindings.
    ///
    /// ## Why this exists
    ///
    /// Provides a simple construction path for tests and small applications
    /// before a full Config/Binder surface is added.
    ///
    /// - Parameter bindings: Map of type name to concrete value.
    public init(bindings: [String: String]) {
        self.bindings = bindings
    }

    /// Returns the value registered for the given type name.
    ///
    /// ## Why this exists
    ///
    /// The primary resolution API. Call sites depend on abstractions; the
    /// injector supplies the concrete value.
    ///
    /// - Parameter typeName: The abstraction to resolve.
    /// - Returns: The registered concrete value.
    /// - Throws: If no binding exists for the requested type.
    ///
    /// ## Examples
    ///
    /// ```swift
    /// let inj = Injector(bindings: ["Logger": "file"])
    /// print(try inj.inject("Logger"))
    /// // Prints: file
    /// ```
    public func inject(_ typeName: String) throws -> String {
        guard let value = bindings[typeName] else {
            throw InjectorError.noBinding(typeName)
        }
        return value
    }
}

/// Errors produced by an ``Injector``.
public enum InjectorError: Error, Equatable {
    /// No binding was registered for the requested type.
    case noBinding(String)
}
