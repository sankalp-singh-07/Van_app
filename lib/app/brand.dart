/// The brand, in one place.
///
/// **VANTERA is the product's real name** — settled, not a working title. The
/// old placeholder gate (`assertBrandConfigured`) existed to stop a prod build
/// shipping an undecided name; with the name decided it guarded nothing and is
/// gone.
///
/// The application id is settled too: **`com.vantera.app`**, applied
/// consistently across `android/app/build.gradle.kts`, the Kotlin package,
/// `ios/Runner.xcodeproj` (`PRODUCT_BUNDLE_IDENTIFIER` + `APP_GROUP_ID`,
/// `group.com.vantera.app` per flavor) and
/// `lib/surface/surface_bridge.dart` — `test/surface_contract_test.dart`
/// holds the Dart and native halves together. It can still be changed with a
/// find-and-replace until the first store upload; after that it is the
/// primary key of the listing and can never change.
///
/// # Still on the pre-upload checklist
///
/// * [appDomain] serves `/terms`, `/privacy`, `/support` and
///   `/delete-account` from `website/` — the first two because both stores
///   require them to resolve before review, the last because Play requires a
///   deletion URL reachable without signing in.
/// * The backend URL is **not** derived from [appDomain] and must be passed
///   explicitly: `vercel.app` is a public-suffix domain, so nested
///   subdomains like `api.vantera-van.vercel.app` cannot exist (no DNS, no TLS).
///   The API is the `vantera-api` Cloudflare Worker; once deployed, prod and
///   staging builds pass its URL via `--dart-define=VANTERA_API_URL=…` (see
///   `ApiClient.defaultBaseUrl`, which asserts on a prod build without one).
library;

/// The product name, as shown to users.
const appName = 'VANTERA';

/// The web home. Terms and Privacy are served from it, and both stores
/// require both to resolve before review. Overridable per environment so a
/// custom domain later is a build flag, not a diff.
const appDomain = String.fromEnvironment(
  'VANTERA_DOMAIN',
  defaultValue: 'vantera-van.vercel.app',
);

Uri get termsUrl => Uri.https(appDomain, '/terms');
Uri get privacyUrl => Uri.https(appDomain, '/privacy');
Uri get supportUrl => Uri.https(appDomain, '/support');
