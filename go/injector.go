// Package ivdi provides Guice-style dependency injection for Go.
//
// What Problem Does This Solve?
//
// Applications that construct their own object graphs become hard to test
// and hard to reconfigure. ivdi lets you register interfaces to
// implementations once and resolve the graph by type, so production and
// test code can swap implementations without global mocks.
//
// Real-World Use Cases:
//
//   - Swap a real database client for an in-memory double in tests.
//   - Share a single logger or metrics client across an injector.
//   - Build different object graphs for different environments.
//
// Architecture:
//
//   - Config: registration surface (subclass or function that binds types).
//   - Injector: resolves types according to the registered bindings.
//
// Usage:
//
//	See ExampleInjector_Inject for a complete runnable example.
package ivdi

import "fmt"

// Injector resolves dependencies according to a set of registrations.
//
// Why this exists: Without a central place to ask for dependencies, every
// call site must know concrete types. An Injector lets you request an
// interface and receive the implementation that was registered for it.
//
// Example:
//
//	See ExampleInjector_Inject.
type Injector struct {
	bindings map[string]any
}

// New returns an Injector with the given bindings.
//
// Why this exists: Provides a simple construction path for tests and small
// applications before a full Config/Binder surface is added.
func New(bindings map[string]any) *Injector {
	return &Injector{bindings: bindings}
}

// Inject returns the value registered for the given type name.
//
// Why this exists: The primary resolution API. Call sites depend on
// abstractions; the injector supplies the concrete value.
//
// Example:
//
//	See ExampleInjector_Inject.
func (i *Injector) Inject(typeName string) (any, error) {
	v, ok := i.bindings[typeName]
	if !ok {
		return nil, fmt.Errorf("no binding for %s", typeName)
	}
	return v, nil
}
