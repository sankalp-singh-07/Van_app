/// Build flavor, selected by which `main_*.dart` entry point launched the app.
///
/// This is the seam a backend config drops into later (P22) — each flavor
/// points at its own environment. Today nothing reads it but the app title,
/// because there is no backend to point at.
enum Flavor { dev, staging, prod }

/// Set once by [bootstrap] before `runApp`. Defaults to prod so that any
/// entry point which forgets to set it fails safe rather than silently
/// talking to a development environment.
Flavor appFlavor = Flavor.prod;
// x
