import 'dart:convert';

import 'json.dart';
import 'keys.dart';
import 'signaling.dart' show QualityMode;

/// Messages on the reliable, ordered `control` channel, in both directions.
sealed class ControlMessage {
  const ControlMessage();

  factory ControlMessage.decode(String text) {
    final json = JsonReader.parse(text, maxLength: 512 * 1024);
    final decoder = _decoders[json.raw['t']];
    if (decoder == null) throw const ProtocolException('unknown_type');
    return decoder(json);
  }

  static final Map<Object?, ControlMessage Function(JsonReader)> _decoders = {
    PointerButton.tag: PointerButton.fromJson,
    Scroll.tag: Scroll.fromJson,
    KeyStroke.tag: KeyStroke.fromJson,
    KeyCombo.tag: KeyCombo.fromJson,
    TextInput.tag: TextInput.fromJson,
    ClipboardText.tag: ClipboardText.fromJson,
    MediaCommand.tag: MediaCommand.fromJson,
    SetVolume.tag: SetVolume.fromJson,
    PowerCommand.tag: PowerCommand.fromJson,
    RunMacro.tag: RunMacro.fromJson,
    SetQuality.tag: SetQuality.fromJson,
    SelectMonitor.tag: SelectMonitor.fromJson,
    SetAudio.tag: SetAudio.fromJson,
    HostInfo.tag: HostInfo.fromJson,
    ActionResult.tag: ActionResult.fromJson,
    ListFolder.tag: ListFolder.fromJson,
    FolderListing.tag: FolderListing.fromJson,
    Ping.tag: Ping.fromJson,
    Pong.tag: Pong.fromJson,
  };

  Map<String, Object?> toJson();

  String encode() => jsonEncode(toJson());

  /// Only the type name: contents may be keystrokes or clipboard text.
  @override
  String toString() => 'ControlMessage(${toJson()['t']})';
}

enum MouseButton { left, right, middle }

/// Button press or release. Carries the position because the preceding move travels on
/// the unreliable channel and may arrive later or not at all.
class PointerButton extends ControlMessage {
  const PointerButton({required this.button, required this.down, required this.x, required this.y});

  factory PointerButton.fromJson(JsonReader json) => PointerButton(
    button: json.enumValue('button', MouseButton.values),
    down: json.boolean('down'),
    x: json.number('x', min: 0, max: 1),
    y: json.number('y', min: 0, max: 1),
  );

  static const tag = 'button';

  final MouseButton button;
  final bool down;
  final double x;
  final double y;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'button': button.name, 'down': down, 'x': x, 'y': y};
}

/// Wheel movement in notches; fractions give smooth scrolling. The signs are those of the
/// Windows wheel messages: positive [dy] is a turn away from the user, which shows what is
/// further up in a page, and positive [dx] shows what is further right.
class Scroll extends ControlMessage {
  const Scroll({required this.dx, required this.dy});

  factory Scroll.fromJson(JsonReader json) =>
      Scroll(dx: json.number('dx', min: -50, max: 50), dy: json.number('dy', min: -50, max: 50));

  static const tag = 'scroll';

  final double dx;
  final double dy;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'dx': dx, 'dy': dy};
}

/// One key going down or up. The host releases everything when the session ends.
class KeyStroke extends ControlMessage {
  const KeyStroke({required this.key, required this.down});

  factory KeyStroke.fromJson(JsonReader json) =>
      KeyStroke(key: RemoteKey.decode(json.raw['key']), down: json.boolean('down'));

  static const tag = 'key';

  final RemoteKey key;
  final bool down;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'key': key.name, 'down': down};
}

/// Keys pressed in order and released in reverse, for example Ctrl+Shift+Esc.
class KeyCombo extends ControlMessage {
  const KeyCombo(this.keys);

  factory KeyCombo.fromJson(JsonReader json) => KeyCombo(_decodeKeys(json));

  static const tag = 'combo';

  final List<RemoteKey> keys;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'keys': _encodeKeys(keys)};
}

List<RemoteKey> _decodeKeys(JsonReader json) {
  final keys = json.list('keys', RemoteKey.decode, max: 6);
  if (keys.isEmpty) throw const ProtocolException('bad_field', 'keys');
  return keys;
}

List<String> _encodeKeys(List<RemoteKey> keys) => [for (final key in keys) key.name];

/// Characters typed as Unicode, independent of the PC's keyboard layout.
class TextInput extends ControlMessage {
  const TextInput(this.text);

  factory TextInput.fromJson(JsonReader json) => TextInput(json.string('s', max: maxLength));

  static const tag = 'text';
  static const int maxLength = 10000;

  final String text;

  @override
  Map<String, Object?> toJson() => {'t': tag, 's': text};
}

/// Clipboard text in either direction (FR-50).
class ClipboardText extends ControlMessage {
  const ClipboardText(this.text);

  factory ClipboardText.fromJson(JsonReader json) =>
      ClipboardText(json.string('s', max: maxLength, allowEmpty: true));

  static const tag = 'clipboard';
  static const int maxLength = 100000;

  final String text;

  @override
  Map<String, Object?> toJson() => {'t': tag, 's': text};
}

enum MediaAction { playPause, next, previous, stop, volumeUp, volumeDown, toggleMute }

class MediaCommand extends ControlMessage {
  const MediaCommand(this.action);

  factory MediaCommand.fromJson(JsonReader json) =>
      MediaCommand(json.enumValue('action', MediaAction.values));

  static const tag = 'media';

  final MediaAction action;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'action': action.name};
}

class SetVolume extends ControlMessage {
  const SetVolume(this.level);

  factory SetVolume.fromJson(JsonReader json) => SetVolume(json.number('level', min: 0, max: 1));

  static const tag = 'volume';

  final double level;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'level': level};
}

enum PowerAction { sleep, lock }

/// Sleep or lock (FR-44). The host answers with an [ActionResult] for [ref].
class PowerCommand extends ControlMessage {
  const PowerCommand({required this.ref, required this.action});

  factory PowerCommand.fromJson(JsonReader json) => PowerCommand(
    ref: json.string('ref', max: 64),
    action: json.enumValue('action', PowerAction.values),
  );

  static const tag = 'power';

  final String ref;
  final PowerAction action;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'ref': ref, 'action': action.name};
}

/// One step of a macro. There is deliberately no step that runs a command line.
sealed class MacroStep {
  const MacroStep();

  factory MacroStep.fromJson(Object? value) {
    final json = JsonReader.of(value);
    return switch (json.raw['t']) {
      'keys' => MacroKeys(_decodeKeys(json)),
      'text' => MacroText(json.string('s', max: 1000)),
      'delay' => MacroDelay(json.integer('ms', min: 0, max: 5000)),
      'app' => MacroOpenApp(json.string('app', max: 64)),
      'media' => MacroMedia(json.enumValue('action', MediaAction.values)),
      'link' => MacroOpenLink.fromJson(json),
      'claude' => MacroClaudeChat.fromJson(json),
      _ => throw const ProtocolException('unknown_type'),
    };
  }

  Map<String, Object?> toJson();
}

class MacroKeys extends MacroStep {
  const MacroKeys(this.keys);

  final List<RemoteKey> keys;

  @override
  Map<String, Object?> toJson() => {'t': 'keys', 'keys': _encodeKeys(keys)};
}

class MacroText extends MacroStep {
  const MacroText(this.text);

  final String text;

  @override
  Map<String, Object?> toJson() => {'t': 'text', 's': text};
}

class MacroDelay extends MacroStep {
  const MacroDelay(this.milliseconds);

  final int milliseconds;

  @override
  Map<String, Object?> toJson() => {'t': 'delay', 'ms': milliseconds};
}

/// Opens an app by the ID it has on the host's allow list. Paths are never accepted.
class MacroOpenApp extends MacroStep {
  const MacroOpenApp(this.appId);

  final String appId;

  @override
  Map<String, Object?> toJson() => {'t': 'app', 'app': appId};
}

class MacroMedia extends MacroStep {
  const MacroMedia(this.action);

  final MediaAction action;

  @override
  Map<String, Object?> toJson() => {'t': 'media', 'action': action.name};
}

/// Opens a web page in a browser from the host's allow list.
class MacroOpenLink extends MacroStep {
  const MacroOpenLink({required this.appId, required this.url});

  factory MacroOpenLink.fromJson(JsonReader json) {
    final url = json.string('url', max: maxWebLinkLength);
    if (parseWebLink(url) == null) throw const ProtocolException('bad_field', 'url');
    return MacroOpenLink(appId: json.string('app', max: 64), url: url);
  }

  final String appId;
  final String url;

  @override
  Map<String, Object?> toJson() => {'t': 'link', 'app': appId, 'url': url};
}

/// Starts a new session in the Code tab of the Claude app, with [prompt] filled in. The
/// host builds the link itself; the phone only gives the text.
class MacroClaudeChat extends MacroStep {
  const MacroClaudeChat({required this.appId, this.prompt = '', this.send = false});

  factory MacroClaudeChat.fromJson(JsonReader json) => MacroClaudeChat(
    appId: json.string('app', max: 64),
    prompt: json.string('s', max: maxPromptLength, allowEmpty: true),
    send: json.boolean('send'),
  );

  static const int maxPromptLength = 4000;

  final String appId;
  final String prompt;

  /// True to press Enter once Claude is in front, false to leave that to the user.
  final bool send;

  @override
  Map<String, Object?> toJson() => {'t': 'claude', 'app': appId, 's': prompt, 'send': send};
}

const int maxWebLinkLength = 2000;

/// Reads the address of a web page, or returns null. Only http and https, no name or
/// password in it and nothing a command line could read as something else. The result
/// always starts with its scheme, so a program can't take it for an option either.
Uri? parseWebLink(String text) {
  if (text.isEmpty || text.length > maxWebLinkLength) return null;
  if (_notInLinks.hasMatch(text)) return null;
  final uri = Uri.tryParse(text);
  if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) return null;
  if (uri.host.isEmpty || uri.userInfo.isNotEmpty) return null;
  return uri;
}

final RegExp _notInLinks = RegExp(r'''[\x00-\x20\x7f-\xa0"<>\\^`{|}]''');

const int kMaxMacroSteps = 50;

List<MacroStep> decodeMacroSteps(JsonReader json, String field) =>
    json.list(field, MacroStep.fromJson, max: kMaxMacroSteps);

/// Runs a macro (FR-42). The host checks every step before running the first one and
/// answers with an [ActionResult] for [ref].
class RunMacro extends ControlMessage {
  const RunMacro({required this.ref, required this.steps});

  factory RunMacro.fromJson(JsonReader json) =>
      RunMacro(ref: json.string('ref', max: 64), steps: decodeMacroSteps(json, 'steps'));

  static const tag = 'macro';

  final String ref;
  final List<MacroStep> steps;

  @override
  Map<String, Object?> toJson() => {
    't': tag,
    'ref': ref,
    'steps': [for (final step in steps) step.toJson()],
  };
}

class SetQuality extends ControlMessage {
  const SetQuality(this.mode);

  factory SetQuality.fromJson(JsonReader json) =>
      SetQuality(json.enumValue('mode', QualityMode.values));

  static const tag = 'quality';

  final QualityMode mode;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'mode': mode.name};
}

/// Switches the streamed monitor (FR-13). The host answers with a new [HostInfo].
class SelectMonitor extends ControlMessage {
  const SelectMonitor(this.monitorId);

  factory SelectMonitor.fromJson(JsonReader json) => SelectMonitor(json.string('id', max: 128));

  static const tag = 'monitor';

  final String monitorId;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'id': monitorId};
}

class SetAudio extends ControlMessage {
  const SetAudio({required this.enabled});

  factory SetAudio.fromJson(JsonReader json) => SetAudio(enabled: json.boolean('enabled'));

  static const tag = 'audio';

  final bool enabled;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'enabled': enabled};
}

class MonitorInfo {
  const MonitorInfo({
    required this.id,
    required this.name,
    required this.width,
    required this.height,
    required this.primary,
  });

  factory MonitorInfo.fromJson(Object? value) {
    final json = JsonReader.of(value);
    return MonitorInfo(
      id: json.string('id', max: 128),
      name: json.string('name', max: 128),
      width: json.integer('w', min: 1, max: 32768),
      height: json.integer('h', min: 1, max: 32768),
      primary: json.boolean('primary'),
    );
  }

  final String id;
  final String name;

  /// Physical pixels.
  final int width;
  final int height;
  final bool primary;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'w': width,
    'h': height,
    'primary': primary,
  };
}

/// What macros can do with an allowed app besides opening it.
enum AppKind {
  program,

  /// Opens web pages: [MacroOpenLink].
  browser,

  /// The Claude app: [MacroClaudeChat].
  claude,
}

/// An app the host's owner has allowed macros to open.
class AllowedApp {
  const AllowedApp({required this.id, required this.name, this.kind = AppKind.program});

  factory AllowedApp.fromJson(Object? value) {
    final json = JsonReader.of(value);
    return AllowedApp(
      id: json.string('id', max: 64),
      name: json.string('name', max: 128),
      // Missing in version 1.0 of the host, and a newer one may know more kinds.
      kind:
          AppKind.values.where((kind) => kind.name == json.raw['kind']).firstOrNull ??
          AppKind.program,
    );
  }

  final String id;
  final String name;
  final AppKind kind;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (kind != AppKind.program) 'kind': kind.name,
  };
}

/// First message from the host, sent again whenever one of the values changes.
class HostInfo extends ControlMessage {
  const HostInfo({
    required this.name,
    required this.monitors,
    required this.apps,
    this.activeMonitorId,
    this.clipboardEnabled = true,
    this.audioAvailable = false,
    this.audioEnabled = false,
    this.fileBrowsing = false,
  });

  factory HostInfo.fromJson(JsonReader json) => HostInfo(
    name: json.string('name', max: 64),
    monitors: json.list('monitors', MonitorInfo.fromJson, max: 16),
    apps: json.list('apps', AllowedApp.fromJson, max: 100),
    activeMonitorId: json.stringOrNull('monitor', max: 128),
    clipboardEnabled: json.boolean('clipboard'),
    audioAvailable: json.boolean('audioAvailable'),
    audioEnabled: json.boolean('audio'),
    fileBrowsing: json.boolean('files'),
  );

  static const tag = 'hostInfo';

  final String name;
  final List<MonitorInfo> monitors;
  final List<AllowedApp> apps;
  final String? activeMonitorId;
  final bool clipboardEnabled;
  final bool audioAvailable;
  final bool audioEnabled;

  /// True when the host shares at least one folder (FR-52).
  final bool fileBrowsing;

  @override
  Map<String, Object?> toJson() => {
    't': tag,
    'name': name,
    'monitors': [for (final monitor in monitors) monitor.toJson()],
    'apps': [for (final app in apps) app.toJson()],
    if (activeMonitorId != null) 'monitor': activeMonitorId,
    'clipboard': clipboardEnabled,
    'audioAvailable': audioAvailable,
    'audio': audioEnabled,
    'files': fileBrowsing,
  };
}

/// Answer to a message that carried a `ref`. [code] is `ok` or a stable error code such
/// as `app_not_allowed`.
class ActionResult extends ControlMessage {
  const ActionResult({required this.ref, required this.code});

  factory ActionResult.fromJson(JsonReader json) =>
      ActionResult(ref: json.string('ref', max: 64), code: json.string('code', max: 64));

  static const tag = 'result';
  static const okCode = 'ok';

  /// [ref] of a notice that answers nothing. The host uses it to explain why input has no
  /// effect: `input_blocked` (a window with administrator rights has the focus), `locked`
  /// and `unlocked`.
  static const hostNoticeRef = 'host';

  final String ref;
  final String code;

  bool get isOk => code == okCode;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'ref': ref, 'code': code};
}

/// Asks for the content of a shared folder (FR-52). An empty [path] lists the shares;
/// otherwise the first segment is the share's name and `/` separates segments.
class ListFolder extends ControlMessage {
  const ListFolder({required this.ref, required this.path});

  factory ListFolder.fromJson(JsonReader json) => ListFolder(
    ref: json.string('ref', max: 64),
    path: json.string('path', max: 2048, allowEmpty: true),
  );

  static const tag = 'list';

  final String ref;
  final String path;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'ref': ref, 'path': path};
}

class FolderEntry {
  const FolderEntry({required this.name, required this.isFolder, this.size = 0, this.modified});

  factory FolderEntry.fromJson(Object? value) {
    final json = JsonReader.of(value);
    return FolderEntry(
      name: json.string('name', max: 512),
      isFolder: json.boolean('dir'),
      size: json.integer('size', min: 0),
      modified: json.integerOrNull('modified', min: 0),
    );
  }

  final String name;
  final bool isFolder;
  final int size;

  /// Milliseconds since the epoch.
  final int? modified;

  Map<String, Object?> toJson() => {
    'name': name,
    'dir': isFolder,
    'size': size,
    if (modified != null) 'modified': modified,
  };
}

class FolderListing extends ControlMessage {
  const FolderListing({
    required this.ref,
    required this.path,
    required this.entries,
    this.truncated = false,
  });

  factory FolderListing.fromJson(JsonReader json) => FolderListing(
    ref: json.string('ref', max: 64),
    path: json.string('path', max: 2048, allowEmpty: true),
    entries: json.list('entries', FolderEntry.fromJson, max: maxEntries),
    truncated: json.boolean('truncated'),
  );

  static const tag = 'listing';
  static const int maxEntries = 500;

  final String ref;
  final String path;
  final List<FolderEntry> entries;
  final bool truncated;

  @override
  Map<String, Object?> toJson() => {
    't': tag,
    'ref': ref,
    'path': path,
    'entries': [for (final entry in entries) entry.toJson()],
    'truncated': truncated,
  };
}

/// Round-trip probe. [ts] is the sender's own clock and is echoed back unchanged.
class Ping extends ControlMessage {
  const Ping(this.ts);

  factory Ping.fromJson(JsonReader json) => Ping(json.integer('ts', min: 0));

  static const tag = 'ping';

  final int ts;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'ts': ts};
}

class Pong extends ControlMessage {
  const Pong(this.ts);

  factory Pong.fromJson(JsonReader json) => Pong(json.integer('ts', min: 0));

  static const tag = 'pong';

  final int ts;

  @override
  Map<String, Object?> toJson() => {'t': tag, 'ts': ts};
}
