import Foundation

/// Reads and writes named blobs of data (a save file, a cache).
///
/// ## What
///
/// The smallest useful file abstraction: write, read, remove, check for, and list named blobs.
///
/// ## Why this exists
///
/// Saving and loading touch the disk, which makes them awkward to test and easy to break
/// silently. Code that takes a ``FileStore`` can be tested with ``MemoryFileStore`` and can
/// report errors instead of swallowing them.
///
/// ## Example
///
/// ```swift
/// let store: FileStore = MemoryFileStore()
/// try store.write(Data("hi".utf8), to: "save.json")
/// assert(try store.read("save.json") == Data("hi".utf8))
/// assert(store.exists("save.json"))
/// assert(store.list(prefix: "save") == ["save.json"])
/// ```
public protocol FileStore {
    /// Stores `data` under `name`, replacing anything there.
    func write(_ data: Data, to name: String) throws
    /// The data stored under `name`, or nil if there is none.
    func read(_ name: String) throws -> Data?
    /// Removes `name`; not an error if it is absent.
    func remove(_ name: String) throws
    /// Whether anything is stored under `name`.
    func exists(_ name: String) -> Bool
    /// Every stored name that starts with `prefix`, sorted. An empty prefix lists everything.
    func list(prefix: String) -> [String]
}

/// Keeps everything in memory. For tests.
///
/// ## What
///
/// A ``FileStore`` backed by a dictionary. A class, so everything holding it sees the same files.
///
/// ## Why this exists
///
/// Tests of saving and loading should not touch the disk, leave files behind, or depend on what an
/// earlier run left there. Seed it with files to test loading, or read it back to test saving.
///
/// ## Example
///
/// ```swift
/// let store = MemoryFileStore(["levels/1.json": Data("{}".utf8)])
/// assert(store.list(prefix: "levels/") == ["levels/1.json"])
/// ```
public final class MemoryFileStore: FileStore, @unchecked Sendable {
    private let lock = NSLock()
    private var files: [String: Data]

    /// Creates a store holding `initial`.
    public init(_ initial: [String: Data] = [:]) { files = initial }

    public func write(_ data: Data, to name: String) throws { lock.lock(); files[name] = data; lock.unlock() }
    public func read(_ name: String) throws -> Data? { lock.lock(); defer { lock.unlock() }; return files[name] }
    public func remove(_ name: String) throws { lock.lock(); files[name] = nil; lock.unlock() }
    public func exists(_ name: String) -> Bool { lock.lock(); defer { lock.unlock() }; return files[name] != nil }
    public func list(prefix: String) -> [String] { lock.lock(); defer { lock.unlock() }; return files.keys.filter { $0.hasPrefix(prefix) }.sorted() }
}

/// Stores each name as a file under one directory, written atomically.
///
/// ## What
///
/// The real ``FileStore``: names are paths relative to `directory`, and a name with slashes
/// (`"levels/1.json"`) makes its subdirectories on write.
///
/// ## Why this exists
///
/// It is what the app injects in production, so code that took a ``MemoryFileStore`` in tests
/// runs unchanged against the disk.
///
/// ## Example
///
/// ```swift
/// let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ivdi-\(UUID().uuidString)")
/// defer { try? FileManager.default.removeItem(at: dir) }
/// let store = try DirectoryFileStore(directory: dir)
/// try store.write(Data("x".utf8), to: "a/b.txt")
/// assert(store.list(prefix: "a/") == ["a/b.txt"])
/// ```
public struct DirectoryFileStore: FileStore {
    /// The directory holding the files.
    public let directory: URL

    /// Creates a store in `directory`, making it if needed.
    public init(directory: URL) throws {
        self.directory = directory
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    public func write(_ data: Data, to name: String) throws {
        let url = directory.appendingPathComponent(name)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }

    public func read(_ name: String) throws -> Data? {
        let url = directory.appendingPathComponent(name)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try Data(contentsOf: url)
    }

    public func remove(_ name: String) throws {
        let url = directory.appendingPathComponent(name)
        if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
    }

    public func exists(_ name: String) -> Bool {
        FileManager.default.fileExists(atPath: directory.appendingPathComponent(name).path) && !isDirectory(name)
    }

    public func list(prefix: String) -> [String] {
        guard let walk = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil) else { return [] }
        let base = directory.standardizedFileURL.path + "/"
        return walk.compactMap { ($0 as? URL)?.standardizedFileURL.path }
            .filter { $0.hasPrefix(base) }
            .map { String($0.dropFirst(base.count)) }
            .filter { $0.hasPrefix(prefix) && !isDirectory($0) }
            .sorted()
    }

    private func isDirectory(_ name: String) -> Bool {
        var isDir: ObjCBool = false
        return FileManager.default.fileExists(atPath: directory.appendingPathComponent(name).path, isDirectory: &isDir) && isDir.boolValue
    }
}
