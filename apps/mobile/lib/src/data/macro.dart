import 'package:ard_protocol/ard_protocol.dart';

/// Symbols a macro can have. Stored by name, so the order may change.
enum MacroIcon {
  bolt,
  next,
  previous,
  play,
  desktop,
  lock,
  screenshot,
  keyboard,
  text,
  folder,
  web,
  volume,
  video,
  mail,
  code,
  star,
}

/// Accent of a macro's tile; the theme decides the actual colour.
enum MacroColor { teal, orange, blue, violet, green, slate }

/// A named list of steps that runs with one tap (FR-42).
class Macro {
  const Macro({
    required this.id,
    required this.hostId,
    required this.name,
    required this.steps,
    this.icon = MacroIcon.bolt,
    this.color = MacroColor.teal,
    this.position = 0,
  });

  /// Decodes the backed-up form. Unknown icons and colours of a newer version fall back
  /// instead of losing the macro; unknown steps throw, because skipping one changes what
  /// the macro does.
  factory Macro.fromData({
    required String hostId,
    required String id,
    required Map<String, Object?> data,
  }) {
    final json = JsonReader(data);
    return Macro(
      id: id,
      hostId: hostId,
      name: json.string('name', max: maxNameLength),
      steps: decodeMacroSteps(json, 'steps'),
      icon: MacroIcon.values.where((i) => i.name == data['icon']).firstOrNull ?? MacroIcon.bolt,
      color: MacroColor.values.where((c) => c.name == data['color']).firstOrNull ?? MacroColor.teal,
      position: json.integerOrNull('position', min: 0) ?? 0,
    );
  }

  static const int maxNameLength = 40;

  final String id;
  final String hostId;
  final String name;
  final List<MacroStep> steps;
  final MacroIcon icon;
  final MacroColor color;
  final int position;

  Map<String, Object?> toData() => {
    'name': name,
    'icon': icon.name,
    'color': color.name,
    'position': position,
    'steps': [for (final step in steps) step.toJson()],
  };

  Macro copyWith({
    String? name,
    List<MacroStep>? steps,
    MacroIcon? icon,
    MacroColor? color,
    int? position,
  }) => Macro(
    id: id,
    hostId: hostId,
    name: name ?? this.name,
    steps: steps ?? this.steps,
    icon: icon ?? this.icon,
    color: color ?? this.color,
    position: position ?? this.position,
  );
}
