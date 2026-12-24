# swift

Swift implementation of ivdi (feature parity with [pyiv](https://github.com/rl337/pyiv)).

Status: Planned

## Goals

- Type-based constructor injection
- Scopes
- Qualified keys
- Minimal dependencies
- Strong test doubles support

## Usage as a dependency

The package is defined in this directory (`Package.swift`).

### Local / development

```swift
.package(path: "../ivdi/swift")
```

### Remote (from the monorepo)

Swift Package Manager looks for `Package.swift` at the repository root by default. For monorepo use you can:

- Depend on the whole repo and use a local path override during development, or
- Use a package registry / separate tags later, or
- Reference via git and document the subdirectory for tools that support it.

Once the package is mature we can also publish it independently or adjust the layout so the root `Package.swift` points at the Swift sources if preferred.

```swift
.package(url: "https://github.com/rl337/ivdi.git", from: "0.1.0")
```

Then depend on the `IVDI` product.
