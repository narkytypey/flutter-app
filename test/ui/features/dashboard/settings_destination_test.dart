import 'package:container/ui/features/settings/views/settings_route.dart';
import 'package:container/ui/features/scripts/views/scripts_route.dart';
import 'package:container/ui/features/settings/views/change_pin_route.dart';
import 'package:container/ui/features/settings/views/decoy_resync_route.dart';
import 'package:container/ui/features/settings/views/default_route_screen.dart';
import 'package:container/ui/features/settings/views/licences_route.dart';
import 'package:container/ui/features/workspaces/views/workspaces_route.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Settings rows lead to their screens', () {
    expect(settingsDestination('workspaces'), isA<WorkspacesRoute>());
    expect(settingsDestination('scripts'), isA<ScriptsRoute>());
    expect(settingsDestination('resyncDecoy'), isA<DecoyResyncRoute>());
    expect(settingsDestination('changePin'), isA<ChangePinRoute>());
    expect(settingsDestination('defaultRoute'), isA<DefaultRouteRoute>());
    expect(settingsDestination('licences'), isA<LicencesRoute>());
  });

  /// User's ruling, 2026-09-30: which sites the decoy shows is decided per
  /// workspace ("Show in decoy vault", `10b`), so the row opens Workspaces.
  test('Sites shown in decoy opens Workspaces', () {
    expect(settingsDestination('decoySites'), isA<WorkspacesRoute>());
  });

  test('rows that open a sheet, or nothing, have no screen', () {
    for (final key in ['autoLock', 'searchEngine', 'onPanic']) {
      expect(settingsDestination(key), isNull, reason: key);
    }
  });
}
