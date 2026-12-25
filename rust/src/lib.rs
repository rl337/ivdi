//! Guice-style dependency injection for Rust.
//!
//! # What Problem Does This Solve?
//!
//! Applications that construct their own object graphs become hard to test
//! and hard to reconfigure. ivdi lets you register abstractions to
//! implementations once and resolve them by type.
//!
//! # Real-World Use Cases
//!
//! - Swap a real database client for an in-memory double in tests.
//! - Share a single logger across an injector.
//! - Build different object graphs for different environments.
//!
//! # Examples
//!
//! ```
//! use ivdi::Injector;
//! use std::collections::HashMap;
//!
//! let mut bindings = HashMap::new();
//! bindings.insert("Database", "postgres");
//!
//! let inj = Injector::new(bindings);
//! assert_eq!(inj.inject("Database").unwrap(), "postgres");
//! ```

use std::collections::HashMap;

/// Resolves dependencies according to a set of registrations.
///
/// # Why this exists
///
/// Without a central place to ask for dependencies, every call site must
/// know concrete types. An [`Injector`] lets you request an abstraction
/// and receive the implementation that was registered for it.
///
/// # Examples
///
/// ```
/// use ivdi::Injector;
/// use std::collections::HashMap;
///
/// let mut bindings = HashMap::new();
/// bindings.insert("Database", "postgres");
///
/// let inj = Injector::new(bindings);
/// assert_eq!(inj.inject("Database").unwrap(), "postgres");
/// ```
pub struct Injector {
    bindings: HashMap<&'static str, &'static str>,
}

impl Injector {
    /// Returns an injector with the given bindings.
    ///
    /// # Why this exists
    ///
    /// Provides a simple construction path for tests and small applications
    /// before a full Config/Binder surface is added.
    pub fn new(bindings: HashMap<&'static str, &'static str>) -> Self {
        Self { bindings }
    }

    /// Returns the value registered for the given type name.
    ///
    /// # Why this exists
    ///
    /// The primary resolution API. Call sites depend on abstractions; the
    /// injector supplies the concrete value.
    ///
    /// # Errors
    ///
    /// Returns an error if no binding exists for the requested type.
    ///
    /// # Examples
    ///
    /// ```
    /// use ivdi::Injector;
    /// use std::collections::HashMap;
    ///
    /// let mut bindings = HashMap::new();
    /// bindings.insert("Logger", "file");
    ///
    /// let inj = Injector::new(bindings);
    /// assert_eq!(inj.inject("Logger").unwrap(), "file");
    /// ```
    pub fn inject(&self, type_name: &str) -> Result<&'static str, String> {
        self.bindings
            .get(type_name)
            .copied()
            .ok_or_else(|| format!("no binding for {type_name}"))
    }
}
