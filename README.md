# Spacon: an Android browser with a separate profile for each site

![Spacon: Android browser with per-site storage](docs/readme-banner.svg)

Spacon is an Android browser that keeps the cookies, storage, cache and permissions of each saved site apart. Each site can also have its own network route, including SOCKS5 or an HTTP proxy, and its own content filters.

Built with Flutter and Kotlin for Android 10 and later. [Build from source](#build-and-run) · [Run tests](#tests) · [Known limitations](#known-limitations)

![Four screens: the site list, a container opening through a proxy, the settings and the PIN screen](docs/readme-screens.png)

*The app's own screens, rendered from its widget tests with example sites.*

> **Development preview.** There is no signed APK or app-store release. Run it from source on an Android device or emulator. Spacon has not been independently audited. See the [verification notes](docs/superpowers/plans) for device checks and open gaps.

## How it works

- **Per-site isolation.** Each saved site gets its own WebView profile
  (cookies, storage, cache, permissions) through androidx.webkit's multi-profile
  API, which keeps that browser state separate across saved sites.
- **Per-site routing.** Direct, SOCKS5 or HTTP CONNECT. A site set to a proxy
  that becomes unreachable is refused — the interceptor never falls back to
  direct.
- **Built-in Tor, left out for now.** The code is here (Guardian Project's
  `tor-android`, run over a Unix socket), but builds don't offer it until its
  DNS leak is closed: see [known limitations](#known-limitations). To try it,
  build with `--dart-define=SPACON_TOR=true`. Without it, a site already set to
  Tor is refused, and so is an onion address on a direct route. Neither is ever
  opened directly.
- **A loopback authenticating proxy.** All WebView traffic goes through an
  in-app proxy that routes each connection by a random per-site credential, so
  Chromium does the HTTP and TLS work while the app still decides the route.
  This also closes preconnect leaks that `shouldInterceptRequest` cannot see.
- **Proxy logins.** Typed per site, or derived per site from its profile id,
  which a Tor proxy turns into a separate circuit for each site.
- **Tabs.** Several pages per container, up to six, with a switcher listing
  every open container and its pages. Pages survive a trip to the dashboard
  and come back without reloading.
- **Filtering and scripts.** Three bundled rule lists (no updates fetched at
  runtime), per-category blocked-request tallies, and a script library you can
  attach to individual sites, injected scoped to that site's origin.
- **Security levels.** Standard / Safer / Safest, as a vault default and as a
  per-site override — in the spirit of Mullvad Browser, limited to what WebView
  can actually switch off (CSP on cleartext documents, no WebAssembly, no
  WebGL; at Safest, no JavaScript and no network images).
- **Two-vault decoy model.** Two separate encrypted SQLite stores, selected by
  which PIN unwraps them. No query filters rows for privacy, and no aggregate
  ever counts across both vaults. The threat model is a **coerced unlock**, not
  forensic disk imaging.
- **Panic wipe.** Closes every container, wipes every profile and its kept
  downloads, destroys both vaults' keys and stores, and clears Tor's state —
  best-effort at each step, so one failure cannot leave it half done. Reachable
  from the container chrome, and optionally by flipping the phone face down.
- **No account, sync, or analytics.** The app has no telemetry and opts out of
  WebView's own usage statistics. Fonts are bundled, never fetched. Beyond the
  sites you open and the proxies you set, the app connects only to the Tor
  network, and only in a build that offers Tor, when you choose it.
- **Google Safe Browsing is off.** WebView does not check the addresses you
  visit with Google. It also means the app will not warn you about a known phishing or malware
  site.

### Where a request goes

```mermaid
flowchart LR
    W["Site's own WebView profile"] --> F{"Filter lists"}
    F -->|blocked| X[Dropped and counted]
    F --> L["Loopback proxy<br/>one random login per site"]
    L --> R{"The site's route"}
    R --> D[Direct]
    R --> S["SOCKS5 or HTTP CONNECT"]
    R -.-> T["Built-in Tor<br/>not in normal builds"]
    S -.->|proxy unreachable| E["Refused,<br/>never sent direct"]
```

## Build and run

Requires the Flutter SDK (CI pins **3.47.2** stable, Dart `^3.13.2`), the
Android SDK, and JDK 17. Android `minSdk` 29, `targetSdk` 36.

```sh
flutter pub get
flutter run                  # on a connected device or emulator
flutter build apk --debug    # the only check that compiles the Kotlin engine
```

The debug APK is large (~240 MB) because Tor's native libraries are bundled for
every ABI.

## Tests

```sh
flutter analyze
flutter test                                  # Dart: ~1,190 unit and widget tests
cd android && ./gradlew :app:testDebugUnitTest # Kotlin: ~380 JVM tests
```

`flutter analyze` and `flutter test` are Dart-only and never compile the Kotlin
engine — `flutter build apk --debug` is what catches Kotlin errors. CI
(`.github/workflows/dart.yml`) runs all four on every push to `main`.

Host-side helpers for on-device checks (a logging SOCKS5/CONNECT proxy, a
logging DNS forwarder, a socket watcher) live in `tool/device-check/`.

## Layout

```
lib/
  domain/     models and pure logic (routes, filters, crypto contracts)
  data/       SQLite repositories, vault store, services
  ui/
    core/     design tokens, typography, drawn line icons, shared widgets
    features/ one directory per screen area, each split view_models/ and views/
android/app/src/main/kotlin/com/mono/container/
  engine/     WebView profiles, routing, tunnels, loopback proxy, downloads, Tor
docs/superpowers/
  specs/      approved design specs
  plans/      one implementation plan per subsystem, with its own verification
              record, known gaps and handoff notes
```

No code generation anywhere — no `build_runner`, `freezed` or `drift`, only
hand-written mappers.

## Design source of truth

The UI is transcribed from `Sandbox Container -canvas-.dc.html`, a 32-screen
canvas spec. User-facing copy comes from there verbatim and is never
paraphrased or re-capitalised. `CLAUDE.md` holds the working notes: what each
plan built, what is verified on a device, and what is still open.

## Known limitations

- Android only. No iOS, web or desktop target.
- DNS prefetch hints from a page are still resolved by the phone's own DNS,
  whatever route the site uses; WebView's `ResolveHost` ignores proxies. So a
  page can make the phone look up a name outside the proxy. This is why Tor is
  left out for now.
- WebView sends `X-Requested-With: com.mono.container` on every request,
  naming the app to every site. The header's allow-list API is unsupported on
  current WebView builds, and the loopback proxy only sees TLS tunnels, so
  there is no known fix.
- Deleting a WebView profile the process has loaded is refused by Chromium, so
  such a profile is cleared in place and journaled for deletion at the next
  start. History and network state can survive until then — unreachable from
  the app meanwhile.
- Nothing has been audited by anyone. Don't rely on it where being wrong
  matters.

## Licence

GNU General Public License v3.0. See [`LICENSE`](LICENSE).

The bundled IBM Plex fonts are under the SIL Open Font License
(`assets/fonts/OFL-IBMPlex.txt`).
