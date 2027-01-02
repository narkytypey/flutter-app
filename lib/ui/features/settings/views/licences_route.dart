import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../data/services/bundled_licences.dart';
import '../../../core/icons.dart';
import '../../../core/tokens.dart';
import '../../../core/typography.dart';
import '../../../core/widgets/icon_tap.dart';
import '../../../core/widgets/setting_row.dart';

/// Every component in [LicenseRegistry] with its licence texts: the app
/// first, the rest by name.
Future<List<(String, List<LicenseEntry>)>> collectLicences() async {
  final byName = <String, List<LicenseEntry>>{};
  try {
    await for (final entry in LicenseRegistry.licenses) {
      for (final name in entry.packages) {
        if (name != appPackageName) byName.putIfAbsent(name, () => []).add(entry);
      }
    }
  } catch (error) {
    // What was read before it is still worth showing.
    debugPrint('reading the licences failed: $error');
  }
  final names = byName.keys.toList()
    ..sort((a, b) {
      if (a == appLicenceName) return b == appLicenceName ? 0 : -1;
      if (b == appLicenceName) return 1;
      return a.toLowerCase().compareTo(b.toLowerCase());
    });
  return [for (final name in names) (name, byName[name]!)];
}

/// Settings' `Open source licences`: what the app is built from, each name
/// opening its licence. Everything is in the app; nothing is fetched. The
/// same in both vaults.
class LicencesRoute extends StatefulWidget {
  const LicencesRoute({super.key});

  @override
  State<LicencesRoute> createState() => _LicencesRouteState();
}

class _LicencesRouteState extends State<LicencesRoute> {
  late final Future<List<(String, List<LicenseEntry>)>> _licences = collectLicences();

  @override
  Widget build(BuildContext context) {
    return _LicencePage(
      title: 'Open source licences',
      child: FutureBuilder(
        future: _licences,
        builder: (context, snapshot) {
          final licences = snapshot.data;
          if (licences == null) return const SizedBox.shrink();
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: licences.length,
            itemBuilder: (context, index) {
              final (name, entries) = licences[index];
              return SettingRow(
                title: name,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => LicenceTextScreen(name: name, entries: entries),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// One component's licence texts, as written.
class LicenceTextScreen extends StatefulWidget {
  const LicenceTextScreen({super.key, required this.name, required this.entries});

  final String name;
  final List<LicenseEntry> entries;

  @override
  State<LicenceTextScreen> createState() => _LicenceTextScreenState();
}

class _LicenceTextScreenState extends State<LicenceTextScreen> {
  /// Null is the rule between two licences.
  late final List<LicenseParagraph?> _lines = [
    for (final (index, entry) in widget.entries.indexed) ...[
      if (index != 0) null,
      ...entry.paragraphs,
    ],
  ];

  @override
  Widget build(BuildContext context) {
    return _LicencePage(
      title: widget.name,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        itemCount: _lines.length,
        itemBuilder: (context, index) {
          final line = _lines[index];
          if (line == null) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: SizedBox(height: 1, child: ColoredBox(color: C.line)),
            );
          }
          final centred = line.indent == LicenseParagraph.centeredIndent;
          return Padding(
            padding: EdgeInsets.only(left: centred ? 0 : 16.0 * line.indent, bottom: 12),
            child: Text(
              line.text,
              textAlign: centred ? TextAlign.center : TextAlign.start,
              style: T.sub,
            ),
          );
        },
      ),
    );
  }
}

class _LicencePage extends StatelessWidget {
  const _LicencePage({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: 64),
              padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: C.line)),
              ),
              child: Row(
                children: [
                  IconTap(
                    glyph: AppGlyph.back,
                    label: 'Back',
                    onTap: () => Navigator.maybePop(context),
                    iconSize: 22,
                  ),
                  const SizedBox(width: 4),
                  Expanded(child: Text(title, style: T.screenTitle)),
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
