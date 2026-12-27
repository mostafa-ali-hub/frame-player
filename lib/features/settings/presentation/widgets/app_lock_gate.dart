/// App lock gate.
///
/// When the app lock is enabled and the auto-lock delay has passed,
/// the lock screen covers the app until the user authenticates
/// (biometric or device credential). Nothing behind the gate is
/// rendered while locked.
library;

import 'package:flutter/material.dart';
import 'package:frame/l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:frame/core/services/app_lock_service.dart';
import 'package:frame/core/theme/app_theme.dart';

class AppLockGate extends StatefulWidget {
  const AppLockGate({
    required this.enabled,
    required this.lockService,
    required this.child,
    this.onFailOpen,
    super.key,
  });

  final bool enabled;
  final AppLockService lockService;
  final Widget child;

  /// Turns the lock off for good. Called when the lock cannot be satisfied, so
  /// a stuck lock never survives a restart.
  final Future<void> Function()? onFailOpen;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate>
    with WidgetsBindingObserver {
  bool _locked = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.enabled) {
      _evaluate();
    }
  }

  @override
  void didUpdateWidget(AppLockGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && !oldWidget.enabled) {
      _evaluate();
    }
    if (!widget.enabled && _locked) {
      setState(() => _locked = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.enabled) return;
    if (state == AppLifecycleState.paused) {
      widget.lockService.onAppBackgrounded();
    }
    if (state == AppLifecycleState.resumed) {
      _evaluate();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Decides whether to lock, then asks for authentication straight away.
  ///
  /// Anything that goes wrong fails open: a lock that cannot be satisfied must
  /// never hold the app, and must never come back on the next launch.
  Future<void> _evaluate() async {
    if (_checking) return;
    _checking = true;
    bool shouldLock = false;
    try {
      shouldLock = await widget.lockService.shouldLock;
    } on Object {
      shouldLock = false;
    } finally {
      _checking = false;
    }
    if (!mounted) return;
    if (!shouldLock) {
      if (_locked) setState(() => _locked = false);
      return;
    }
    bool canAuth = false;
    try {
      canAuth = await widget.lockService.canAuthenticate;
    } on Object {
      canAuth = false;
    }
    if (!mounted) return;
    if (!canAuth) {
      // No biometrics and no device credential: the lock cannot be satisfied.
      await _failOpen();
      return;
    }
    setState(() => _locked = true);
    await _unlock();
  }

  Future<void> _unlock() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    bool ok = false;
    try {
      ok = await widget.lockService.authenticate(reason: l10n.lockAuthReason);
    } on Object {
      ok = false;
    }
    if (!mounted) return;
    if (ok) {
      setState(() => _locked = false);
    }
  }

  /// Lets the user in and clears the lock, so it cannot trap the app again.
  Future<void> _failOpen() async {
    widget.lockService.clearPendingLock();
    if (mounted) setState(() => _locked = false);
    try {
      await widget.onFailOpen?.call();
    } on Object {
      // Nothing else to do: the gate is already open.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || !_locked) return widget.child;
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    // The app theme, always dark: the previous version built a second
    // MaterialApp with no theme, which is why the lock screen was a white page.
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const <Locale>[
        Locale('en'),
        Locale('ar'),
      ],
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(Icons.lock, size: 64),
                const SizedBox(height: 24),
                Text(
                  l10n.appTitle,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    fontFamily: AppTheme.arabicFont,
                    fontFamilyFallback: <String>[AppTheme.latinFont],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.lockAuthReason,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontFamily: AppTheme.arabicFont,
                    fontFamilyFallback: <String>[AppTheme.latinFont],
                  ),
                ),
                const SizedBox(height: 32),
                FilledButton.icon(
                  onPressed: _unlock,
                  icon: const Icon(Icons.fingerprint),
                  label: Text(l10n.unlockApp),
                ),
                const SizedBox(height: 8),
                // Escape hatch: if the sensor or the credential will not
                // cooperate, the lock turns itself off instead of holding the
                // app hostage.
                TextButton(
                  onPressed: _failOpen,
                  child: Text(l10n.unlockWithoutLock),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
