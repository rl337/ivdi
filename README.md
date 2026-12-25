# ivdi

Central location for dependency injection libraries across languages, aiming for **feature parity** with [pyiv](https://github.com/rl337/pyiv) (Guice-style dependency injection for Python).

**pyiv** is the reference implementation: type-based constructor injection, scopes, qualified keys (tag sets, matched inject, Annotated constructors), reflection-based discovery, and use-case stdlib doubles (files, time, console, log, process, etc.). Zero runtime dependencies.

- **pyiv docs**: https://rl337.org/pyiv/
- **pyiv on PyPI**: https://pypi.org/project/pyiv/
- **pyiv GitHub**: https://github.com/rl337/pyiv
- **ivdi docs**: https://rl337.github.io/ivdi/
- **Backlog**: [BACKLOG.md](BACKLOG.md)

## Goal

Provide consistent, high-quality dependency injection libraries in multiple languages that match pyiv's feature set and design philosophy:

- Type-based / constructor injection driven by types/annotations
- Scopes (per-injector, process-wide, custom)
- Qualified keys and advanced binding (Named, Matched, Annotated, version/package-conditioned)
- Fluent Binder / Config-style registration
- Automatic discovery of implementations where practical
- Strong support for test doubles and swapping implementations without global mocking
- Minimal runtime dependencies
- Excellent testability and documentation

## Initial Languages

Starting with **Go**, **Rust**, and **Swift**. Java already has mature DI packages (Guice, Dagger, Spring, etc.), so it is lower priority.

| Language | Status    | Path / Notes                  |
|----------|-----------|-------------------------------|
| Python   | Reference | [pyiv](https://github.com/rl337/pyiv) — canonical implementation |
| Go       | In progress | `go/` — module `github.com/rl337/ivdi/go` |
| Rust     | In progress | `rust/` — crate `ivdi` |
| Swift    | In progress | `swift/` — package `IVDI` |
| Others   | Future    | TypeScript, etc. as needed    |

This is a **monorepo**. Each language subdirectory is structured so other projects can depend on it the same way they depend on ordinary published packages (Go modules, Cargo crates, Swift packages).

## Documentation

All languages follow the same documentation bar as pyiv:

- Doc comments are the source of truth.
- Every public type has **What**, **Why this exists**, and a **runnable example**.
- Examples are executed as tests in CI (Go `Example` functions, Rust doctests, Swift DocC + tests).
- Generated sites are published to GitHub Pages.

See [docs/DOCUMENTATION.md](docs/DOCUMENTATION.md) for the full standards.

## Consuming the libraries

### Go

```bash
go get github.com/rl337/ivdi/go@latest
```

Tags for releases should be prefixed with the directory (e.g. `go/v0.1.0`).

### Rust

```toml
ivdi = { git = "https://github.com/rl337/ivdi", subdirectory = "rust" }
```

(Or `ivdi = "0.1"` once published to crates.io.)

### Swift

Use a local path for development, or depend on the repository once a root-level or registry-friendly layout is finalized. See `swift/README.md` for details.

## Structure

```
ivdi/
├── README.md
├── LICENSE
├── BACKLOG.md         # Prioritized work for agents
├── docs/              # Shared design docs + documentation standards
├── go/                # Go module (go.mod)
├── rust/              # Rust crate (Cargo.toml)
└── swift/             # Swift package (Package.swift)
```

## Contributing

1. Align with pyiv's design decisions (see the user guide and source).
2. Prefer zero or minimal external runtime dependencies where possible.
3. Include comprehensive tests and documentation that meet the bar in `docs/DOCUMENTATION.md`.
4. Aim for API familiarity across languages while respecting language idioms.
5. Keep each language directory independently consumable as a package.
6. Work items live in [BACKLOG.md](BACKLOG.md).

## License

MIT — same as pyiv.
