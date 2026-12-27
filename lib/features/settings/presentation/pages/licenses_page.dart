/// Open-source licenses page.
///
/// Lists every third-party dependency with its license (brief section
/// 8 + 14: dependency inventory). The full license texts live in
/// `assets/licenses/` (generated from the pubspec inventory — see
/// README-DEVELOPER.md). Flutter's built-in license page is also
/// available from here.
library;

import 'package:flutter/material.dart';
import 'package:frame/l10n/app_localizations.dart';

/// Dependency inventory (verified 2026-12-26 against pub.dev).
/// License names are from each package's pub.dev listing.
const List<({String name, String version, String license})>
    kDependencyInventory = <({String name, String version, String license})>[
  (name: 'flutter_riverpod', version: '3.5.0', license: 'MIT'),
  (name: 'go_router', version: '18.2.1', license: 'BSD-3-Clause'),
  (name: 'drift', version: '2.36.0', license: 'MPL-2.0'),
  (name: 'sqlite3_flutter_libs', version: '0.6.0', license: 'BSD-3-Clause'),
  (name: 'local_auth', version: '3.0.4', license: 'BSD-3-Clause'),
  (name: 'flutter_secure_storage', version: '11.2.0', license: 'BSD-3-Clause'),
  (name: 'path_provider', version: '2.1.7', license: 'BSD-3-Clause'),
  (name: 'uuid', version: '4.7.0', license: 'MIT'),
  (name: 'drift_dev', version: '2.36.0', license: 'MPL-2.0'),
  (name: 'build_runner', version: '2.17.2', license: 'BSD-3-Clause'),
  (name: 'pigeon', version: '31.1.0', license: 'BSD-3-Clause'),
  (name: 'flutter_lints', version: '6.0.0', license: 'BSD-3-Clause'),
];

/// Native Android dependencies (Gradle, verified 2026-12-26).
const List<({String name, String version, String license})>
    kNativeDependencyInventory = <({String name, String version, String license})>[
  (name: 'androidx.media3:media3-exoplayer', version: '1.11.2', license: 'Apache-2.0'),
  (name: 'androidx.media3:media3-session', version: '1.11.2', license: 'Apache-2.0'),
  (name: 'androidx.media3:media3-common', version: '1.11.2', license: 'Apache-2.0'),
  (name: 'androidx.media3:media3-ui', version: '1.11.2', license: 'Apache-2.0'),
  (name: 'androidx.core:core-ktx', version: '1.13.1', license: 'Apache-2.0'),
  (name: 'androidx.documentfile:documentfile', version: '1.0.1', license: 'Apache-2.0'),
];

class LicensesPage extends StatelessWidget {
  const LicensesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.openSourceLicenses)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text(
            'Flutter / Dart',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final dep in kDependencyInventory)
            ListTile(
              title: Text(dep.name),
              subtitle: Text(dep.license),
              trailing: Text(dep.version),
            ),
          const SizedBox(height: 16),
          Text(
            'Android (native)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final dep in kNativeDependencyInventory)
            ListTile(
              title: Text(dep.name),
              subtitle: Text(dep.license),
              trailing: Text(dep.version),
            ),
          const SizedBox(height: 16),
          Text(
            'Fonts',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const ListTile(
            title: Text('IBM Plex Sans Arabic'),
            subtitle: Text('SIL Open Font License 1.1'),
          ),
          const ListTile(
            title: Text('Inter'),
            subtitle: Text('SIL Open Font License 1.1'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => showLicensePage(context: context),
            child: Text(l10n.openSourceLicenses),
          ),
        ],
      ),
    );
  }
}
