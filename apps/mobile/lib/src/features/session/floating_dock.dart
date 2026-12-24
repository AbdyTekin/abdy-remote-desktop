import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/texts.dart';
import '../../data/app_settings.dart' show ToolSide;
import '../../session/session_layout.dart';
import 'session_colors.dart';
import 'session_desk.dart';
import 'session_tools.dart';

/// The floating control of landscape sessions (FR-20).
///
/// It lives in the empty gutter beside the picture. A tap on its handle opens or closes the
/// tools, a drag moves it, and letting go snaps it to the nearer side. Without a gutter it
/// shrinks to a translucent handle that covers as little as possible.
class FloatingDock extends StatefulWidget {
  const FloatingDock({
    required this.desk,
    required this.layout,
    required this.size,
    required this.side,
    required this.onSide,
    required this.onTool,
    super.key,
  });

  static const double handleSize = 48;

  final SessionDesk desk;
  final SessionLayout layout;
  final Size size;
  final ToolSide side;
  final ValueChanged<ToolSide> onSide;
  final ToolHandler onTool;

  @override
  State<FloatingDock> createState() => _FloatingDockState();
}

class _FloatingDockState extends State<FloatingDock> {
  /// Vertical centre of the closed handle, as a share of the height.
  double _y = 0.5;
  Offset? _dragCentre;

  /// All tools fit on the screen at once when the gutter has room for two beside each other.
  static const double _twoColumns = 114;

  Rect? get _gutter => widget.side == ToolSide.left ? widget.layout.left : widget.layout.right;

  bool get _isOpen => widget.desk.isDockOpen;

  void _onDragStart(DragStartDetails details) => setState(() {
    _dragCentre = _local(details.globalPosition);
  });

  void _onDragUpdate(DragUpdateDetails details) => setState(() {
    _dragCentre = _local(details.globalPosition);
  });

  Offset _local(Offset global) {
    final box = context.findAncestorRenderObjectOfType<RenderStack>()!;
    return box.globalToLocal(global);
  }

  void _onDragEnd() {
    final centre = _dragCentre;
    if (centre == null) return;
    final side = centre.dx < widget.size.width / 2 ? ToolSide.left : ToolSide.right;
    setState(() {
      _y = (centre.dy / widget.size.height).clamp(0.0, 1.0);
      _dragCentre = null;
    });
    if (side != widget.side) widget.onSide(side);
  }

  @override
  Widget build(BuildContext context) {
    final gutter = _gutter;
    final height = widget.size.height;
    final width = gutter == null
        ? 60.0
        : gutter.width >= _twoColumns
        ? _twoColumns
        : (gutter.width - 8).clamp(FloatingDock.handleSize, 84.0);
    final isLeft = widget.side == ToolSide.left;
    final edge = gutter == null
        ? (isLeft ? 0.0 : widget.size.width - (_isOpen ? width : FloatingDock.handleSize))
        : null;

    final drag = _dragCentre;
    final double left;
    final double top;
    final double shownWidth = _isOpen ? width : FloatingDock.handleSize;
    if (drag != null) {
      left = (drag.dx - shownWidth / 2).clamp(0, widget.size.width - shownWidth);
      top = _isOpen ? 0 : (drag.dy - FloatingDock.handleSize / 2).clamp(0, height - 48);
    } else {
      left = edge ?? gutter!.center.dx - shownWidth / 2;
      top = _isOpen ? 0 : (_y * height - 24).clamp(8.0, height - 56);
    }

    return AnimatedPositioned(
      duration: drag != null ? Duration.zero : const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      left: left,
      top: top,
      width: shownWidth,
      height: _isOpen ? height : FloatingDock.handleSize,
      child: Center(
        child: _isOpen
            // Laid out in its final size from the start and uncovered by the animation.
            ? ClipRect(
                child: OverflowBox(
                  maxHeight: height,
                  child: Center(
                    child: _OpenDock(
                      desk: widget.desk,
                      onTool: widget.onTool,
                      handle: _handle(isOverPicture: gutter == null),
                      isOverPicture: gutter == null,
                      columns: width >= _twoColumns ? 2 : 1,
                      isLow: height < 200,
                    ),
                  ),
                ),
              )
            : _handle(isOverPicture: gutter == null),
      ),
    );
  }

  Widget _handle({required bool isOverPicture}) => Semantics(
    button: true,
    label: _isOpen ? context.l10n.closeTools : context.l10n.openTools,
    child: GestureDetector(
      key: const ValueKey('dockHandle'),
      behavior: HitTestBehavior.opaque,
      onTap: () => widget.desk.isDockOpen = !_isOpen,
      onPanStart: _onDragStart,
      onPanUpdate: _onDragUpdate,
      onPanEnd: (_) => _onDragEnd(),
      onPanCancel: _onDragEnd,
      child: SizedBox(
        width: FloatingDock.handleSize,
        height: FloatingDock.handleSize,
        child: Center(
          child: _isOpen
              ? Container(
                  width: 26,
                  height: 4,
                  decoration: BoxDecoration(
                    color: SessionColors.soft.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                )
              : Opacity(
                  opacity: isOverPicture ? 0.62 : 1,
                  child: Container(
                    width: isOverPicture ? 34 : 48,
                    height: isOverPicture ? 34 : 48,
                    decoration: const BoxDecoration(
                      color: SessionColors.accent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.apps, size: 22, color: SessionColors.onAccent),
                  ),
                ),
        ),
      ),
    ),
  );
}

class _OpenDock extends StatelessWidget {
  const _OpenDock({
    required this.desk,
    required this.onTool,
    required this.handle,
    required this.isOverPicture,
    required this.columns,
    required this.isLow,
  });

  final SessionDesk desk;
  final ToolHandler onTool;
  final Widget handle;
  final bool isOverPicture;
  final int columns;

  /// True in split screen, where not even two rows fit.
  final bool isLow;

  @override
  Widget build(BuildContext context) {
    // Ending the session must never need scrolling, if there is any room for it.
    final tools = toolsOf(desk);
    if (!isLow) tools.remove(SessionTool.end);
    return Container(
      decoration: BoxDecoration(
        color: SessionColors.surface.withValues(alpha: isOverPicture ? 0.92 : 1),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          handle,
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < tools.length; i += columns)
                    Row(
                      children: [
                        for (final tool in tools.skip(i).take(columns))
                          Expanded(
                            child: ToolButton(tool: tool, desk: desk, onTap: onTool),
                          ),
                        if (tools.length - i < columns) const Spacer(),
                      ],
                    ),
                ],
              ),
            ),
          ),
          if (!isLow) ToolButton(tool: SessionTool.end, desk: desk, onTap: onTool),
        ],
      ),
    );
  }
}
