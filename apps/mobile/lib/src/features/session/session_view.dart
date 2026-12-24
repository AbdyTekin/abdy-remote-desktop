import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/texts.dart';
import '../../app/theme.dart';
import '../../data/app_settings.dart';
import '../../session/gesture_engine.dart';
import '../../session/session_layout.dart';
import 'floating_dock.dart';
import 'remote_screen.dart';
import 'session_colors.dart';
import 'session_desk.dart';
import 'session_tools.dart';
import 'shortcut_keys.dart';
import 'stall_hint.dart';
import 'statistics_overlay.dart';
import 'text_box_bar.dart';

/// Arranges picture and controls (FR-20). In landscape the controls live beside the
/// picture, in portrait below it; nothing covers the remote desktop.
class SessionView extends ConsumerWidget {
  const SessionView({required this.desk, required this.onTool, super.key});

  final SessionDesk desk;
  final ToolHandler onTool;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListenableBuilder(
    // The size of the monitor arrives with the first messages and changes with the monitor.
    listenable: Listenable.merge([desk, desk.session.hostInfo, desk.session.video?.size]),
    builder: (context, _) => LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth > constraints.maxHeight
          ? _Landscape(desk: desk, onTool: onTool, size: constraints.biggest)
          : _Portrait(desk: desk, onTool: onTool, size: constraints.biggest),
    ),
  );
}

class _Landscape extends ConsumerWidget {
  const _Landscape({required this.desk, required this.onTool, required this.size});

  final SessionDesk desk;
  final ToolHandler onTool;
  final Size size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final cutout = MediaQuery.viewPaddingOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final useTextBox = settings.textBoxTyping && desk.isKeyboardOpen;
    final layout = SessionLayout.compute(
      size: size,
      content: desk.contentSize(),
      leftInset: cutout.left,
      rightInset: cutout.right,
    );
    final keysGutter = settings.toolSide == ToolSide.left ? layout.right : layout.left;
    final showKeys = keysGutter != null && desk.isDockOpen;
    final showBar = keyboard > 0 && !showKeys && !useTextBox;
    final bottom = keyboard + (showBar ? 56 : 0) + (useTextBox ? 64 : 0);

    // The keyboard takes half of the height. The picture keeps its size and moves with the
    // cursor instead of shrinking until the text can't be read (U7).
    final picture = layout.picture;
    // In split screen the keyboard can leave less than that, or nothing at all.
    final lowest = math.min(picture.top + 80, picture.bottom);
    final visible = Rect.fromLTRB(
      picture.left,
      picture.top,
      picture.right,
      bottom > 0 ? (size.height - bottom).clamp(lowest, picture.bottom) : picture.bottom,
    );
    desk.viewport.layout(
      view: visible.size,
      content: desk.contentSize(),
      baseScale: bottom > 0 ? picture.width / desk.contentSize().width : null,
      keepVisible: bottom > 0 ? desk.session.cursor.position : null,
    );
    // Room for one row of tools, even if the keyboard covers part of it.
    final controlsHeight = math.max(size.height - keyboard, math.min(size.height, 64.0));
    return Stack(
      children: [
        Positioned.fill(
          child: GestureSurface(
            desk: desk,
            pictureOffset: visible.topLeft,
            child: Stack(
              children: [
                Positioned.fromRect(
                  rect: visible,
                  child: RemoteScreen(key: const ValueKey('picture'), desk: desk),
                ),
              ],
            ),
          ),
        ),
        if (showKeys)
          Positioned(
            key: const ValueKey('keys'),
            left: keysGutter.left,
            top: 0,
            width: keysGutter.width,
            height: controlsHeight,
            child: ShortcutKeys(desk: desk, axis: Axis.vertical),
          ),
        FloatingDock(
          key: const ValueKey('dock'),
          desk: desk,
          layout: layout,
          size: Size(size.width, controlsHeight),
          side: settings.toolSide,
          onSide: (side) => ref
              .read(settingsProvider.notifier)
              .change((settings) => settings.copyWith(toolSide: side)),
          onTool: onTool,
        ),
        if (showBar)
          Positioned(
            left: cutout.left,
            right: cutout.right,
            bottom: keyboard,
            child: ColoredBox(
              color: SessionColors.background,
              child: ShortcutKeys(desk: desk, axis: Axis.horizontal),
            ),
          ),
        if (useTextBox)
          Positioned(
            left: 0,
            right: 0,
            bottom: keyboard,
            child: TextBoxBar(desk: desk),
          ),
        Positioned(
          left: visible.left,
          width: visible.width,
          bottom: size.height - visible.bottom + 10,
          child: StallHint(session: desk.session),
        ),
        if (settings.showStatistics)
          Positioned(
            left: visible.left + 8,
            top: visible.top + 8,
            child: StatisticsOverlay(session: desk.session),
          ),
      ],
    );
  }
}

class _Portrait extends ConsumerWidget {
  const _Portrait({required this.desk, required this.onTool, required this.size});

  final SessionDesk desk;
  final ToolHandler onTool;
  final Size size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final padding = MediaQuery.viewPaddingOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final isTouch = desk.mode == PointerMode.touch;
    final useTextBox = settings.textBoxTyping && desk.isKeyboardOpen;
    final content = desk.contentSize();
    final isKeyboardOpen = keyboard > 0;

    const barHeight = 52.0;
    const toolsHeight = 60.0;
    final controls =
        barHeight + (isKeyboardOpen ? 0 : toolsHeight) + 12 + (useTextBox ? 64.0 : 0.0);
    // In split screen the keyboard can be taller than what is left of the app. The controls
    // then slide below it instead of not fitting on the page.
    final bottom = (isKeyboardOpen ? keyboard : padding.bottom)
        .clamp(0.0, math.max(0.0, size.height - padding.top - controls))
        .toDouble();
    final space = math.max(0.0, size.height - padding.top - bottom - controls);
    final fitted = size.width * content.height / content.width;
    // Touch mode needs the picture itself, so it gets all the space there is.
    // In split screen both get their half.
    final minPad = math.min(isKeyboardOpen ? 96.0 : 200.0, space / 2);
    final pictureHeight = isTouch
        ? space
        : math.min(fitted, math.max(space - minPad, math.min(80.0, space)));

    desk.viewport.layout(
      view: Size(size.width, pictureHeight),
      content: content,
      baseScale: pictureHeight < fitted ? size.width / content.width : null,
      keepVisible: isKeyboardOpen ? desk.session.cursor.position : null,
    );
    return Padding(
      padding: EdgeInsets.only(top: padding.top, bottom: bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: pictureHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                GestureSurface(
                  desk: desk,
                  child: RemoteScreen(key: const ValueKey('picture'), desk: desk),
                ),
                Positioned(left: 0, right: 0, bottom: 10, child: StallHint(session: desk.session)),
                if (settings.showStatistics)
                  Positioned(left: 8, top: 8, child: StatisticsOverlay(session: desk.session)),
              ],
            ),
          ),
          if (!isTouch)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: _Trackpad(
                  key: const ValueKey('trackpad'),
                  desk: desk,
                  isSmall: isKeyboardOpen,
                ),
              ),
            ),
          const SizedBox(height: 8),
          ShortcutKeys(key: const ValueKey('keys'), desk: desk, axis: Axis.horizontal),
          if (useTextBox) TextBoxBar(desk: desk),
          if (isKeyboardOpen)
            const SizedBox(height: 4)
          else
            SizedBox(
              height: toolsHeight + 4,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    for (final tool in SessionTool.values)
                      Expanded(
                        child: ToolButton(
                          tool: tool,
                          mode: desk.mode,
                          onTap: onTool,
                          isActive: tool == SessionTool.keyboard && desk.isKeyboardOpen,
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Large surface for one thumb. The dots are at rest where a finger isn't, which makes the
/// area visible without drawing a box around it.
class _Trackpad extends StatelessWidget {
  const _Trackpad({required this.desk, required this.isSmall, super.key});

  final SessionDesk desk;
  final bool isSmall;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      label: l10n.trackpadSurface,
      hint: l10n.trackpadHint,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Corners.card),
        child: ColoredBox(
          color: SessionColors.surface,
          child: GestureSurface(
            desk: desk,
            isDetached: true,
            child: CustomPaint(
              painter: const _DotGrid(),
              child: SizedBox.expand(
                child: isSmall
                    ? null
                    : Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            l10n.trackpadHint,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: SessionColors.soft, fontSize: 13),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DotGrid extends CustomPainter {
  const _DotGrid();

  @override
  void paint(Canvas canvas, Size size) {
    const step = 26.0;
    final paint = Paint()..color = SessionColors.line;
    final startX = (size.width % step) / 2 + step / 2;
    for (var y = step; y < size.height - step / 2; y += step) {
      for (var x = startX; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGrid oldDelegate) => false;
}
