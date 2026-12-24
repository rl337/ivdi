# ivdi

Central location for dependency injection libraries across languages, aiming for **feature parity** with [pyiv](https://github.com/rl337/pyiv) (Guice-style dependency injection for Python).

**pyiv** is the reference implementation: type-based constructor injection, scopes, qualified keys (tag sets, matched inject, Annotated constructors), reflection-based discovery, and use-case stdlib doubles (files, time, console, log, process, etc.). Zero runtime dependencies.

- **pyiv docs**: https://rl337.org/pyiv/
- **pyiv on PyPI**: https://pypi.org/project/pyiv/
- **pyiv GitHub**: https://github.com/rl337/pyiv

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

## Languages

| Language   | Status       | Repository / Path      | Notes |
|------------|--------------|------------------------|-------|
| Python     | Reference    | [pyiv](https://github.com/rl337/pyiv) | Canonical implementation |
| TypeScript | Planned      | `typescript/` or separate repo | |
| Go         | Planned      | `go/` or separate repo | |
| Java       | Planned      | `java/` or separate repo | Closest to Guice inspiration |
| Rust       | Planned      | `rust/` or separate repo | |
| ...        |              |                        | |

This repository can serve as either:

1. A **monorepo** containing implementations under language-specific directories, or
2. An **umbrella / documentation hub** that links to separate per-language repositories.

## Structure (proposed)

```
ivdi/
├── README.md
├── docs/              # Shared design docs, feature matrix, comparison with Guice/etc.
├── typescript/        # TypeScript / JS implementation
├── go/                # Go implementation
├── java/              # Java implementation
└── ...
```

## Contributing

1. Align with pyiv's design decisions (see the user guide and source).
2. Prefer zero or minimal external runtime dependencies where possible.
3. Include comprehensive tests and documentation.
4. Aim for API familiarity across languages while respecting language idioms.

## License

MIT — same as pyiv.
