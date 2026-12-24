import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../platform/authenticator.dart';

enum LockPhase {
  unlocked,
  locked,

  /// Android's prompt is open.
  asking,

  /// The phone itself has no lock, so there is nothing to ask for.
  noScreenLock,
  lockedOut,
}

final lockProvider = NotifierProvider<LockController, LockPhase>(LockController.new);

/// Locks the app at the start and after a minute in the background (FR-05).
class LockController extends Notifier<LockPhase> {
  static const Duration grace = Duration(minutes: 1);

  /// When the app left the screen, in time since the phone was started.
  Duration? _leftAt;

  Duration Function() get _elapsed => ref.read(elapsedTimeProvider);

  @override
  LockPhase build() =>
      ref.read(settingsProvider).lockEnabled ? LockPhase.locked : LockPhase.unlocked;

  void onLeave() => _leftAt ??= _elapsed();

  /// Locks if the app was away for too long. Calling it again changes nothing, so whoever
  /// is about to act for the user can make sure that the state is up to date.
  void onReturn() {
    final left = _leftAt;
    _leftAt = null;
    if (left == null || !ref.read(settingsProvider).lockEnabled) return;
    if (state == LockPhase.unlocked && _elapsed() - left >= grace) state = LockPhase.locked;
    // The user may come back from the settings with a new screen lock.
    if (state == LockPhase.noScreenLock) state = LockPhase.locked;
  }

  Future<void> unlock({required String reason, required String title}) async {
    if (state == LockPhase.asking || state == LockPhase.unlocked) return;
    state = LockPhase.asking;
    if (!await ref.read(systemBridgeProvider).hasScreenLock()) {
      if (ref.mounted) state = LockPhase.noScreenLock;
      return;
    }
    final result = await ref.read(authenticatorProvider).unlock(reason: reason, title: title);
    if (!ref.mounted) return;
    state = switch (result) {
      UnlockResult.success => LockPhase.unlocked,
      UnlockResult.noScreenLock => LockPhase.noScreenLock,
      UnlockResult.lockedOut => LockPhase.lockedOut,
      UnlockResult.cancelled || UnlockResult.failed => LockPhase.locked,
    };
    // Unlocking can take the app to the background for a moment; that time doesn't count.
    _leftAt = null;
  }

  /// Uses the app without a lock because the phone has none.
  void continueWithoutLock() {
    ref.read(settingsProvider.notifier).change((s) => s.copyWith(lockEnabled: false));
    state = LockPhase.unlocked;
  }

  /// Turning the lock off needs the same proof as opening the app. Returns true when the
  /// setting was changed.
  Future<bool> setEnabled({
    required bool enabled,
    required String reason,
    required String title,
  }) async {
    if (!await ref.read(systemBridgeProvider).hasScreenLock()) return false;
    final result = await ref.read(authenticatorProvider).unlock(reason: reason, title: title);
    if (!ref.mounted || result != UnlockResult.success) return false;
    ref.read(settingsProvider.notifier).change((s) => s.copyWith(lockEnabled: enabled));
    return true;
  }
}
