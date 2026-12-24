# go

Go implementation of ivdi (feature parity with [pyiv](https://github.com/rl337/pyiv)).

Status: Planned

## Goals

- Type-based constructor injection
- Scopes
- Qualified keys
- Minimal dependencies
- Strong test doubles support

## Usage as a dependency

The module path is `github.com/rl337/ivdi/go`.

```bash
go get github.com/rl337/ivdi/go@latest
```

Or pin a version (tags must be prefixed with the subdirectory, e.g. `go/v0.1.0`):

```bash
go get github.com/rl337/ivdi/go@v0.1.0
```

```go
import "github.com/rl337/ivdi/go"
```

For local development against the monorepo, use a `replace` directive or a Go workspace.
