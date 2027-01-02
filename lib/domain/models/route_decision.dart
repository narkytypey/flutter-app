import '../tor_switch.dart';
import 'site.dart';

/// Why a request was refused. These are distinguished because the user's
/// remedy differs: an unreachable proxy is a local problem, a refused one is a
/// policy problem at the far end. Spec `8b` currently says only "Proxy
/// unreachable"; the copy is Plan 4's to settle.
enum RouteFailure {
  proxyUnreachable,
  proxyRefused,
  upstreamTimeout,
  tlsFailure,
  misconfigured,

  /// This WebView cannot override its proxy, so a proxied site cannot be
  /// routed and is refused at open (P2 spec §3.3). Direct sites still open.
  unsupported,

  /// The site's proxy turned its login down, or wanted one it does not have
  /// (proxy-auth spec §3).
  proxyLoginRejected,

  /// Built-in Tor is off, failed, stalled or was let go of (built-in Tor
  /// spec §4.3). Never direct.
  torFailed,

  /// The open itself threw (the vault's lists and scripts could not be read,
  /// or the engine failed): the app's own failure, not the network's. Dart
  /// only; Kotlin never names it.
  openFailed,
}

sealed class RouteDecision {
  const RouteDecision();
}

class RouteDirect extends RouteDecision {
  const RouteDirect();
}

class RouteProxy extends RouteDecision {
  const RouteProxy({required this.host, required this.port, required this.mode});

  final String host;
  final int port;
  final ProxyMode mode;
}

/// Through built-in Tor (built-in Tor spec §5).
class RouteTor extends RouteDecision {
  const RouteTor();
}

class RouteRefused extends RouteDecision {
  const RouteRefused(this.failure);

  final RouteFailure failure;
}

/// Turn 8: "never fall back to a direct connection on its own." A site that
/// asked for a proxy and cannot have one gets [RouteRefused]. There is
/// deliberately no branch that returns [RouteDirect] for such a site — if you
/// add one, you have removed the product's central guarantee.
RouteDecision resolveRoute(Site site, {required bool proxyReachable}) {
  if (site.proxyMode == ProxyMode.direct) return const RouteDirect();

  // For a Tor site, [proxyReachable] is whether Tor is up.
  if (site.proxyMode == ProxyMode.tor) {
    return proxyReachable ? const RouteTor() : const RouteRefused(RouteFailure.torFailed);
  }

  final host = site.proxyHost;
  final port = site.proxyPort;
  if (host == null || host.isEmpty || port == null) {
    return const RouteRefused(RouteFailure.misconfigured);
  }
  if (!proxyReachable) return const RouteRefused(RouteFailure.proxyUnreachable);

  return RouteProxy(host: host, port: port, mode: site.proxyMode);
}

String refusalMessage(RouteFailure failure) => switch (failure) {
      RouteFailure.proxyUnreachable => 'Cannot reach the proxy',
      RouteFailure.proxyRefused => 'The proxy refused the destination',
      RouteFailure.upstreamTimeout => 'The destination did not respond',
      RouteFailure.tlsFailure => 'The secure connection failed',
      RouteFailure.misconfigured => 'This site has no proxy configured',
      RouteFailure.unsupported => 'This phone cannot route sites through a proxy',
      RouteFailure.proxyLoginRejected => 'The proxy rejected the login',
      RouteFailure.torFailed => torAvailable ? 'Tor did not connect' : torLeftOut,
      RouteFailure.openFailed => 'This site could not be opened',
    };
