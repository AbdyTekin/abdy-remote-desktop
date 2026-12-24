import 'dart:async';

import 'package:ard_ui/ard_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/lifecycle.dart';
import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../widgets/common.dart';
import 'lock_controller.dart';

/// Shows [child] only while the app is unlocked. A running session goes on underneath, but
/// it can neither be seen nor receive input.
class LockGate extends ConsumerStatefulWidget {
  const LockGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate> with WidgetsBindingObserver {
  /// Nothing is built, and nothing loaded, before the first unlock.
  bool _wasUnlocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lock = ref.read(lockProvider.notifier);
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        lock.onLeave();
      // In split screen the app becomes visible long before it is resumed, if ever.
      case AppLifecycleState.inactive || AppLifecycleState.resumed:
        lock.onReturn();
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final phase = ref.watch(lockProvider);
    final isLocked = phase != LockPhase.unlocked;
    if (!isLocked) _wasUnlocked = true;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_wasUnlocked)
          Offstage(
            offstage: isLocked,
            child: TickerMode(
              enabled: !isLocked,
              child: ExcludeFocus(excluding: isLocked, child: widget.child),
            ),
          ),
        if (isLocked) LockScreen(phase: phase),
      ],
    );
  }
}

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({required this.phase, super.key});

  final LockPhase phase;

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> with WidgetsBindingObserver {
  bool _hasAsked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
      ..addObserver(this)
      ..addPostFrameCallback((_) => _askOnce());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _askOnce();

  /// Asks by itself once, as soon as the app is in front; after a cancel the user decides
  /// when to try again.
  void _askOnce() {
    if (_hasAsked || !isAppResumed) return;
    _hasAsked = true;
    _unlock();
  }

  void _unlock() {
    if (!mounted) return;
    final l10n = context.l10n;
    unawaited(
      ref.read(lockProvider.notifier).unlock(reason: l10n.unlockReason, title: l10n.appName),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    if (widget.phase == LockPhase.noScreenLock) {
      return Material(
        color: theme.colorScheme.surface,
        child: SafeArea(
          child: MessageView(
            icon: Icons.lock_open,
            title: l10n.noScreenLockTitle,
            text: l10n.noScreenLockText,
            actions: [
              FilledButton(
                onPressed: ref.read(systemBridgeProvider).openSecuritySettings,
                child: Text(l10n.openSettings),
              ),
              OutlinedButton(
                onPressed: ref.read(lockProvider.notifier).continueWithoutLock,
                child: Text(l10n.continueWithoutLock),
              ),
            ],
          ),
        ),
      );
    }
    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ArdLogo(size: 88),
                const SizedBox(height: 24),
                Text(l10n.lockedTitle, style: theme.textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  widget.phase == LockPhase.lockedOut ? l10n.lockedOutText : l10n.lockedText,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 32),
                FilledButton.icon(
                  onPressed: widget.phase == LockPhase.asking ? null : _unlock,
                  icon: const Icon(Icons.fingerprint),
                  label: Text(l10n.unlock),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
