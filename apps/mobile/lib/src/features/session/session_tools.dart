import 'package:material_ui/material_ui.dart';

import '../../app/texts.dart';
import '../../app/theme.dart';
import '../../session/gesture_engine.dart';
import 'session_colors.dart';
import 'session_desk.dart';

enum SessionTool { keyboard, mode, region, monitor, airMouse, voice, panel, more, end }

typedef ToolHandler = void Function(SessionTool tool);

IconData toolIcon(SessionTool tool, PointerMode mode) => switch (tool) {
  SessionTool.keyboard => Icons.keyboard_outlined,
  SessionTool.mode =>
    mode == PointerMode.trackpad ? Icons.mouse_outlined : Icons.touch_app_outlined,
  SessionTool.region => Icons.crop_free,
  SessionTool.monitor => Icons.monitor,
  SessionTool.airMouse => Icons.screen_rotation_alt_outlined,
  SessionTool.voice => Icons.mic_none,
  SessionTool.panel => Icons.speed,
  SessionTool.more => Icons.more_horiz,
  SessionTool.end => Icons.close,
};

String modeName(L10n l10n, PointerMode mode) =>
    mode == PointerMode.trackpad ? l10n.modeTrackpad : l10n.modeTouch;

/// Tools that make sense now: with one monitor there is nothing to switch.
List<SessionTool> toolsOf(SessionDesk desk) => [
  for (final tool in SessionTool.values)
    if (tool != SessionTool.monitor || desk.monitors.length > 1) tool,
];

bool isToolActive(SessionTool tool, SessionDesk desk) => switch (tool) {
  SessionTool.keyboard => desk.isKeyboardOpen,
  SessionTool.region => desk.isFocused || desk.isChoosingRegion,
  _ => false,
};

/// Caption with the current state, for example which monitor is shown.
String toolCaption(L10n l10n, SessionTool tool, SessionDesk desk) => switch (tool) {
  SessionTool.monitor => l10n.toolMonitor(desk.monitorIndex + 1, desk.monitors.length),
  _ => toolLabel(l10n, tool, desk.mode),
};

/// Short caption under the icon.
String toolLabel(L10n l10n, SessionTool tool, PointerMode mode) => switch (tool) {
  SessionTool.keyboard => l10n.toolKeyboard,
  SessionTool.mode => modeName(l10n, mode),
  SessionTool.region => l10n.toolRegion,
  SessionTool.monitor => l10n.monitor,
  SessionTool.airMouse => l10n.toolAirMouse,
  SessionTool.voice => l10n.toolVoice,
  SessionTool.panel => l10n.panel,
  SessionTool.more => l10n.toolMore,
  SessionTool.end => l10n.toolEnd,
};

/// One tool with its caption. Icons alone were one of the things that made the reference
/// app hard to learn (U9 in the analysis).
class ToolButton extends StatelessWidget {
  const ToolButton({required this.tool, required this.desk, required this.onTap, super.key});

  final SessionTool tool;
  final SessionDesk desk;
  final ToolHandler onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = toolCaption(l10n, tool, desk);
    final isActive = isToolActive(tool, desk);
    final color = isActive
        ? SessionColors.onAccent
        : tool == SessionTool.end
        ? SessionColors.warm
        : SessionColors.text;
    return Semantics(
      button: true,
      toggled: tool == SessionTool.keyboard || tool == SessionTool.region ? isActive : null,
      label: tool == SessionTool.mode ? l10n.modeButton(label) : label,
      excludeSemantics: true,
      onTap: () => onTap(tool),
      child: Material(
        color: isActive ? SessionColors.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(Corners.key),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onTap(tool),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(toolIcon(tool, desk.mode), size: 22, color: color),
                const SizedBox(height: 2),
                // Keeps neighbouring captions apart; a long one gets smaller, not cut off.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      // The caption has to fit under the icon; the screen reader has the text.
                      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15),
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.1,
                        color: isActive || tool == SessionTool.end ? color : SessionColors.soft,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The tools that change what is shown, as a row between picture and trackpad. Portrait has
/// no room for them among the others.
class ViewTools extends StatelessWidget {
  const ViewTools({required this.desk, required this.onTool, super.key});

  static const double height = 48;

  final SessionDesk desk;
  final ToolHandler onTool;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SizedBox(
      height: height,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          for (final tool in toolsOf(desk))
            if (tool == SessionTool.region || tool == SessionTool.monitor)
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: TextButton.icon(
                    onPressed: () => onTool(tool),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: isToolActive(tool, desk)
                          ? SessionColors.accent
                          : SessionColors.text,
                    ),
                    icon: Icon(toolIcon(tool, desk.mode), size: 20),
                    label: Text(
                      tool == SessionTool.region && desk.isFocused
                          ? l10n.toolRegionOff
                          : toolCaption(l10n, tool, desk),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
