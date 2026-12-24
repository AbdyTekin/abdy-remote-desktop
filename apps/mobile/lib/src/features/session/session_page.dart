import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart' show SessionMode;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../app/theme.dart';
import '../../data/app_settings.dart';
import '../../data/host_repository.dart';
import '../../platform/system_bridge.dart';
import '../../session/gesture_engine.dart';
import '../../session/remote_session.dart';
import '../../session/session_manager.dart';
import '../../session/session_status.dart';
import '../../widgets/common.dart';
import '../airmouse/air_mouse_view.dart';
import '../clipboard/clipboard_actions.dart';
import '../panel/panel_page.dart';
import '../voice/voice_sheet.dart';
import 'connecting_view.dart';
import 'gesture_guide.dart';
import 'remote_keyboard.dart';
import 'session_colors.dart';
import 'session_desk.dart';
import 'session_menu.dart';
import 'session_tools.dart';
import 'session_view.dart';

/// The remote desktop: connects, shows it and ends the session when the page is left.
class SessionPage extends ConsumerStatefulWidget {
  const SessionPage({required this.hostId, this.startWithAirMouse = false, super.key});

  final String hostId;
  final bool startWithAirMouse;

  @override
  ConsumerState<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends ConsumerState<SessionPage> with WidgetsBindingObserver {
  static const Duration _backWindow = Duration(milliseconds: 2500);

  late final SessionLease _lease = ref
      .read(sessionManagerProvider)
      .acquire(widget.hostId, SessionMode.screen);
  late final SystemBridge _system = ref.read(systemBridgeProvider);
  late bool _isAirMouse = widget.startWithAirMouse;
  SessionDesk? _desk;
  RemoteSession? _followed;
  StreamSubscription<String>? _notices;
  DateTime? _lastBack;
  SessionStatus _status = const SessionStatus(SessionPhase.reachingServer);

  /// True once this page has shown a picture, so that a reconnect keeps the layout.
  bool _wasLive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lease.current.addListener(_onSession);
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
    unawaited(_system.keepScreenOn(enabled: true));
    _onSession();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lease.current.removeListener(_onSession);
    _followed?.status.removeListener(_onStatus);
    unawaited(_notices?.cancel());
    _lease.release();
    _desk?.dispose();
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    unawaited(_system.keepScreenOn(enabled: false));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // Android ends the connection of an app that is away for long. Coming back should show
    // the desktop and not an error about something the user didn't do.
    if (_status.problem == SessionProblem.connectionLost) _lease.retry();
  }

  void _onSession() {
    final session = _lease.current.value;
    if (session == null || identical(session, _followed)) return;
    _followed?.status.removeListener(_onStatus);
    unawaited(_notices?.cancel());
    _followed = session;
    session.status.addListener(_onStatus);
    _notices = session.notices.listen(_onNotice);
    final desk = _desk;
    if (desk == null) {
      _desk = SessionDesk(session: session, settings: ref.read(settingsProvider));
    } else {
      desk.session = session;
    }
    _onStatus();
  }

  void _onStatus() {
    if (!mounted) return;
    final next = _followed!.status.value;
    final becameLive = next.isLive && !_wasLive;
    setState(() {
      _status = next;
      if (next.isLive) _wasLive = true;
    });
    if (becameLive) _showGuideOnce();
  }

  void _showGuideOnce() {
    if (ref.read(settingsProvider).gestureGuideSeen || _isAirMouse) return;
    ref.read(settingsProvider.notifier).change((s) => s.copyWith(gestureGuideSeen: true));
    unawaited(_sheet((_) => const GestureGuideSheet()));
  }

  void _onNotice(String code) {
    if (!mounted) return;
    final l10n = context.l10n;
    final text = switch (code) {
      'input_blocked' => l10n.noticeInputBlocked,
      'locked' => l10n.noticeLocked,
      'unlocked' => l10n.noticeUnlocked,
      _ => null,
    };
    if (text != null) showMessage(context, text);
  }

  /// First what is open on top, then a second press ends the session. A dialog would be one
  /// more thing to aim at.
  void _onBack() {
    final desk = _desk;
    if (_isAirMouse && !widget.startWithAirMouse) {
      setState(() => _isAirMouse = false);
      return;
    }
    if (desk != null && desk.isKeyboardOpen) {
      desk.isKeyboardOpen = false;
      return;
    }
    final now = DateTime.now();
    final last = _lastBack;
    if (_status.isEnded || !_wasLive || (last != null && now.difference(last) < _backWindow)) {
      _leave();
      return;
    }
    _lastBack = now;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: _backWindow,
          content: Text(context.l10n.backAgainToEnd, textAlign: TextAlign.center),
          width: 320,
        ),
      );
  }

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  Future<void> _sheet(WidgetBuilder builder) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (context) => Theme(
      data: mobileTheme(Brightness.dark),
      child: Builder(builder: builder),
    ),
  );

  void _onTool(SessionTool tool) {
    final desk = _desk!;
    switch (tool) {
      case SessionTool.keyboard:
        desk.isKeyboardOpen = !desk.isKeyboardOpen;
      case SessionTool.mode:
        final next = desk.mode == PointerMode.trackpad ? PointerMode.touch : PointerMode.trackpad;
        ref.read(settingsProvider.notifier).change((s) => s.copyWith(pointerMode: next));
        announce(context, context.l10n.modeChanged(modeName(context.l10n, next)));
      case SessionTool.airMouse:
        desk.isKeyboardOpen = false;
        setState(() => _isAirMouse = true);
      case SessionTool.voice:
        desk.isKeyboardOpen = false;
        unawaited(_sheet((_) => VoiceSheet(input: desk.input)));
      case SessionTool.panel:
        desk.isKeyboardOpen = false;
        unawaited(
          _sheet(
            (_) => FractionallySizedBox(
              heightFactor: 0.92,
              child: PanelContent(hostId: widget.hostId, isInSession: true),
            ),
          ),
        );
      case SessionTool.more:
        desk.isKeyboardOpen = false;
        unawaited(_sheet((_) => SessionMenu(desk: desk)));
      case SessionTool.end:
        _leave();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AppSettings>(settingsProvider, (_, next) => _desk?.applySettings(next));
    final host = ref.watch(hostProvider(widget.hostId));
    final name = host?.displayName ?? context.l10n.computer;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Theme(
        data: mobileTheme(Brightness.dark),
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: SessionColors.background,
            // The layout deals with the keyboard itself; see SessionView.
            resizeToAvoidBottomInset: false,
            body: AnimatedSwitcher(duration: const Duration(milliseconds: 260), child: _body(name)),
          ),
        ),
      ),
    );
  }

  Widget _body(String name) {
    final problem = _status.problem;
    if (problem != null) {
      return SessionProblemView(
        key: const ValueKey('problem'),
        problem: problem,
        onRetry: _lease.retry,
        onClose: _leave,
      );
    }
    final desk = _desk;
    final isConnecting =
        desk == null || !(_status.isLive || _status.phase == SessionPhase.reconnecting);
    if (isConnecting) {
      return ConnectingView(
        key: const ValueKey('connecting'),
        hostName: name,
        phase: _status.phase,
        onCancel: _leave,
      );
    }
    final session = desk.session;
    return ClipboardLink(
      key: ValueKey(session.id),
      session: session,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_isAirMouse)
            AirMouseView(
              desk: desk,
              onClose: () =>
                  widget.startWithAirMouse ? _leave() : setState(() => _isAirMouse = false),
            )
          else
            RemoteKeyboard(
              desk: desk,
              child: SessionView(desk: desk, onTool: _onTool),
            ),
          if (_status.phase == SessionPhase.reconnecting) ReconnectingOverlay(onEnd: _leave),
        ],
      ),
    );
  }
}
