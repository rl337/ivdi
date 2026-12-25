# swift

Swift implementation of ivdi (concepts and names follow [pyiv](https://github.com/rl337/pyiv)).

Status: core in place (Config, Injector, scopes, tagged keys, modules, errors, production stage). See `docs/FEATURE_MATRIX.md`.

The package manifest is `Package.swift` at the **repository root**, so SwiftPM can depend on it by URL. The sources are here:

- `Sources/IVDI` the injector
- `Sources/IVDIStdlib` injectable doubles: `TimeSource` (`SystemTime`, `ManualTime`), `RandomSource` (`SystemRandom`, `SeededRandom`, `SharedRandom`), `FileStore` (`MemoryFileStore`, `DirectoryFileStore`), `KeyValueStore` (`MemoryKeyValueStore`, `UserDefaults`), `Console` (`StandardConsole`, `MemoryConsole`), and the wiring modules `MemoryStdlib` and `SystemStdlib`
- `Tests/` XCTest; the examples in the doc comments are mirrored there

## Use it

```swift
.package(url: "https://github.com/rl337/ivdi.git", from: "0.1.0")   // products: IVDI, IVDIStdlib
// during development, a sibling checkout:
.package(path: "../ivdi")
```

```swift
import IVDI

let config = Config()
config.register((any Store).self, scope: .singleton) { _ in DiskStore() }
config.register(Model.self) { inj in Model(store: try inj.inject((any Store).self)) }
let injector = try getInjector(config, stage: .production)   // production builds singletons now, so a broken graph fails at launch
let model = try injector.inject(Model.self)
```

## How it differs from pyiv

Swift has no runtime reflection, so the injector cannot read an initializer's parameters and fill them in. Each binding is a factory closure that asks the injector for what it needs. That is also why there is no just-in-time construction of unregistered types and no reflection-based discovery; every dependency is spelled out in the composition root, and the compiler checks it.

Use protocols as keys with `(any Store).self`. Tags qualify a key (`tags: ["fast"]`); a request with several tags gets the binding whose tags are the largest subset, and a tie throws `InjectorError.ambiguous`.

Keep the injector at the edge of the program (the composition root). Library code takes its dependencies through ordinary initializers, so it does not need to import IVDI.

## Develop

```bash
swift test        # from the repository root
```
