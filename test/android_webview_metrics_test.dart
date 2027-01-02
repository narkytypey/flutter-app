import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// No analytics or telemetry, ever (CLAUDE.md, Global constraints). WebView
/// uploads usage statistics of its own, per app, for an owner who shares
/// diagnostics with Google, unless the app's manifest opts out.
void main() {
  test("the app opts out of WebView's usage statistics", () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    final application =
        RegExp(r'<application\b.*</application>', dotAll: true).firstMatch(manifest)!.group(0)!;
    expect(
      application,
      matches(RegExp(r'<meta-data\s+android:name="android\.webkit\.WebView\.MetricsOptOut"\s+'
          r'android:value="true"\s*/>')),
    );
  });
}
