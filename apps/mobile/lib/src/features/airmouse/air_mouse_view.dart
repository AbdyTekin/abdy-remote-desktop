import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart' show MouseButton;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../app/theme.dart';
import '../../platform/motion_source.dart';
import '../../session/air_mouse_filter.dart';
import '../../session/session_input.dart';
import '../session/full_screen.dart';
import '../session/remote_screen.dart';
import '../session/session_colors.dart';
import '../session/session_desk.dart';

/// The phone as a remote control (FR-30): hold the round button and turn the hand.
class AirMouseView extends ConsumerStatefulWidget {
  const AirMouseView({required this.desk, required this.onClose, super.key});

  final SessionDesk desk;
  final VoidCallback onClose;

  @override
  ConsumerState<AirMouseView> createState() => _AirMouseViewState();
}

class _AirMouseViewState extends ConsumerState<AirMouseView> {
  final AirMouseFilter _filter = AirMouseFilter();
  StreamSubscription<RotationSample>? _samples;
  bool _hasSensor = true;

  @override
  void initState() {
    super.initState();
    // Pointing with a phone held sideways would swap the axes.
    unawaited(
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp])
          .then((_) => FullScreen.apply()),
    );
    _samples = ref
        .read(motionSourceProvider)
        .rotations
        .listen(
          _onSample,
          onError: (Object _) {
            if (mounted) setState(() => _hasSensor = false);
          },
        );
  }

  @override
  void dispose() {
    unawaited(_samples?.cancel());
    unawaited(SystemChrome.setPreferredOrientations(const []).then((_) => FullScreen.apply()));
    super.dispose();
  }

  void _onSample(RotationSample sample) {
    _filter.sensitivity = ref.read(settingsProvider).airMouseSensitivity;
    final delta = _filter.add(x: sample.x, z: sample.z, micros: sample.micros);
    if (delta == Offset.zero) return;
    final content = widget.desk.contentSize();
    // The filter works in widths of what is shown; the same turn has to feel equal in both
    // directions.
    final width = widget.desk.region.width;
    widget.desk.session.moveCursorBy(
      Offset(delta.dx * width, delta.dy * width * content.width / content.height),
    );
  }

  void _hold(bool held) {
    if (held == _filter.isHeld) return;
    setState(() => held ? _filter.press() : _filter.release());
    if (held) widget.desk.feel(HapticCue.key);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final content = widget.desk.shownSize();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final pictureHeight = (width * content.height / content.width).clamp(
          0.0,
          constraints.maxHeight * 0.36,
        );
        widget.desk.viewport.layout(
          view: Size(width, pictureHeight),
          content: widget.desk.contentSize(),
        );
        return SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: pictureHeight,
                child: RemoteScreen(desk: widget.desk),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
                child: Row(
                  children: [
                    Expanded(child: Text(l10n.airMouseTitle, style: theme.textTheme.titleLarge)),
                    IconButton(
                      tooltip: l10n.close,
                      onPressed: widget.onClose,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              if (_hasSensor)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                  child: Row(
                    children: [
                      Text(l10n.sensitivity, style: theme.textTheme.bodyMedium),
                      Expanded(
                        child: Slider(
                          min: 0.4,
                          max: 2.5,
                          value: settings.airMouseSensitivity,
                          semanticFormatterCallback: (value) => formatFactor(l10n, value),
                          onChanged: (value) => ref
                              .read(settingsProvider.notifier)
                              .change((s) => s.copyWith(airMouseSensitivity: value)),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _hasSensor
                                  ? _HoldButton(isHeld: _filter.isHeld, onHold: _hold)
                                  : _NoSensor(text: l10n.airMouseNoSensor),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 88,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: _MouseButton(
                                      label: l10n.leftClick,
                                      onDown: () => _press(MouseButton.left, down: true),
                                      onUp: () => _press(MouseButton.left, down: false),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    flex: 2,
                                    child: _MouseButton(
                                      label: l10n.rightClick,
                                      onDown: () => _press(MouseButton.right, down: true),
                                      onUp: () => _press(MouseButton.right, down: false),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _ScrollStrip(desk: widget.desk),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Press and release are separate, so holding the button drags.
  void _press(MouseButton button, {required bool down}) {
    if (down) {
      widget.desk.feel(button == MouseButton.left ? HapticCue.click : HapticCue.rightClick);
    }
    widget.desk.session.button(button, down: down);
  }
}

class _HoldButton extends StatelessWidget {
  const _HoldButton({required this.isHeld, required this.onHold});

  final bool isHeld;
  final ValueChanged<bool> onHold;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      button: true,
      label: l10n.airMouseHold,
      excludeSemantics: true,
      child: Listener(
        onPointerDown: (_) => onHold(true),
        onPointerUp: (_) => onHold(false),
        onPointerCancel: (_) => onHold(false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: isHeld ? SessionColors.accent : SessionColors.surface,
            borderRadius: BorderRadius.circular(isHeld ? 48 : Corners.card),
          ),
          child: Center(
            // Shrinks for the moment before the phone turns upright, and in split screen.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: 260,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.screen_rotation_alt_outlined,
                      size: 44,
                      color: isHeld ? SessionColors.onAccent : SessionColors.accent,
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        isHeld ? l10n.airMouseMoving : l10n.airMouseHold,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: isHeld ? SessionColors.onAccent : SessionColors.text),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NoSensor extends StatelessWidget {
  const _NoSensor({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}

class _MouseButton extends StatefulWidget {
  const _MouseButton({required this.label, required this.onDown, required this.onUp});

  final String label;
  final VoidCallback onDown;
  final VoidCallback onUp;

  @override
  State<_MouseButton> createState() => _MouseButtonState();
}

class _MouseButtonState extends State<_MouseButton> {
  bool _isDown = false;

  void _set(bool down) {
    if (down == _isDown) return;
    setState(() => _isDown = down);
    down ? widget.onDown() : widget.onUp();
  }

  @override
  void dispose() {
    if (_isDown) widget.onUp();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    excludeSemantics: true,
    onTap: () {
      widget.onDown();
      widget.onUp();
    },
    child: Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: _isDown ? SessionColors.accent : SessionColors.raised,
          borderRadius: BorderRadius.circular(Corners.tile),
        ),
        child: Text(
          widget.label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(color: _isDown ? SessionColors.onAccent : SessionColors.text),
        ),
      ),
    ),
  );
}

/// Scrolls with the thumb while the other fingers hold the phone.
class _ScrollStrip extends StatelessWidget {
  const _ScrollStrip({required this.desk});

  final SessionDesk desk;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.scrollStrip,
    onScrollUp: () => desk.input.scrollBy(const Offset(0, -108)),
    onScrollDown: () => desk.input.scrollBy(const Offset(0, 108)),
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerMove: (event) => desk.input.scrollBy(Offset(0, event.delta.dy)),
      child: Container(
        width: 64,
        decoration: BoxDecoration(
          color: SessionColors.surface,
          borderRadius: BorderRadius.circular(Corners.card),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Padding(
              padding: EdgeInsets.only(top: 14),
              child: Icon(Icons.keyboard_arrow_up, color: SessionColors.soft),
            ),
            Icon(Icons.unfold_more, color: SessionColors.soft),
            Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Icon(Icons.keyboard_arrow_down, color: SessionColors.soft),
            ),
          ],
        ),
      ),
    ),
  );
}
