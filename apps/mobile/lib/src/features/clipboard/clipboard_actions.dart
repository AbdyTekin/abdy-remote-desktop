import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart' show ClipboardText;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/lifecycle.dart';
import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../platform/system_bridge.dart';
import '../../session/clipboard_sync.dart';
import '../../session/remote_session.dart';
import '../../widgets/common.dart';
import '../lock/lock_controller.dart';

/// Sends what is on the phone's clipboard because the user asked for it.
Future<void> sendPhoneClipboard(BuildContext context, WidgetRef ref, RemoteSession session) async {
  final l10n = context.l10n;
  final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
  if (!context.mounted) return;
  if (text == null || text.isEmpty) return showMessage(context, l10n.clipboardEmpty);
  if (text.length > ClipboardText.maxLength) return showMessage(context, l10n.clipboardTooLong);
  if (session.hostInfo.value?.clipboardEnabled == false) {
    return showMessage(context, l10n.clipboardOffOnPc);
  }
  final sent = session.send(ClipboardText(text));
  showMessage(context, sent ? l10n.clipboardSent : l10n.problemLostTitle);
}

/// Keeps both clipboards equal while [child] is shown (FR-50).
///
/// Android only lets the visible app read the clipboard and tells the user each time it
/// does. So it is read when the session starts and when the user comes back to the app, and
/// only if something was copied since the last time.
class ClipboardLink extends ConsumerStatefulWidget {
  const ClipboardLink({required this.session, required this.child, super.key});

  final RemoteSession session;
  final Widget child;

  @override
  ConsumerState<ClipboardLink> createState() => _ClipboardLinkState();
}

class _ClipboardLinkState extends ConsumerState<ClipboardLink> with WidgetsBindingObserver {
  final ClipboardSync _sync = ClipboardSync();
  StreamSubscription<String>? _subscription;
  int? _lastStamp;

  /// Last text of the PC, offered for copying by hand when the automatic sync is off.
  String? _waiting;

  SystemBridge get _system => ref.read(systemBridgeProvider);

  bool get _isAutomatic =>
      ref.read(settingsProvider).clipboardSync &&
      (widget.session.hostInfo.value?.clipboardEnabled ?? true);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _attach();
    // What was copied before the session stays private; only new copies travel.
    unawaited(_system.clipboardStamp().then((stamp) => _lastStamp = stamp));
  }

  @override
  void didUpdateWidget(ClipboardLink oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) _attach();
  }

  void _attach() {
    unawaited(_subscription?.cancel());
    _subscription = widget.session.clipboard.listen(_onRemote);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_onResumed());
  }

  /// The session goes on below the lock screen, but nothing may leave the phone from there.
  bool get _maySend =>
      mounted && _isAutomatic && isAppResumed && ref.read(lockProvider) == LockPhase.unlocked;

  Future<void> _onResumed() async {
    // The window gets the focus, and with it the right to read, a moment after resuming.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!_maySend) return;
    final stamp = await _system.clipboardStamp();
    if (stamp == null || stamp == _lastStamp) return;
    _lastStamp = stamp;
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (_maySend && _sync.shouldSend(text)) widget.session.send(ClipboardText(text!));
  }

  Future<void> _onRemote(String text) async {
    if (!mounted) return;
    if (!_isAutomatic) {
      _offer(text);
      return;
    }
    if (_sync.shouldApply(text)) await _copy(text);
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    // Our own copy must not look like a new one the next time.
    _lastStamp = await _system.clipboardStamp();
  }

  void _offer(String text) {
    _waiting = text;
    final l10n = context.l10n;
    showMessage(
      context,
      l10n.clipboardOffer,
      action: SnackBarAction(
        label: l10n.copy,
        onPressed: () {
          final waiting = _waiting;
          if (waiting != null) unawaited(_copy(waiting));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // What was copied before the app locked follows once the user has unlocked it.
    ref.listen(lockProvider, (_, phase) {
      if (phase == LockPhase.unlocked) unawaited(_onResumed());
    });
    return widget.child;
  }
}
