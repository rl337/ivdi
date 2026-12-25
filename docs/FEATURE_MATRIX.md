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
| Tagged keys, nearest-match inject | yes | done | - | - |
| Annotated constructor parameters | yes | no Swift equivalent | - | - |
| Modules (`install`) | yes | done | - | - |
| Override / test overlay | yes | done (`Config.copy()`, last registration wins) | - | - |
| Missing binding, cycle, ambiguity errors | yes | done | - | - |
| Production stage (eager singletons) | yes | done | - | - |
| Reflection discovery (`register_module`) | yes | not possible | - | - |
| Multibinders (collections) | partial | not yet | - | - |
| Child injectors / private modules | partial | not yet | - | - |
| Doubles: time | yes | done (`TimeSource`) | - | - |
| Doubles: randomness | n/a | done (`RandomSource`) | - | - |
| Doubles: files | yes | done (`FileStore`, simple blobs) | - | - |
| Doubles: console, log, process | yes | not yet | - | - |
