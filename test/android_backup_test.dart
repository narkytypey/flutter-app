import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Android backs up an app's files by default, and both vaults' stores and
/// their PIN-wrapped keys are such files: a copy in a backup would outlive a
/// panic wipe. Found by reading the code 2027-01-02.
void main() {
  // Comments name the attributes too, so they must not count.
  String read(String path) => File(path)
      .readAsStringSync()
      .replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');

  const src = 'android/app/src';
  const everyDomain = {
    'root', 'file', 'database', 'sharedpref', 'external', //
    'device_root', 'device_file', 'device_database', 'device_sharedpref',
  };

  test('the app is left out of backups', () {
    final application = RegExp(r'<application[^>]*>')
        .firstMatch(read('$src/main/AndroidManifest.xml'))!
        .group(0)!;
    expect(application, contains('android:allowBackup="false"'));
    expect(application,
        contains('android:dataExtractionRules="@xml/data_extraction_rules"'));
  });

  test('no build type overrides that', () {
    // A build type's manifest wins over main's when Gradle merges them.
    final others = Directory(src)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('AndroidManifest.xml'))
        .where((f) => !f.path.endsWith('main/AndroidManifest.xml'));
    expect(others, isNotEmpty);
    for (final manifest in others) {
      expect(read(manifest.path),
          isNot(matches(RegExp('allowBackup|dataExtractionRules'))),
          reason: manifest.path);
    }
  });

  for (final section in ['cloud-backup', 'device-transfer']) {
    test('the rules exclude everything from $section', () {
      final rules = read('$src/main/res/xml/data_extraction_rules.xml');
      // Android takes a missing section to mean "copy everything".
      final body = RegExp('<$section>(.*?)</$section>', dotAll: true)
          .firstMatch(rules)!
          .group(1)!;
      final excluded = RegExp(r'<exclude domain="(\w+)" path="\."/>')
          .allMatches(body)
          .map((m) => m.group(1))
          .toSet();
      expect(excluded, everyDomain);
      expect(body, isNot(contains('<include')));
    });
  }
}
