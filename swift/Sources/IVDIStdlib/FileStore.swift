import Foundation

/// Reads and writes named blobs of data (a save file, a cache).
///
/// ## What
///
/// The smallest useful file abstraction: write, read, remove, and check for a named blob.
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
/// ```
public protocol FileStore {
    /// Stores `data` under `name`, replacing anything there.
    func write(_ data: Data, to name: String) throws
    /// The data stored under `name`, or nil if there is none.
    func read(_ name: String) throws -> Data?
    /// Removes `name`; not an error if it is absent.
    func remove(_ name: String) throws
}

/// Keeps everything in memory. For tests.
public final class MemoryFileStore: FileStore, @unchecked Sendable {
    private let lock = NSLock()
    private var files: [String: Data] = [:]

    public init() {}

    public func write(_ data: Data, to name: String) throws { lock.lock(); files[name] = data; lock.unlock() }
    public func read(_ name: String) throws -> Data? { lock.lock(); defer { lock.unlock() }; return files[name] }
    public func remove(_ name: String) throws { lock.lock(); files[name] = nil; lock.unlock() }
}

/// Stores each name as a file in one directory, written atomically.
public struct DirectoryFileStore: FileStore {
    /// The directory holding the files.
    public let directory: URL

    /// Creates a store in `directory`, making it if needed.
    public init(directory: URL) throws {
        self.directory = directory
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    public func write(_ data: Data, to name: String) throws {
        try data.write(to: directory.appendingPathComponent(name), options: .atomic)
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
}
