import 'package:flutter/foundation.dart';

/// Whether this build offers built-in Tor. Off unless the app is built with
/// `--dart-define=SPACON_TOR=true`.
///
/// Off for the first release: a Tor page's dns-prefetch hints are still looked
/// up through the phone's own DNS (built-in Tor spec §10, leak a2), which
/// tells its resolver where the page points.
const _builtWithTor = bool.fromEnvironment('SPACON_TOR');

/// The one switch for it. While it is false, no form offers Tor to a site that
/// is not on it, and the engine never starts Tor. A site or default route
/// already on Tor stays on it and is refused (`8b`), never sent direct; so is
/// an onion address.
bool get torAvailable => debugTorAvailable ?? _builtWithTor;

/// What a refused Tor site, and a form on Tor, say while it is false. New copy,
/// not in the spec: §7's would say Tor was tried.
const torLeftOut = 'This version does not include Tor';

/// Set by tests only, as Flutter's own `debug…Override`s are.
@visibleForTesting
bool? debugTorAvailable;
