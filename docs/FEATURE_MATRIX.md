# Feature matrix (pyiv parity)

pyiv is the reference. Status for Swift is checked against the tests in `swift/Tests`; Go and Rust are `not started` or `stub` until their owners update this file.

| Capability | pyiv | Swift | Go | Rust |
|---|---|---|---|---|
| Config that owns bindings, `register` | yes | done | stub | stub |
| Injector from a config (`get_injector`) | yes | done (`getInjector`) | stub | stub |
| Resolve by type | yes | done (factory closures, no reflection) | stub | stub |
| Just-in-time construction of unregistered types | yes | not possible without reflection | - | - |
| Transient scope | yes | done | - | - |
| Singleton per injector | yes | done | - | - |
| Process-wide singleton | yes | not yet | - | - |
| Custom scope | yes | done (`ScopeProvider`) | - | - |
| Lazy singleton (built on first request even in production) | n/a | done (`Scope.lazySingleton`) | - | - |
| Tagged keys, nearest-match inject | yes | done | - | - |
| Annotated constructor parameters | yes | no Swift equivalent | - | - |
| Modules (`install`) | yes | done | - | - |
| Override / test overlay | yes | done (`Config.copy()`, last registration wins) | - | - |
| Missing binding, cycle, ambiguity errors | yes | done | - | - |
| Production stage (eager singletons) | yes | done | - | - |
| Reflection discovery (`register_module`) | yes | not possible | - | - |
| Multibinders (collections) | partial | not yet | - | - |
| Child injectors / private modules | partial | not yet | - | - |
| Doubles: time | yes | done (`TimeSource`: `now` and `monotonic`; `SystemTime`, `ManualTime` with `set`) | - | - |
| Doubles: randomness | n/a | done (`RandomSource`, `SeededRandom`, `nextUnit`/`next(in:)`, `SharedRandom` for one shared stream) | - | - |
| Doubles: files | yes | done (`FileStore` with `exists`/`list(prefix:)`; `MemoryFileStore`, `DirectoryFileStore`) | - | - |
| Doubles: console | yes | done (`Console`, `StandardConsole`, `MemoryConsole`) | - | - |
| Doubles: key-value settings | n/a | done (`KeyValueStore`, `MemoryKeyValueStore`, `UserDefaults` conforms) | - | - |
| Stdlib wiring modules | n/a | done (`MemoryStdlib(seed:start:time:generator:)`, `SystemStdlib(directory:defaults:)`) | - | - |
| Doubles: delayed work | n/a | done (`Scheduler`: `schedule(after:repeating:)`, `sleep(for:)`; `SystemScheduler`, `ManualScheduler` on a `ManualTime`) | - | - |
| Service bundle | n/a | done (`Services`: `init(injector:)`, `.memory(...)`, `.system(...)`) | - | - |
| Portable `ObservableObject` / `@Published` | n/a | done (Combine re-exported where it exists, stand-ins elsewhere) | - | - |
| Doubles: log, process | yes | not yet | - | - |
