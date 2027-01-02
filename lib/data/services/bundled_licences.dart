import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The app's own name in the list of licences.
const appLicenceName = 'Spacon';

/// The app again, as Flutter's own list names it: after its Dart package.
const appPackageName = 'container';

/// What ships in the app that Flutter's own list leaves out: the app, its
/// fonts, and the Android libraries. Flutter already lists itself and every
/// Dart package (`NOTICES`).
const bundledLicences = <String, String>{
  appLicenceName: 'LICENSE',
  'AndroidX': 'assets/licences/apache-2.0.txt',
  'Bouncy Castle': 'assets/licences/bouncy-castle.txt',
  'IBM Plex': 'assets/fonts/OFL-IBMPlex.txt',
  'JetBrains annotations': 'assets/licences/apache-2.0.txt',
  'JSpecify': 'assets/licences/apache-2.0.txt',
  'jtorctl': 'assets/licences/jtorctl.txt',
  'Kotlin': 'assets/licences/apache-2.0.txt',
  'kotlinx.coroutines': 'assets/licences/apache-2.0.txt',
  'libevent': 'assets/licences/libevent.txt',
  'ListenableFuture (Guava)': 'assets/licences/apache-2.0.txt',
  'OpenSSL': 'assets/licences/apache-2.0.txt',
  'ReLinker': 'assets/licences/apache-2.0.txt',
  'SQLCipher': 'assets/licences/sqlcipher.txt',
  'SQLCipher for Android': 'assets/licences/sqlcipher-android.txt',
  'Tor': 'assets/licences/tor.txt',
  'tor-android': 'assets/licences/tor-android.txt',
  'zlib': 'assets/licences/zlib.txt',
  'Zstandard': 'assets/licences/zstd.txt',
};

/// For [LicenseRegistry.addLicense], once at start. Read only when the
/// licences are opened.
Stream<LicenseEntry> bundledLicenceEntries({AssetBundle? bundle}) async* {
  final assets = bundle ?? rootBundle;
  for (final MapEntry(key: name, value: asset) in bundledLicences.entries) {
    yield LicenseEntryWithLineBreaks([name], await assets.loadString(asset));
  }
}
