import 'package:ard_protocol/ard_protocol.dart' show QualityMode;
import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../session/gesture_engine.dart' show PointerMode;

enum AppLanguage { system, tr, en }

/// Side of the landscape screen that holds the tools; the keys take the other one.
enum ToolSide { left, right }

/// Everything the user can change, with the defaults of a fresh installation.
class AppSettings {
  const AppSettings({
    this.language = AppLanguage.system,
    this.theme = ThemeMode.system,
    this.haptics = true,
    this.pointerMode = PointerMode.trackpad,
    this.pointerSensitivity = 1,
    this.scrollSensitivity = 1,
    this.airMouseSensitivity = 1,
    this.naturalScroll = true,
    this.lockEnabled = true,
    this.clipboardSync = true,
    this.showStatistics = false,
    this.quality = QualityMode.balanced,
    this.sound = false,
    this.toolSide = ToolSide.right,
    this.textBoxTyping = false,
    this.androidKeyboard = false,
    this.keyboardOpacity = 0.45,
    this.speechLocale = 'tr_TR',
    this.gestureGuideSeen = false,
    this.widgetHostId,
  });

  /// Reads the stored values. Anything missing or unreadable keeps its default, so an old
  /// or damaged entry can't stop the app from starting.
  factory AppSettings.fromMap(Map<String, String> values) {
    const defaults = AppSettings();
    T pick<T extends Enum>(String key, List<T> options, T fallback) =>
        options.where((option) => option.name == values[key]).firstOrNull ?? fallback;
    bool flag(String key, {required bool fallback}) => switch (values[key]) {
      'true' => true,
      'false' => false,
      _ => fallback,
    };
    double factor(String key) =>
        (double.tryParse(values[key] ?? '') ?? 1).clamp(minSensitivity, maxSensitivity);
    return AppSettings(
      language: pick(_language, AppLanguage.values, defaults.language),
      theme: pick(_theme, ThemeMode.values, defaults.theme),
      haptics: flag(_haptics, fallback: defaults.haptics),
      pointerMode: pick(_pointerMode, PointerMode.values, defaults.pointerMode),
      pointerSensitivity: factor(_pointerSensitivity),
      scrollSensitivity: factor(_scrollSensitivity),
      airMouseSensitivity: factor(_airMouseSensitivity),
      naturalScroll: flag(_naturalScroll, fallback: defaults.naturalScroll),
      lockEnabled: flag(_lockEnabled, fallback: defaults.lockEnabled),
      clipboardSync: flag(_clipboardSync, fallback: defaults.clipboardSync),
      showStatistics: flag(_showStatistics, fallback: defaults.showStatistics),
      quality: pick(_quality, QualityMode.values, defaults.quality),
      sound: flag(_sound, fallback: defaults.sound),
      toolSide: pick(_toolSide, ToolSide.values, defaults.toolSide),
      textBoxTyping: flag(_textBoxTyping, fallback: defaults.textBoxTyping),
      androidKeyboard: flag(_androidKeyboard, fallback: defaults.androidKeyboard),
      keyboardOpacity: (double.tryParse(values[_keyboardOpacity] ?? '') ?? defaults.keyboardOpacity)
          .clamp(minKeyboardOpacity, maxKeyboardOpacity),
      speechLocale: values[_speechLocale] ?? defaults.speechLocale,
      gestureGuideSeen: flag(_gestureGuideSeen, fallback: defaults.gestureGuideSeen),
      widgetHostId: values[_widgetHostId],
    );
  }

  static const double minSensitivity = 0.4;
  static const double maxSensitivity = 2.5;
  static const double minKeyboardOpacity = 0.15;
  static const double maxKeyboardOpacity = 0.95;

  static const _language = 'language';
  static const _theme = 'theme';
  static const _haptics = 'haptics';
  static const _pointerMode = 'pointerMode';
  static const _pointerSensitivity = 'pointerSensitivity';
  static const _scrollSensitivity = 'scrollSensitivity';
  static const _airMouseSensitivity = 'airMouseSensitivity';
  static const _naturalScroll = 'naturalScroll';
  static const _lockEnabled = 'lockEnabled';
  static const _clipboardSync = 'clipboardSync';
  static const _showStatistics = 'showStatistics';
  static const _quality = 'quality';
  static const _sound = 'sound';
  static const _toolSide = 'toolSide';
  static const _textBoxTyping = 'textBoxTyping';
  static const _androidKeyboard = 'androidKeyboard';
  static const _keyboardOpacity = 'keyboardOpacity';
  static const _speechLocale = 'speechLocale';
  static const _gestureGuideSeen = 'gestureGuideSeen';
  static const _widgetHostId = 'widgetHostId';

  final AppLanguage language;
  final ThemeMode theme;
  final bool haptics;
  final PointerMode pointerMode;
  final double pointerSensitivity;
  final double scrollSensitivity;
  final double airMouseSensitivity;

  /// The content follows the fingers, as everywhere else on the phone.
  final bool naturalScroll;
  final bool lockEnabled;
  final bool clipboardSync;
  final bool showStatistics;
  final QualityMode quality;
  final bool sound;
  final ToolSide toolSide;
  final bool textBoxTyping;

  /// Types with Android's keyboard instead of the see-through one of the app.
  final bool androidKeyboard;

  /// How dark the keys of the app's own keyboard are.
  final double keyboardOpacity;

  /// The text box is a normal text field, which only Android's keyboard can fill in.
  bool get usesOwnKeyboard => !androidKeyboard && !textBoxTyping;
  final String speechLocale;
  final bool gestureGuideSeen;

  /// PC shown on the home-screen widget; null means the first one.
  final String? widgetHostId;

  Map<String, String?> toMap() => {
    _language: language.name,
    _theme: theme.name,
    _haptics: '$haptics',
    _pointerMode: pointerMode.name,
    _pointerSensitivity: '$pointerSensitivity',
    _scrollSensitivity: '$scrollSensitivity',
    _airMouseSensitivity: '$airMouseSensitivity',
    _naturalScroll: '$naturalScroll',
    _lockEnabled: '$lockEnabled',
    _clipboardSync: '$clipboardSync',
    _showStatistics: '$showStatistics',
    _quality: quality.name,
    _sound: '$sound',
    _toolSide: toolSide.name,
    _textBoxTyping: '$textBoxTyping',
    _androidKeyboard: '$androidKeyboard',
    _keyboardOpacity: '$keyboardOpacity',
    _speechLocale: speechLocale,
    _gestureGuideSeen: '$gestureGuideSeen',
    _widgetHostId: widgetHostId,
  };

  AppSettings copyWith({
    AppLanguage? language,
    ThemeMode? theme,
    bool? haptics,
    PointerMode? pointerMode,
    double? pointerSensitivity,
    double? scrollSensitivity,
    double? airMouseSensitivity,
    bool? naturalScroll,
    bool? lockEnabled,
    bool? clipboardSync,
    bool? showStatistics,
    QualityMode? quality,
    bool? sound,
    ToolSide? toolSide,
    bool? textBoxTyping,
    bool? androidKeyboard,
    double? keyboardOpacity,
    String? speechLocale,
    bool? gestureGuideSeen,
    String? widgetHostId,
  }) => AppSettings(
    language: language ?? this.language,
    theme: theme ?? this.theme,
    haptics: haptics ?? this.haptics,
    pointerMode: pointerMode ?? this.pointerMode,
    pointerSensitivity: pointerSensitivity ?? this.pointerSensitivity,
    scrollSensitivity: scrollSensitivity ?? this.scrollSensitivity,
    airMouseSensitivity: airMouseSensitivity ?? this.airMouseSensitivity,
    naturalScroll: naturalScroll ?? this.naturalScroll,
    lockEnabled: lockEnabled ?? this.lockEnabled,
    clipboardSync: clipboardSync ?? this.clipboardSync,
    showStatistics: showStatistics ?? this.showStatistics,
    quality: quality ?? this.quality,
    sound: sound ?? this.sound,
    toolSide: toolSide ?? this.toolSide,
    textBoxTyping: textBoxTyping ?? this.textBoxTyping,
    androidKeyboard: androidKeyboard ?? this.androidKeyboard,
    keyboardOpacity: keyboardOpacity ?? this.keyboardOpacity,
    speechLocale: speechLocale ?? this.speechLocale,
    gestureGuideSeen: gestureGuideSeen ?? this.gestureGuideSeen,
    widgetHostId: widgetHostId ?? this.widgetHostId,
  );
}
