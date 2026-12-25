# Documentation Standards

All language implementations in ivdi follow the same documentation bar as [pyiv](https://github.com/rl337/pyiv).

**Doc comments are the source of truth.** They are compiled into the published site and the examples inside them are executed as tests in CI.

## Content bar (every public type / function)

1. **What** — one short description line.
2. **Why this exists** — the problem it solves and when to reach for it (not a restatement of the name).
3. **How** — a runnable example that is executed as a test.

Module / package-level docs should also include:
- What problem the module solves
- Real-world use cases
- Architecture overview
- Usage examples

## Language-specific mechanics

### Go
- Doc comments (`//`) on exported symbols.
- Examples live in `_test.go` files as `func ExampleFoo()` / `func ExampleType_Method()`.
- They are run by `go test` and rendered by godoc / pkg.go.dev / our static site.
- Expected output is declared with `// Output:`.

### Rust
- Doc comments (`///` / `//!`).
- Examples are code blocks inside the doc comments.
- They are run by `cargo test --doc` (and `cargo test`).
- Use `# Examples`, `# Panics`, etc. headings.

### Swift
- DocC comments (`///`).
- Examples and discussion sections follow DocC markup.
- Generated with the Swift-DocC plugin and published as static HTML.

## Publishing

Documentation is built and published to GitHub Pages on every push to `main`:

- Go: static godoc-style site
- Rust: `cargo doc`
- Swift: DocC static archive

The site lives at https://rl337.github.io/ivdi/ (or a custom domain if configured).

## Verification

CI must run the documentation tests for every language before merging:

```bash
# Go
cd go && go test -run Example

# Rust
cd rust && cargo test --doc

# Swift
cd swift && swift test
```

Examples must be self-contained, must not hit the network, sleep for real time, or write files outside of temporary locations.
