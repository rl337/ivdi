# ivdi Backlog

Prioritized work to bring Go, Rust, and Swift to feature parity with [pyiv](https://github.com/rl337/pyiv) while meeting the documentation standards in `docs/DOCUMENTATION.md`.

A build agent should work top-to-bottom. Each item should leave the tree in a state where documentation tests pass.

## P0 — Foundation (do first)

- [ ] **Make CI documentation tests strict**  
  Currently the docs workflow uses `|| true`. Change `.github/workflows/docs.yml` so Go `Example` tests, Rust doctests, and Swift tests fail the build on error.

- [ ] **Shared feature-parity checklist**  
  Add `docs/FEATURE_MATRIX.md` listing every pyiv capability (type injection, scopes, keys, binder, discovery, doubles, version-conditioned bindings, etc.) with columns for Go / Rust / Swift status.

- [ ] **Enable GitHub Pages**  
  Confirm the Pages source is set to GitHub Actions so the docs site publishes.

## Swift status

Swift core is done (Config, Injector, Scope incl. custom, tagged keys with nearest match, Module, copy overlay, errors, production stage, IVDIStdlib doubles for time, scheduler, randomness, files, key-value settings and console, a `Services` bundle, and a portable `ObservableObject`). Not done for Swift: fluent binder syntax, multibinders (collections), private modules and child injectors, Annotated parameters (no Swift equivalent without macros), stdlib doubles for log and process, DocC archive in the Pages site.

## P1 — Core DI surface (per language)

Repeat for **Go**, **Rust**, and **Swift**. Each public type must have What / Why / runnable example that is executed as a test.

### 1. Config / registration
- [ ] Config type (or equivalent) that owns bindings
- [ ] `register(abstract, concrete)` (and instance / factory variants)
- [ ] Fluent Binder API (`bind(T).to(Impl).in_scope(...)`)
- [ ] `install` / module composition

### 2. Injector
- [ ] Construct injector from Config
- [ ] Resolve by type (constructor injection driven by language type system / annotations)
- [ ] Just-in-time construction of unregistered concrete types (with explicit-binding mode to disable)

### 3. Scopes
- [ ] No-scope / transient
- [ ] Per-injector singleton
- [ ] Process-wide / global singleton
- [ ] Extensible Scope API

### 4. Keys and qualification
- [ ] Named / tag-set keys
- [ ] Matched / nearest-match inject
- [ ] Annotated constructor parameters (language-appropriate equivalent)
- [ ] Collections (List / Set / Map multibinders)

### 5. Errors and stages
- [ ] Clear error types for missing bindings, cycles, etc.
- [ ] Production stage that eagerly creates singletons

## P2 — Advanced pyiv features

- [ ] Version-conditioned / environment-conditioned bindings (language-appropriate: build tags, cfg, feature flags, package presence)
- [ ] Reflection / automatic discovery of implementations in a package/module where practical
- [ ] Private modules / hierarchy (child injectors, exposed bindings)
- [ ] Override / test overlay helpers

## P3 — Use-case doubles (stdlib-style surfaces)

For each language, injectable abstractions + Real / Memory implementations (zero or minimal deps):

- [ ] Files / filesystem
- [ ] Time / clock
- [ ] Console / stdout
- [ ] Logging
- [ ] Process / environment
- [ ] Entropy / random
- [ ] HTTP client (optional, may live in a companion package)

## P4 — Packaging and publishing

- [ ] Go: document and test the `go/vX.Y.Z` tag convention; ensure `go get` works from a clean module
- [ ] Rust: prepare for crates.io (metadata, `cargo publish --dry-run`)
- [ ] Swift: make remote consumption reliable (root Package.swift or documented path / registry approach)
- [ ] First tagged release of each language once core injection + scopes + keys exist

## P5 — Documentation and agent experience

- [ ] Expand generated docs beyond the current stub landing pages (full godoc-style / rustdoc / DocC)
- [ ] User guide pages (binding, scopes, keys, testing) parallel to pyiv’s `docs/guide/`
- [ ] Customer-facing agent skills / rules for each language (analogous to pyiv’s `agent-skills/`)
- [ ] Changelog and release notes process

## Notes for agents

- Prefer zero runtime dependencies in the core package of each language.
- Keep each language directory independently consumable.
- Every public API change must update its doc comment and keep the runnable example green.
- Reference pyiv source and https://rl337.org/pyiv/ for design intent.
