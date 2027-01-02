import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// No analytics or telemetry, ever (CLAUDE.md, Global constraints). WebView
/// reports to Google in two ways of its own unless the app's manifest says
/// otherwise.
void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
  final application =
      RegExp(r'<application\b.*</application>', dotAll: true).firstMatch(manifest)!.group(0)!;

  Matcher hasMetaData(String name, String value) => matches(RegExp(
      '<meta-data\\s+android:name="${RegExp.escape(name)}"\\s+android:value="$value"\\s*/>'));

  test("the app opts out of WebView's usage statistics", () {
    expect(application, hasMetaData('android.webkit.WebView.MetricsOptOut', 'true'));
  });

  /// Each page's own setting does not cover a service worker's requests.
  test('Safe Browsing is off for the whole app, service workers included', () {
    expect(application, hasMetaData('android.webkit.WebView.EnableSafeBrowsing', 'false'));
  });
}
