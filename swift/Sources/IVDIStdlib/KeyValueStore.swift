import Foundation

/// A small persistent dictionary of settings and flags.
///
/// ## What
///
/// The slice of `UserDefaults` that code actually uses: typed reads, `set`, and `removeObject`.
///
/// ## Why this exists
///
/// Settings, unlock flags and "seen the tutorial" markers are read all over an app. Reaching for
/// `UserDefaults.standard` directly makes them leak between tests and between runs. Take a
/// ``KeyValueStore`` instead: inject ``MemoryKeyValueStore`` in tests and `UserDefaults` in the app
/// (it already conforms, so no adapter is needed).
///
/// ## Example
///
/// ```swift
/// let defaults: KeyValueStore = MemoryKeyValueStore()
/// defaults.set(3, forKey: "level")
/// defaults.set(true, forKey: "muted")
/// assert(defaults.integer(forKey: "level") == 3)
/// assert(defaults.bool(forKey: "muted"))
/// assert(defaults.string(forKey: "name") == nil)
/// ```
public protocol KeyValueStore: AnyObject {
    /// The stored value, or nil.
    func object(forKey key: String) -> Any?
    /// The stored string, or nil if absent or not a string.
    func string(forKey key: String) -> String?
    /// The stored array of strings, or nil if absent or not one.
    func stringArray(forKey key: String) -> [String]?
    /// The stored data, or nil if absent or not data.
    func data(forKey key: String) -> Data?
    /// The stored boolean; `false` when absent.
    func bool(forKey key: String) -> Bool
    /// The stored integer; `0` when absent.
    func integer(forKey key: String) -> Int
    /// Stores `value`; a nil removes the key.
    func set(_ value: Any?, forKey key: String)
    /// Removes `key`; not an error if absent.
    func removeObject(forKey key: String)
}

/// `UserDefaults` is a ``KeyValueStore`` as it is: the real store for an app.
extension UserDefaults: KeyValueStore {}

/// A ``KeyValueStore`` in memory.
///
/// ## What
///
/// A dictionary behind the ``KeyValueStore`` protocol. A class, so everything holding it shares the values.
///
/// ## Why this exists
///
/// Tests start from a known state and leave nothing behind. Seed it to test "returning player",
/// leave it empty to test "first launch", and read ``keys`` back to see what was saved.
///
/// ## Example
///
/// ```swift
/// let store = MemoryKeyValueStore(["stars": 12])
/// store.set("hello", forKey: "greeting")
/// assert(store.keys == ["greeting", "stars"])
/// store.removeObject(forKey: "stars")
/// assert(store.integer(forKey: "stars") == 0)
/// ```
public final class MemoryKeyValueStore: KeyValueStore, @unchecked Sendable {
    private let lock = NSLock()
    private var values: [String: Any]

    /// Creates a store holding `initial`.
    public init(_ initial: [String: Any] = [:]) { values = initial }

    /// Every stored key, sorted.
    public var keys: [String] { lock.lock(); defer { lock.unlock() }; return values.keys.sorted() }

    public func object(forKey key: String) -> Any? { lock.lock(); defer { lock.unlock() }; return values[key] }
    public func string(forKey key: String) -> String? { object(forKey: key) as? String }
    public func stringArray(forKey key: String) -> [String]? { object(forKey: key) as? [String] }
    public func data(forKey key: String) -> Data? { object(forKey: key) as? Data }
    public func bool(forKey key: String) -> Bool { (object(forKey: key) as? Bool) ?? false }
    public func integer(forKey key: String) -> Int {
        let v = object(forKey: key)
        if let i = v as? Int { return i }
        if let d = v as? Double { return Int(d) }
        return 0
    }
    public func set(_ value: Any?, forKey key: String) {
        lock.lock(); defer { lock.unlock() }
        if let value { values[key] = value } else { values.removeValue(forKey: key) }
    }
    public func removeObject(forKey key: String) { set(nil, forKey: key) }
}
