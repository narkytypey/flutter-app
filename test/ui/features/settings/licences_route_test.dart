import 'dart:io';

import 'package:container/data/services/bundled_licences.dart';
import 'package:container/ui/features/settings/views/licences_route.dart';
import 'package:container/ui/features/settings/views/settings_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/glyph_finders.dart';

const _entries = [
  LicenseEntryWithLineBreaks(['zebra'], 'The zebra licence.'),
  LicenseEntryWithLineBreaks(['Apple'], 'First text.'),
  LicenseEntryWithLineBreaks(['Apple', 'banana'], 'Shared text.'),
  LicenseEntryWithLineBreaks([appLicenceName], 'The app licence.'),
  LicenseEntryWithLineBreaks([appPackageName], 'The app licence.'),
];

void main() {
  tearDown(LicenseRegistry.reset);

  testWidgets('every bundled licence is in the app and is not empty', (tester) async {
    await tester.runAsync(() async {
      final entries = await bundledLicenceEntries().toList();

      expect([for (final entry in entries) entry.packages.single], bundledLicences.keys);
      for (final entry in entries) {
        expect(entry.paragraphs, isNotEmpty, reason: entry.packages.single);
      }
    });
  });

  /// A library added without its licence would ship unlisted.
  test('the Android libraries the app names are all listed', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final groups = {
      for (final match in RegExp(r'^\s+implementation\("([^:"]+):', multiLine: true).allMatches(gradle))
        match.group(1)!.startsWith('androidx.') ? 'androidx' : match.group(1)!,
    };
    const listedAs = {
      'androidx': 'AndroidX',
      'org.bouncycastle': 'Bouncy Castle',
      'info.guardianproject': 'tor-android',
    };

    expect(groups.difference(listedAs.keys.toSet()), isEmpty);
    expect(listedAs.values.toSet().difference(bundledLicences.keys.toSet()), isEmpty);
  });

  testWidgets('the app comes first, then every component by name', (tester) async {
    LicenseRegistry.reset();
    LicenseRegistry.addLicense(() => Stream.fromIterable(_entries));

    final licences = await tester.runAsync(collectLicences);

    expect([for (final (name, _) in licences!) name], [appLicenceName, 'Apple', 'banana', 'zebra']);
    expect(licences[1].$2, hasLength(2));
  });

  testWidgets('a licence that cannot be read does not hide the others', (tester) async {
    LicenseRegistry.reset();
    LicenseRegistry.addLicense(() async* {
      yield _entries.first;
      throw StateError('no such asset');
    });

    final licences = await tester.runAsync(collectLicences);

    expect([for (final (name, _) in licences!) name], ['zebra']);
  });

  testWidgets("a component opens its licence texts, and Back returns to the list", (tester) async {
    LicenseRegistry.reset();
    LicenseRegistry.addLicense(() => Stream.fromIterable(_entries));
    await tester.pumpWidget(const MaterialApp(home: LicencesRoute()));
    await tester.pumpAndSettle();
    expect(find.text('Open source licences'), findsOneWidget);

    await tester.tap(find.text('Apple'));
    await tester.pumpAndSettle();
    expect(find.text('First text.'), findsOneWidget);
    expect(find.text('Shared text.'), findsOneWidget);
    expect(find.text('The zebra licence.'), findsNothing);

    await tester.tap(findIconTap('Back'));
    await tester.pumpAndSettle();
    expect(find.text('zebra'), findsOneWidget);
  });

  for (final decoy in [true, false]) {
    testWidgets('Settings has the row, decoy configured: $decoy', (tester) async {
      addTearDown(tester.view.reset);
      tester.view.physicalSize = const Size(500, 2000);
      tester.view.devicePixelRatio = 1;
      final taps = <String>[];
      await tester.pumpWidget(MaterialApp(
        home: SettingsScreen(
          biometrics: false,
          biometricsAvailable: false,
          autoLockLabel: 'After 1 min',
          decoyEnabled: decoy,
          decoySiteCount: 0,
          hideFromSwitcher: true,
          panicOnFlip: false,
          onPanicLabel: 'Wipe + lock',
          searchEngineName: 'DuckDuckGo',
          securityLevelName: 'Standard',
          onChanged: (_, __) {},
          onTap: taps.add,
        ),
      ));

      await tester.tap(find.text('Open source licences'));
      expect(taps, ['licences']);
    });
  }
}
