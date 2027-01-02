import 'dart:io';

import 'package:container/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The app is called Spacon (user's ruling 2027-01-02). A site's own isolated
/// space is still a container, and the code's names are unchanged.
void main() {
  test("the launcher's label is Spacon", () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:label="Spacon"'));
  });

  test('the recents screen, which SecureWindowPlugin names, says Spacon', () {
    final plugin = File(
      'android/app/src/main/kotlin/com/mono/container/SecureWindowPlugin.kt',
    ).readAsStringSync();
    expect(plugin, contains('.setLabel("Spacon")'));
  });

  testWidgets("the app's title is Spacon", (tester) async {
    await tester.pumpWidget(const ContainerApp());
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).title, 'Spacon');
  });

  // Changing it makes every install a different app: the permanent id is not
  // decided yet.
  test('the application id has not moved with the name', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('applicationId = "com.mono.container"'));
  });
}
