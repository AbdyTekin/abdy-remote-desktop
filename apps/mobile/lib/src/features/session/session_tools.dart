import 'package:material_ui/material_ui.dart';

import '../../app/texts.dart';
import '../../app/theme.dart';
import '../../session/gesture_engine.dart';
import 'session_colors.dart';

enum SessionTool { keyboard, mode, airMouse, voice, panel, more, end }

typedef ToolHandler = void Function(SessionTool tool);

IconData toolIcon(SessionTool tool, PointerMode mode) => switch (tool) {
  SessionTool.keyboard => Icons.keyboard_outlined,
  SessionTool.mode =>
    mode == PointerMode.trackpad ? Icons.mouse_outlined : Icons.touch_app_outlined,
  SessionTool.airMouse => Icons.screen_rotation_alt_outlined,
  SessionTool.voice => Icons.mic_none,
  SessionTool.panel => Icons.speed,
  SessionTool.more => Icons.more_horiz,
  SessionTool.end => Icons.close,
};

String modeName(L10n l10n, PointerMode mode) =>
    mode == PointerMode.trackpad ? l10n.modeTrackpad : l10n.modeTouch;

/// Short caption under the icon.
String toolLabel(L10n l10n, SessionTool tool, PointerMode mode) => switch (tool) {
  SessionTool.keyboard => l10n.toolKeyboard,
  SessionTool.mode => modeName(l10n, mode),
  SessionTool.airMouse => l10n.toolAirMouse,
  SessionTool.voice => l10n.toolVoice,
  SessionTool.panel => l10n.panel,
  SessionTool.more => l10n.toolMore,
  SessionTool.end => l10n.toolEnd,
};

/// One tool with its caption. Icons alone were one of the things that made the reference
/// app hard to learn (U9 in the analysis).
class ToolButton extends StatelessWidget {
  const ToolButton({
    required this.tool,
    required this.mode,
    required this.onTap,
    this.isActive = false,
    super.key,
  });

  final SessionTool tool;
  final PointerMode mode;
  final ToolHandler onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = toolLabel(l10n, tool, mode);
    final color = isActive
        ? SessionColors.onAccent
        : tool == SessionTool.end
        ? SessionColors.warm
        : SessionColors.text;
    return Semantics(
      button: true,
      toggled: tool == SessionTool.keyboard ? isActive : null,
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
                Icon(toolIcon(tool, mode), size: 22, color: color),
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
