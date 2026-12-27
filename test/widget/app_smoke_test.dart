import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frame/app.dart';
import 'package:frame/core/database/app_database.dart';
import 'package:frame/core/di/database_providers.dart';

/// Smoke test: the app boots with an empty in-memory database and
/// shows the home shell (bottom navigation) without exceptions.
///
/// This test does NOT touch the native player, SAF pickers or
/// thumbnails — those need a device. It proves the Dart UI layer
/// (router, theme, localization, providers) wires up.
void main() {
  testWidgets('Frame boots to the home shell', (WidgetTester tester) async {
    final AppDatabase db =
        AppDatabase.forTesting(NativeDatabase.memory());
    // NOTE: intentionally not closed here — closing the database while
    // the home page's Drift watch() streams are still subscribed can
    // hang the test isolate in this environment (see README). The
    // process exits right after the test, so nothing leaks in practice.

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const FrameApp(),
      ),
    );
    // Explicit pumps instead of pumpAndSettle: the home screen has
    // continuously animating widgets, so pumpAndSettle never returns.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(NavigationBar), findsOneWidget);
    // Home screen content (empty state) is visible.
    expect(find.byType(Scaffold), findsWidgets);

    // Unmount and flush Drift's stream-close timer: disposing the
    // ProviderScope schedules a zero-duration timer, and flutter_test
    // fails a test that ends with a pending timer.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  });
}
