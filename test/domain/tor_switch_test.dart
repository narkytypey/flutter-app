import 'package:container/data/services/container_engine_channel.dart';
import 'package:container/domain/models/destination.dart';
import 'package:container/domain/models/proxy_route.dart';
import 'package:container/domain/models/route_display.dart';
import 'package:container/domain/models/route_failure_copy.dart';
import 'package:container/domain/models/site.dart';
import 'package:container/domain/models/workspace.dart';
import 'package:container/domain/tor_switch.dart';
import 'package:container/ui/features/add_site/views/add_site_screen.dart';
import 'package:container/ui/features/settings/views/default_route_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _onion = 'http://duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad.onion/';
const _torLine = 'Through the Tor network. Each site gets its own circuit.';

const _workspaces = [
  Workspace(id: 'ws-personal', name: 'Personal', markerIndex: 0, storageRule: StorageRule.keep),
];

Site _torSite() => const Site(
      id: 's1',
      workspaceId: 'ws-personal',
      name: 'Forum',
      monogram: 'Fr',
      url: 'https://forum.example.com',
      profileId: 'p1',
      proxyMode: ProxyMode.tor,
    );

Future<void> _pumpForm(WidgetTester tester, {Site? initial, ValueChanged<Site>? onSave}) async {
  addTearDown(tester.view.reset);
  tester.view.physicalSize = const Size(428, 1400);
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(MaterialApp(
    home: AddSiteScreen(initial: initial, workspaces: _workspaces, onSave: onSave ?? (_) {}),
  ));
}

Future<void> _pumpDefaultRoute(WidgetTester tester, ProxyRoute initial) =>
    tester.pumpWidget(MaterialApp(home: DefaultRouteScreen(initial: initial, onDone: (_) {})));

/// Tor left out of the build, as the first release does. Every other test runs
/// with it on (`flutter_test_config.dart`).
void main() {
  test('a build offers Tor only when it is told to', () {
    debugTorAvailable = null;
    expect(torAvailable, isFalse);
  });

  group('with Tor off', () {
    setUp(() => debugTorAvailable = false);

    testWidgets("a new site's Network tab offers SOCKS5 and HTTP only", (tester) async {
      await _pumpForm(tester);
      await tester.tap(find.text('Network'));
      await tester.pumpAndSettle();

      expect(find.text('SOCKS5'), findsOneWidget);
      expect(find.text('HTTP'), findsOneWidget);
      expect(find.text('Tor'), findsNothing);
    });

    testWidgets('the Default route screen offers SOCKS5 and HTTP only', (tester) async {
      await _pumpDefaultRoute(tester, ProxyRoute.direct);

      expect(find.text('SOCKS5'), findsOneWidget);
      expect(find.text('HTTP'), findsOneWidget);
      expect(find.text('Tor'), findsNothing);
    });

    testWidgets('a default route already on Tor still reads as Tor', (tester) async {
      await _pumpDefaultRoute(tester, ProxyRoute.tor);

      expect(find.text('Tor'), findsOneWidget);
      expect(find.text('$torLeftOut.'), findsOneWidget);
      expect(find.text(_torLine), findsNothing);
    });

    testWidgets('a site already on Tor still reads as Tor, and a save keeps it there',
        (tester) async {
      Site? saved;
      await _pumpForm(tester, initial: _torSite(), onSave: (site) => saved = site);
      await tester.tap(find.text('Network'));
      await tester.pumpAndSettle();
      expect(find.text('Tor'), findsOneWidget);
      expect(find.text('$torLeftOut.'), findsOneWidget);
      expect(find.text(_torLine), findsNothing);

      await tester.tap(find.text('Save'));
      await tester.pump();

      expect(saved!.proxyMode, ProxyMode.tor);
    });

    test('an onion address still goes to Tor, never direct', () {
      final destination = destinationFor(Uri.parse(_onion), route: ProxyRoute.direct, saved: const []);

      expect((destination as Throwaway).mode, ProxyMode.tor);
    });

    test('8b says why, not that Tor was tried', () {
      expect(proxyFailureHeadline(RouteFailure.torFailed), torLeftOut);
      expect(
        proxyFailureDetail(RouteFailure.torFailed, siteName: 'Forum', tunnelDescriptor: 'Tor'),
        'Forum is set to go through Tor. '
        'The page was not loaded, so no request left your device.',
      );
    });

    test('8b offers a Tor site no way direct', () {
      expect(canOpenWithoutTunnel(_torSite()), isFalse);
      expect(canOpenWithoutTunnel(_torSite().copyWith(proxyMode: ProxyMode.socks5)), isTrue);
    });

    test('a stored route of Tor is read as Tor, never direct', () {
      expect(ProxyRoute.fromStored(ProxyRoute.tor.toStored()), ProxyRoute.tor);
    });
  });

  group('the engine is told', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    const methods = MethodChannel('com.mono.container/engine');
    const events = EventChannel('com.mono.container/sessions');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    tearDown(() {
      messenger.setMockMethodCallHandler(methods, null);
      messenger.setMockStreamHandler(events, null);
    });

    for (final available in [true, false]) {
      test('torAvailable: $available, with the site still on Tor', () async {
        debugTorAvailable = available;
        messenger.setMockStreamHandler(
            events, MockStreamHandler.inline(onListen: (_, __) {}));
        final calls = <MethodCall>[];
        messenger.setMockMethodCallHandler(methods, (call) async {
          calls.add(call);
          return <String, Object?>{
            'siteId': 's1',
            'phase': 'refused',
            'lastActiveAt': null,
            'blockedCount': 0,
            'categoryCounts': <String, Object?>{},
            'failure': 'torFailed',
          };
        });

        final session = await ChannelContainerEngine().open(_torSite());

        final args = calls.single.arguments as Map<Object?, Object?>;
        expect(args['proxyMode'], 'tor');
        expect(args['torAvailable'], available);
        expect(session.failure, RouteFailure.torFailed);
      });
    }
  });
}
