# rust

Rust implementation of ivdi (feature parity with [pyiv](https://github.com/rl337/pyiv)).

Status: Planned

## Goals

- Type-based constructor injection
- Scopes
- Qualified keys
- Minimal dependencies
- Strong test doubles support

## Usage as a dependency

### From git (monorepo)

```toml
[dependencies]
ivdi = { git = "https://github.com/rl337/ivdi", subdirectory = "rust" }
```

### From crates.io (once published)

```toml
[dependencies]
ivdi = "0.1"
```

The crate name is `ivdi`.
