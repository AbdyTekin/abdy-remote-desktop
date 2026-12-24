import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';

/// A text setting that is saved on purpose: a half-typed server address must not end the
/// connection.
class EditRow extends StatefulWidget {
  const EditRow({
    required this.label,
    required this.helper,
    required this.value,
    required this.validate,
    required this.onSaved,
    this.hint,
    super.key,
  });

  final String label;
  final String helper;
  final String? hint;
  final String value;

  /// Returns the problem, or null when the text can be saved.
  final String? Function(String text) validate;
  final ValueChanged<String> onSaved;

  @override
  State<EditRow> createState() => _EditRowState();
}

class _EditRowState extends State<EditRow> {
  late final TextEditingController _controller = TextEditingController(text: widget.value);
  String? _error;

  @override
  void didUpdateWidget(EditRow old) {
    super.didUpdateWidget(old);
    // The saved form can differ from what was typed, for example with "https://" added.
    if (old.value != widget.value) _controller.text = widget.value;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final text = _controller.text.trim();
    final error = widget.validate(text);
    setState(() => _error = error);
    if (error == null) widget.onSaved(text);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 140,
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              widget.label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        ),
        Expanded(
          child: Semantics(
            label: widget.label,
            child: TextField(
              controller: _controller,
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _save(),
              style: Theme.of(context).textTheme.bodyMedium,
              decoration: InputDecoration(
                isDense: true,
                hintText: widget.hint,
                helperText: widget.helper,
                errorText: _error,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: FilledButton(
            onPressed: _controller.text.trim() == widget.value ? null : _save,
            child: Text(L10n.of(context).save),
          ),
        ),
      ],
    ),
  );
}
