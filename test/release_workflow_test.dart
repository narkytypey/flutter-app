import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The signing key must not reach the job that runs the dependencies' code,
/// and nothing may be published without a person pressing the button.
void main() {
  final workflow = File('.github/workflows/release.yml').readAsStringSync();
  String job(String name) =>
      RegExp('^  $name:\\n((?:    .*\\n|\\n)+)', multiLine: true).firstMatch(workflow)!.group(1)!;

  test('only the sign job reads the secrets', () {
    expect(job('sign'), contains('secrets.SPACON_KEYSTORE_BASE64'));
    expect(job('build'), isNot(contains('secrets.')));
    expect(job('draft'), isNot(contains('secrets.')));
    expect('secrets.'.allMatches(workflow).length, 'secrets.'.allMatches(job('sign')).length);
  });

  test('the key is kept for main and version tags', () {
    expect(job('sign'), contains('environment: release'));
  });

  test('every action is pinned to a commit', () {
    final uses = RegExp(r'uses: (\S+)').allMatches(workflow).map((m) => m.group(1)!);
    expect(uses, isNotEmpty);
    expect(uses, everyElement(matches(RegExp(r'@[0-9a-f]{40}$'))));
  });

  test('it builds an APK per processor type', () {
    expect(job('build'), contains('flutter build apk --release --split-per-abi'));
  });

  test('a release is only ever a draft, and only from a tag', () {
    expect(job('draft'), contains('--draft'));
    expect(job('draft'), contains("if: github.ref_type == 'tag'"));
  });

  test('no key is in the repository', () {
    final ignored = File('android/.gitignore').readAsStringSync();
    for (final pattern in ['key.properties', '**/*.keystore', '**/*.jks', '**/*.p12']) {
      expect(ignored, contains(pattern));
    }
  });
}
