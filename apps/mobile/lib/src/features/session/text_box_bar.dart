import 'package:ard_protocol/ard_protocol.dart' show RemoteKey;
import 'package:material_ui/material_ui.dart';

import '../../app/texts.dart';
import 'session_colors.dart';
import 'session_desk.dart';

/// Optional way of typing: write the text first, check it, then send it (FR-22).
class TextBoxBar extends StatefulWidget {
  const TextBoxBar({required this.desk, super.key});

  final SessionDesk desk;

  @override
  State<TextBoxBar> createState() => _TextBoxBarState();
}

class _TextBoxBarState extends State<TextBoxBar> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    if (_text.text.isEmpty) {
      widget.desk.input.press([RemoteKey.enter]);
    } else {
      widget.desk.input.sendText(_text.text);
      _text.clear();
    }
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: SessionColors.background,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _text,
              autofocus: true,
              maxLines: 2,
              minLines: 1,
              enableIMEPersonalizedLearning: false,
              decoration: InputDecoration(
                hintText: context.l10n.textBoxHint,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 4),
          ListenableBuilder(
            listenable: _text,
            builder: (context, _) => IconButton(
              tooltip: _text.text.isEmpty ? 'Enter' : context.l10n.send,
              color: SessionColors.accent,
              onPressed: _send,
              icon: Icon(_text.text.isEmpty ? Icons.keyboard_return : Icons.send),
            ),
          ),
          IconButton(
            tooltip: context.l10n.close,
            color: SessionColors.soft,
            onPressed: () => widget.desk.isKeyboardOpen = false,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    ),
  );
}
