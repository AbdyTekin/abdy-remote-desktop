// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class L10nEn extends L10n {
  L10nEn([String locale = 'en']) : super(locale);

  @override
  String get about => 'About';

  @override
  String get aboutApp => 'Version, privacy and licenses';

  @override
  String get aboutText =>
      'A personal remote desktop for controlling a Windows computer from a phone. Made for a Mobile Programming course.';

  @override
  String get add => 'Add';

  @override
  String get addComputer => 'Add computer';

  @override
  String get addShortcut => 'Add key';

  @override
  String get addTemplates => 'Add starter macros';

  @override
  String agoDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String agoHours(int hours) {
    return '$hours h ago';
  }

  @override
  String agoMinutes(int minutes) {
    return '$minutes min ago';
  }

  @override
  String get agoNow => 'just now';

  @override
  String get airMouseHelp => 'Use the phone as a remote control';

  @override
  String get airMouseHold => 'Hold and turn the phone';

  @override
  String get airMouseMoving => 'The cursor is moving';

  @override
  String get airMouseNoSensor =>
      'This phone has no gyroscope. The buttons and the scroll strip still work.';

  @override
  String get airMouseSensitivity => 'Air mouse sensitivity';

  @override
  String get airMouseTitle => 'Air mouse';

  @override
  String get allComputers => 'All';

  @override
  String get androidKeyboard => 'Android keyboard';

  @override
  String get androidKeyboardHelp =>
      'For swipe typing, suggestions and emoji. Takes half of the screen';

  @override
  String get appLock => 'App lock';

  @override
  String get appLockHelp =>
      'Asks for fingerprint, face or PIN at the start and after 1 minute in the background';

  @override
  String get appName => 'Abdy Remote';

  @override
  String approveAll(int count) {
    return 'Add all $count';
  }

  @override
  String get backAgainToEnd => 'Go back once more to end the session';

  @override
  String get battery => 'Battery';

  @override
  String batteryCharging(String percent) {
    return 'Battery $percent, charging';
  }

  @override
  String batteryLevel(String percent) {
    return 'Battery $percent';
  }

  @override
  String get batteryLow => 'Battery low';

  @override
  String get browseFiles => 'Browse PC files';

  @override
  String get browseFilesOff => 'No folder is shared in the PC app';

  @override
  String get cameraDeniedText =>
      'The camera is needed to read the QR code. Allow it in the settings, or type the code instead.';

  @override
  String get cameraDeniedTitle => 'No camera permission';

  @override
  String get cameraErrorText => 'The camera couldn\'t be opened. Another app may be using it.';

  @override
  String get cameraErrorTitle => 'Camera not available';

  @override
  String get cancelTransfer => 'Cancel transfer';

  @override
  String get charging => 'Charging';

  @override
  String get chooseKeys => 'Choose keys';

  @override
  String get claudeEmpty => 'Empty session';

  @override
  String get claudeMacroHelp => 'A new session in the Code tab, with a prepared text if you like';

  @override
  String get claudePrompt => 'Starting text';

  @override
  String get claudeSend => 'Write and send';

  @override
  String get claudeSendHelp => 'When off, the text is filled in and you send it yourself';

  @override
  String get clearList => 'Clear list';

  @override
  String get clipboardEmpty => 'There is no text on the phone\'s clipboard';

  @override
  String get clipboardOffOnPc => 'Clipboard sharing is turned off in the PC app';

  @override
  String get clipboardOffer => 'Text was copied on the PC';

  @override
  String get clipboardSend => 'Send phone clipboard to PC';

  @override
  String get clipboardSent => 'Clipboard sent';

  @override
  String get clipboardSync => 'Sync clipboard';

  @override
  String get clipboardSyncHelp => 'Text copied during a session is available on both devices';

  @override
  String get clipboardTooLong => 'The text on the clipboard is too long to send';

  @override
  String get close => 'Close';

  @override
  String get closeTools => 'Hide tools';

  @override
  String get colorBlue => 'Blue';

  @override
  String get colorGreen => 'Green';

  @override
  String get colorOrange => 'Orange';

  @override
  String get colorSlate => 'Slate';

  @override
  String get colorTeal => 'Teal';

  @override
  String get colorViolet => 'Violet';

  @override
  String get computer => 'Computer';

  @override
  String get connect => 'Connect';

  @override
  String connectingTo(String name) {
    return 'Connecting to $name';
  }

  @override
  String get connectionLocal => 'Local network';

  @override
  String get connectionUnknown => 'Unknown connection';

  @override
  String get connectionWaiting => 'Waiting for the connection';

  @override
  String get continueWithoutLock => 'Continue without lock';

  @override
  String get copy => 'Copy';

  @override
  String get cpu => 'Processor';

  @override
  String cpuLevel(String percent) {
    return 'CPU $percent';
  }

  @override
  String get databaseErrorText => 'Make sure the phone has free space, then open the app again.';

  @override
  String get databaseErrorTitle => 'The records couldn\'t be read';

  @override
  String get defaultQuality => 'Default picture quality';

  @override
  String delaySeconds(String value) {
    return '$value s';
  }

  @override
  String get delete => 'Delete';

  @override
  String get deleteMacroText =>
      'The macro is deleted from this phone and from the backup on the server.';

  @override
  String deleteMacroTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get deviceFingerprint => 'Fingerprint of this phone';

  @override
  String get discard => 'Leave without saving';

  @override
  String get discardText => 'If you leave now, your changes are lost.';

  @override
  String get discardTitle => 'Changes not saved';

  @override
  String get disk => 'Disk';

  @override
  String diskFree(String size) {
    return '$size free';
  }

  @override
  String get diskFull => 'Disk almost full';

  @override
  String get done => 'Done';

  @override
  String get download => 'Download';

  @override
  String get downloadFile => 'Download';

  @override
  String downloadQueued(String name) {
    return 'Downloading $name';
  }

  @override
  String durationDays(int days, int hours) {
    return '$days d $hours h';
  }

  @override
  String durationHours(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String durationSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get edit => 'Edit';

  @override
  String get editMacro => 'Edit macro';

  @override
  String get editShortcuts => 'Shortcut keys';

  @override
  String get editShortcutsHelp =>
      'Drag the handle on the right to reorder. The layout belongs to this computer and is backed up.';

  @override
  String get emptyMacro => 'Step by step';

  @override
  String get emptyMacroHelp => 'Keys, text, apps, media and pauses';

  @override
  String get enterByHand => 'Type the code instead';

  @override
  String get filesAndClipboard => 'Files and clipboard';

  @override
  String filesQueued(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sending $count files to $name',
      one: 'Sending 1 file to $name',
    );
    return '$_temp0';
  }

  @override
  String filesRefusedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files can\'t be sent',
      one: '1 file can\'t be sent',
    );
    return '$_temp0';
  }

  @override
  String firstFrame(String time) {
    return 'first frame $time';
  }

  @override
  String get folderEmptyText => 'There are no files to show in this folder.';

  @override
  String get folderEmptyTitle => 'Empty folder';

  @override
  String get folderErrorText => 'The folder may have been moved, deleted or unshared.';

  @override
  String get folderErrorTitle => 'The folder couldn\'t be opened';

  @override
  String get folderForbidden => 'This folder isn\'t shared.';

  @override
  String folderTruncated(int count) {
    return 'Only the first $count items are shown.';
  }

  @override
  String get followPhone => 'Same as phone';

  @override
  String get gestureDrag => 'Drag with one finger';

  @override
  String get gestureGuide => 'Gesture guide';

  @override
  String get gestureLongPress => 'Long press';

  @override
  String get gestureMovesCursor => 'Moves the cursor';

  @override
  String get gesturePinch => 'Pinch with two fingers';

  @override
  String get gestureScrolls => 'Scrolls';

  @override
  String get gestureScrollsOrPans => 'Scrolls, or moves the view when zoomed in';

  @override
  String get gestureSelects => 'Selects or drags';

  @override
  String get gestureTap => 'Tap with one finger';

  @override
  String get gestureTapDrag => 'Tap, then press again and drag';

  @override
  String get gestureThreeTap => 'Tap with three fingers';

  @override
  String get gestureTwoDrag => 'Drag with two fingers';

  @override
  String get gestureTwoTap => 'Tap with two fingers';

  @override
  String get gestureZooms => 'Zooms';

  @override
  String get goToList => 'Back to the list';

  @override
  String get haptics => 'Vibration';

  @override
  String get history => 'History';

  @override
  String get historyEmptyText =>
      'Duration, connection type and delay appear here once you have connected to a computer.';

  @override
  String get historyEmptyTitle => 'No sessions yet';

  @override
  String get iconBolt => 'Bolt';

  @override
  String get iconCode => 'Code';

  @override
  String get iconDesktop => 'Desktop';

  @override
  String get iconFolder => 'Folder';

  @override
  String get iconKeyboard => 'Keyboard';

  @override
  String get iconLock => 'Lock';

  @override
  String get iconMail => 'Mail';

  @override
  String get iconNext => 'Next';

  @override
  String get iconPlay => 'Play';

  @override
  String get iconPrevious => 'Previous';

  @override
  String get iconScreenshot => 'Screenshot';

  @override
  String get iconStar => 'Star';

  @override
  String get iconText => 'Text';

  @override
  String get iconVideo => 'Camera';

  @override
  String get iconVolume => 'Volume';

  @override
  String get iconWeb => 'Web';

  @override
  String get keep => 'Keep';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get keepMine => 'Keep mine';

  @override
  String keyActive(String key) {
    return '$key, held for the next key';
  }

  @override
  String get keyBackspace => 'Backspace';

  @override
  String get keyDelete => 'Delete';

  @override
  String get keyDown => 'Down arrow';

  @override
  String get keyLeft => 'Left arrow';

  @override
  String keyLocked(String key) {
    return '$key, locked';
  }

  @override
  String get keyRight => 'Right arrow';

  @override
  String get keyUp => 'Up arrow';

  @override
  String get keyboardHide => 'Hide keyboard';

  @override
  String get keyboardLetters => 'Letters';

  @override
  String get keyboardOpacity => 'Keyboard darkness';

  @override
  String get keyboardShift => 'Shift';

  @override
  String get keyboardSymbols => 'Symbols';

  @override
  String get keysDigits => 'Digits';

  @override
  String get keysFunction => 'Function keys';

  @override
  String get keysLetters => 'Letters';

  @override
  String get keysSigns => 'Signs';

  @override
  String get keysSpecial => 'Special keys';

  @override
  String get language => 'Language';

  @override
  String lastKnownValues(String ago) {
    return 'Last known values, $ago';
  }

  @override
  String get leftClick => 'Left click';

  @override
  String get licenses => 'Open source licenses';

  @override
  String get lock => 'Lock';

  @override
  String get lockDone => 'The computer is locked';

  @override
  String get lockText =>
      'The lock screen can\'t be opened remotely. You will have to go to the computer to use it again.';

  @override
  String get lockTitle => 'Lock the computer?';

  @override
  String get lockedOutText => 'Too many attempts. Wait a moment and try again.';

  @override
  String get lockedText => 'Only you can reach your computers.';

  @override
  String get lockedTitle => 'Locked';

  @override
  String get macroAppFailed => 'The app couldn\'t be opened';

  @override
  String get macroAppNotAllowed => 'This app isn\'t on the PC\'s allow list';

  @override
  String get macroAppNotInFront =>
      'The app\'s window didn\'t come to the front, so no keys were sent';

  @override
  String get macroBusy => 'Another macro is running';

  @override
  String get macroCancelled => 'The macro was stopped';

  @override
  String macroFailed(String code) {
    return 'didn\'t work ($code)';
  }

  @override
  String get macroNameHint => 'For example: Next slide';

  @override
  String get macroSafety =>
      'Macros only press keys, type text, and open the apps you have allowed on the PC and web sites in them.';

  @override
  String get macroTooLong =>
      'This macro is too long for the backup. Shorten the texts or split it in two.';

  @override
  String get macros => 'Macros';

  @override
  String get macrosEmptyText =>
      'Run key sequences or open apps with one tap. You can begin with a ready-made set.';

  @override
  String get macrosEmptyTitle => 'No macros yet';

  @override
  String get meaningCopy => 'Copy';

  @override
  String get meaningCut => 'Cut';

  @override
  String get meaningPaste => 'Paste';

  @override
  String get meaningRefresh => 'Refresh';

  @override
  String get meaningSave => 'Save';

  @override
  String get meaningShowDesktop => 'Show desktop';

  @override
  String get meaningSwitchWindow => 'Switch window';

  @override
  String get meaningTaskManager => 'Task Manager';

  @override
  String get meaningUndo => 'Undo';

  @override
  String get mediaMute => 'Mute or unmute';

  @override
  String get mediaNext => 'Next';

  @override
  String get mediaPlayPause => 'Play or pause';

  @override
  String get mediaPrevious => 'Previous';

  @override
  String get mediaStop => 'Stop';

  @override
  String get mediaVolumeDown => 'Volume down';

  @override
  String get mediaVolumeUp => 'Volume up';

  @override
  String get middleClick => 'Middle click';

  @override
  String milliseconds(int ms) {
    return '$ms ms';
  }

  @override
  String modeButton(String mode) {
    return 'Pointer mode: $mode';
  }

  @override
  String modeChanged(String mode) {
    return '$mode mode';
  }

  @override
  String get modeTouch => 'Touch';

  @override
  String get modeTouchHelp => 'You touch the remote screen directly with your finger.';

  @override
  String get modeTrackpad => 'Trackpad';

  @override
  String get modeTrackpadHelp =>
      'The screen works like a laptop\'s trackpad; the cursor follows the movement of your finger.';

  @override
  String get modifierKeys => 'Held keys';

  @override
  String get monitor => 'Monitor';

  @override
  String moreActionsFor(String name) {
    return 'More actions for $name';
  }

  @override
  String get mute => 'Mute';

  @override
  String get name => 'Name';

  @override
  String get naturalScroll => 'Natural scrolling';

  @override
  String get naturalScrollHelp => 'The content moves in the direction of your fingers';

  @override
  String get networkEthernet => 'Wired network';

  @override
  String get networkNone => 'No network';

  @override
  String get networkOther => 'Other network';

  @override
  String get newMacro => 'New macro';

  @override
  String get noAllowedApps => 'The allow list in the PC app is empty. Add an app there first.';

  @override
  String get noAppForFile => 'There is no app that can open this file';

  @override
  String get noBrowser => 'Add a browser on the Permissions page of the PC app, then connect once';

  @override
  String get noClaude => 'Add Claude on the Permissions page of the PC app, then connect once';

  @override
  String get noKeys => 'None';

  @override
  String get noScreenLockText =>
      'The app lock uses your phone\'s own lock. No PIN, pattern or fingerprint is set up, so anybody who picks up the phone could connect to your computer.';

  @override
  String get noScreenLockTitle => 'Your phone has no screen lock';

  @override
  String get noSharesText => 'Add a folder under “Shared folders” in the app on the PC.';

  @override
  String get noSharesTitle => 'No shared folders';

  @override
  String get noticeInputBlocked =>
      'A window with administrator rights is open on the PC. Windows doesn\'t allow remote input there.';

  @override
  String get noticeLocked =>
      'The lock screen can\'t be opened remotely. The picture returns when somebody unlocks the PC.';

  @override
  String get noticeLockedTitle => 'The computer is locked';

  @override
  String get onBattery => 'On battery';

  @override
  String get openSettings => 'Open settings';

  @override
  String get openTools => 'Show tools';

  @override
  String get pair => 'Pair';

  @override
  String get pairAgain => 'Pair again';

  @override
  String get pairApproveText => 'Allow this phone in the window that opened on your computer.';

  @override
  String get pairApproveTitle => 'Approve on the PC';

  @override
  String get pairBadCodeText =>
      'Check the 12 characters on the PC. The code changes with every attempt.';

  @override
  String get pairBadCodeTitle => 'The code isn\'t right';

  @override
  String get pairBadLinkText =>
      'This QR code doesn\'t belong to Abdy Remote. Open “Pair a phone” in the app on the PC.';

  @override
  String get pairBadLinkTitle => 'A different QR code';

  @override
  String get pairBadServerText => 'The address is shown below the code in the PC app.';

  @override
  String get pairBadServerTitle => 'The server address can\'t be read';

  @override
  String get pairConnectingText => 'This usually takes a few seconds.';

  @override
  String get pairConnectingTitle => 'Connecting to the server';

  @override
  String get pairDeclinedText =>
      'The request was declined on the PC, or a remote session is running there. Try again with a new code.';

  @override
  String get pairDeclinedTitle => 'Request declined';

  @override
  String get pairDoneText => 'The computer is now in your list. You can connect with one tap.';

  @override
  String pairDoneTitle(String name) {
    return '$name is paired';
  }

  @override
  String get pairExpiredText => 'Codes are valid for 2 minutes. Create a new one on the PC.';

  @override
  String get pairExpiredTitle => 'The code has expired';

  @override
  String get pairFingerprintHint => 'The PC should show this code:';

  @override
  String get pairInsecureText =>
      'Unencrypted http is only accepted for addresses in your home network. The address must begin with https.';

  @override
  String get pairInsecureTitle => 'Address isn\'t secure';

  @override
  String get pairManualText => 'Open “Pair a phone” in the app on the PC and enter what it shows.';

  @override
  String get pairManualTitle => 'Type the code';

  @override
  String get pairNotFoundText =>
      'The code may have expired, or the PC may have lost its connection. Create a new code on the PC.';

  @override
  String get pairNotFoundTitle => 'No PC is waiting with this code';

  @override
  String get pairNotTrustedText =>
      'The device that answered couldn\'t prove the code. Pairing was stopped for safety.';

  @override
  String get pairNotTrustedTitle => 'Identity not confirmed';

  @override
  String get pairRateText => 'Wait a minute and try again.';

  @override
  String get pairRateTitle => 'Too many attempts';

  @override
  String get pairServerErrorText =>
      'The server couldn\'t process the request. Try again in a moment.';

  @override
  String get pairServerErrorTitle => 'Server error';

  @override
  String get pairTitle => 'Add computer';

  @override
  String get pairingCode => 'Pairing code';

  @override
  String get pairingCodeHelp => 'Upper or lower case doesn\'t matter';

  @override
  String get panel => 'Panel';

  @override
  String get panelConnecting => 'Connecting';

  @override
  String get panelLive => 'Live';

  @override
  String get panelNotConnected => 'Not connected';

  @override
  String get pcSound => 'Play PC sound on the phone';

  @override
  String get pcSoundUnavailable => 'Not available in this session';

  @override
  String get pickerFailed => 'The file couldn\'t be opened';

  @override
  String get pointerMode => 'Pointer mode';

  @override
  String get pointerSensitivity => 'Pointer sensitivity';

  @override
  String get power => 'Power';

  @override
  String get powerFailed => 'The computer didn\'t carry out the request';

  @override
  String get primaryMonitor => 'main monitor';

  @override
  String get privacyText =>
      'Picture, keys and files travel directly between phone and computer, encrypted, and never through the server. The app collects no usage data.';

  @override
  String get privacyTitle => 'Privacy';

  @override
  String get problemBusyText => 'Another phone is connected to the computer right now.';

  @override
  String get problemBusyTitle => 'The computer is in use';

  @override
  String get problemCaptureText =>
      'The computer couldn\'t share its screen. It may be turned off, locked, or showing an administrator window.';

  @override
  String get problemCaptureTitle => 'No picture';

  @override
  String get problemClockText =>
      'The clock of the phone or of the computer is wrong. Turn on automatic time on both.';

  @override
  String get problemClockTitle => 'The clocks don\'t match';

  @override
  String get problemEndedText => 'The session was ended at the computer.';

  @override
  String get problemEndedTitle => 'Session ended on the PC';

  @override
  String get problemHostText => 'Restart the app on the PC and try again.';

  @override
  String get problemHostTitle => 'Something went wrong on the computer';

  @override
  String get problemLostText => 'The network was interrupted, or the computer went to sleep.';

  @override
  String get problemLostTitle => 'Connection lost';

  @override
  String get problemNoAnswerText =>
      'The computer seems to be online but doesn\'t answer. Try again in a moment.';

  @override
  String get problemNoAnswerTitle => 'No answer';

  @override
  String get problemNoPathText =>
      'Phone and computer can\'t reach each other. Check that Tailscale is on on both.';

  @override
  String get problemNoPathTitle => 'No direct path';

  @override
  String get problemNotPairedText =>
      'The pairing was removed on the computer. Pair again to connect.';

  @override
  String get problemNotPairedTitle => 'No longer paired';

  @override
  String get problemOfflineText => 'The computer is off, asleep or not connected to the internet.';

  @override
  String get problemOfflineTitle => 'The computer is offline';

  @override
  String get problemReplacedText => 'A new session with the same computer was opened.';

  @override
  String get problemReplacedTitle => 'Session opened elsewhere';

  @override
  String get problemShutdownText =>
      'The app on the PC was closed, or the computer is shutting down.';

  @override
  String get problemShutdownTitle => 'The PC app was closed';

  @override
  String get quality => 'Picture quality';

  @override
  String get qualityBalanced => 'Balanced';

  @override
  String get qualityBalancedHelp => '1080p, 30 fps';

  @override
  String get qualitySharp => 'Sharp';

  @override
  String get qualitySharpHelp => 'full resolution, 20 fps';

  @override
  String get qualitySmooth => 'Smooth';

  @override
  String get qualitySmoothHelp => '720p, up to 60 fps';

  @override
  String get ram => 'Memory';

  @override
  String get reconnectingText => 'The network changed or was interrupted';

  @override
  String get reconnectingTitle => 'Reconnecting';

  @override
  String get regionApply => 'Focus';

  @override
  String get regionHint => 'Draw the area to focus on with your finger';

  @override
  String get remoteScreen => 'Remote desktop';

  @override
  String get remove => 'Remove';

  @override
  String get removeComputer => 'Remove computer';

  @override
  String removeShortcut(String key) {
    return 'Remove $key';
  }

  @override
  String get removeStep => 'Remove step';

  @override
  String get removeText =>
      'The pairing is deleted on both sides, and this computer\'s history and macros are removed from the phone.';

  @override
  String removeTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get removedOnlyHere =>
      'The server couldn\'t be reached, so it was only removed from the phone. Remove it in the PC app too.';

  @override
  String get rename => 'Rename';

  @override
  String renameHelp(String name) {
    return 'Only shown on this phone. Name on the PC: $name';
  }

  @override
  String get reorder => 'Reorder';

  @override
  String get replace => 'Replace';

  @override
  String get resetToDefault => 'Reset';

  @override
  String get restoredDeletion => 'It was deleted on another phone and is still on this one.';

  @override
  String get restoredEmptyText => 'Nothing is waiting for your approval.';

  @override
  String get restoredEmptyTitle => 'All done';

  @override
  String get restoredIntro =>
      'These came from the backup on the server and weren\'t made on this phone. Look at the steps and add only what you recognize.';

  @override
  String restoredNotice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items from the backup need your approval',
      one: '1 item from the backup needs your approval',
    );
    return '$_temp0';
  }

  @override
  String get restoredNoticeText => 'None of them does anything until you have looked at it.';

  @override
  String get restoredReplaces =>
      'This phone has a different version. It stays in use until you decide.';

  @override
  String get restoredTitle => 'From the backup';

  @override
  String get retry => 'Try again';

  @override
  String get review => 'Review';

  @override
  String get revokedText => 'The pairing was removed on the computer or on the server.';

  @override
  String get rightClick => 'Right click';

  @override
  String runMacro(String name) {
    return 'Run $name';
  }

  @override
  String get save => 'Save';

  @override
  String get scanAgain => 'Scan again';

  @override
  String get scanCode => 'Scan QR code';

  @override
  String get scanHelpText =>
      'Click “Pair a phone” in the app on your computer and hold the code in the frame.';

  @override
  String get scanHelpTitle => 'Point at the QR code on the PC';

  @override
  String get scrollSensitivity => 'Scroll sensitivity';

  @override
  String get scrollStrip => 'Scroll strip';

  @override
  String get send => 'Send';

  @override
  String get sendFile => 'Send file';

  @override
  String get sendWithEnter => 'Send and Enter';

  @override
  String get sensitivity => 'Sensitivity';

  @override
  String get serverAddress => 'Server address';

  @override
  String get serverAddressHelp => 'Shown below the code in the PC app';

  @override
  String get serverUnreachableText =>
      'Is Tailscale turned on on the phone? The list shows the last known state.';

  @override
  String get serverUnreachableTitle => 'Can\'t reach the server';

  @override
  String get sessionCount => 'Sessions';

  @override
  String get settings => 'Settings';

  @override
  String get settingsControl => 'Control';

  @override
  String get settingsLook => 'Appearance';

  @override
  String get settingsPicture => 'Picture';

  @override
  String get settingsSecurity => 'Security';

  @override
  String get settingsWidget => 'Home screen widget';

  @override
  String get setupHostText => 'Open Abdy Remote on the laptop and click “Pair a phone”.';

  @override
  String get setupHostTitle => 'Open the PC app';

  @override
  String get setupScanText =>
      'Scan the code on the screen and approve on the PC. You only do this once.';

  @override
  String get setupScanTitle => 'Scan the QR code';

  @override
  String get setupTailscaleText =>
      'It has to be on with the same account on phone and computer, so they find each other on different networks.';

  @override
  String get setupTailscaleTitle => 'Turn on Tailscale';

  @override
  String get setupText => 'Reach your computer from your phone in three steps.';

  @override
  String get setupTitle => 'Add your computer';

  @override
  String get share => 'Share';

  @override
  String get shareNoComputer => 'You need to pair a computer first.';

  @override
  String shareSummary(int count, String size) {
    return '$count files · $size';
  }

  @override
  String get shareTitle => 'To which computer?';

  @override
  String shareTitleOne(String name) {
    return 'Send to $name';
  }

  @override
  String get sharedFolders => 'Shared folders';

  @override
  String get shortcutExists => 'This key is already there';

  @override
  String get show => 'Show';

  @override
  String get siteAddress => 'Site address';

  @override
  String get siteBrowser => 'Browser';

  @override
  String get siteInvalid => 'Enter an address that starts with http or https';

  @override
  String get siteKeys => 'Shortcut to press first';

  @override
  String get siteKeysHelp =>
      'Optional. To choose a Space in Zen: give that Space a shortcut in Zen\'s settings and enter the same one here.';

  @override
  String get siteMacroHelp => 'Brings the browser to the front and opens the address';

  @override
  String get sleep => 'Sleep';

  @override
  String get sleepDone => 'The computer is going to sleep';

  @override
  String get sleepText => 'The connection ends. The computer can\'t be reached until it wakes up.';

  @override
  String get sleepTitle => 'Put the computer to sleep?';

  @override
  String get statistics => 'Statistics';

  @override
  String get statisticsHelp => 'Frame rate, delay, resolution and connection type during a session';

  @override
  String get statusOffline => 'Offline';

  @override
  String statusOfflineSeen(String ago) {
    return 'Offline · last seen $ago';
  }

  @override
  String get statusOnline => 'Online';

  @override
  String get statusRevoked => 'Pairing removed';

  @override
  String get statusUnknown => 'State unknown';

  @override
  String statusUnknownSeen(String ago) {
    return 'State unknown · last seen $ago';
  }

  @override
  String get stepApp => 'Open app';

  @override
  String get stepClaude => 'New Claude session';

  @override
  String get stepDelay => 'Wait';

  @override
  String get stepHost => 'Waiting for the computer';

  @override
  String get stepKeys => 'Keys';

  @override
  String get stepLink => 'Open a site';

  @override
  String get stepMedia => 'Media';

  @override
  String get stepPath => 'Finding a direct path';

  @override
  String get stepPicture => 'Waiting for the picture';

  @override
  String get stepServer => 'Reaching the server';

  @override
  String get stepText => 'Type text';

  @override
  String get stepTextHelp => 'Don\'t enter passwords: macros are backed up to the server.';

  @override
  String get stepTextHint => 'Text to type';

  @override
  String get steps => 'Steps';

  @override
  String get stepsEmpty => 'Add a step below. Steps run in order.';

  @override
  String get stickyKey => 'Tap: for the next key. Double tap: lock';

  @override
  String get swapSides => 'Swap keys and tools';

  @override
  String get templateMute => 'Mute';

  @override
  String get templateNextSlide => 'Next slide';

  @override
  String get templatePreviousSlide => 'Previous slide';

  @override
  String get templateScreenshot => 'Screenshot';

  @override
  String get templateShowDesktop => 'Desktop';

  @override
  String get templateTaskView => 'Open windows';

  @override
  String get testMacro => 'Try on the PC';

  @override
  String get textBoxHint => 'Type before sending';

  @override
  String get textBoxMode => 'Type in a text box';

  @override
  String get textBoxModeHelp => 'When off, every letter is sent at once';

  @override
  String get theme => 'Theme';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get toolAirMouse => 'Air mouse';

  @override
  String get toolEnd => 'End';

  @override
  String get toolKeyboard => 'Keyboard';

  @override
  String toolMonitor(int number, int count) {
    return 'Screen $number/$count';
  }

  @override
  String get toolMore => 'More';

  @override
  String get toolRegion => 'Focus';

  @override
  String get toolRegionOff => 'End focus';

  @override
  String get toolVoice => 'Dictate';

  @override
  String get torch => 'Torch';

  @override
  String get totalTime => 'Total time';

  @override
  String get trackpadHint => 'Move with one finger, scroll with two';

  @override
  String get trackpadSurface => 'Trackpad surface';

  @override
  String get transferBadName => 'The file name wasn\'t accepted';

  @override
  String get transferBusy => 'The computer is sending other files. Try again in a moment.';

  @override
  String get transferCancelled => 'Cancelled';

  @override
  String get transferChanged => 'The file changed while it was being sent';

  @override
  String get transferConnecting => 'Connecting to the computer';

  @override
  String get transferDeclined => 'The other side didn\'t accept the file';

  @override
  String transferDoneText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files transferred',
      one: '1 file transferred',
    );
    return '$_temp0';
  }

  @override
  String get transferDoneTitle => 'Transfer complete';

  @override
  String transferFailedCode(String code) {
    return 'Not transferred ($code)';
  }

  @override
  String transferFailedText(int total, int failed) {
    return '$failed of $total files couldn\'t be transferred';
  }

  @override
  String get transferFailedTitle => 'Some files weren\'t transferred';

  @override
  String get transferForbidden => 'This file isn\'t shared';

  @override
  String get transferHashMismatch => 'The file arrived damaged and was deleted. Try again.';

  @override
  String get transferInterrupted => 'Interrupted because the app was closed';

  @override
  String get transferNoSpace => 'Not enough free space';

  @override
  String get transferNotFound => 'The file is no longer there';

  @override
  String transferNotificationMore(String name, int remaining) {
    return '$name and $remaining more';
  }

  @override
  String get transferSizeUnknown => 'The size of the file is unknown';

  @override
  String get transferTooLarge => 'The file is over the limit of 4 GB';

  @override
  String get transferUnreadable => 'The file couldn\'t be read';

  @override
  String get transferWaiting => 'Waiting';

  @override
  String get transfers => 'Transfers';

  @override
  String get transfersEmptyText =>
      'You can also send files from another app: tap Share and choose Abdy Remote.';

  @override
  String get transfersEmptyTitle => 'No transfers yet';

  @override
  String get typicalDelay => 'Typical delay';

  @override
  String get typicalFirstFrame => 'Typical first frame';

  @override
  String get understood => 'Got it';

  @override
  String get unknownApp => 'Unknown app';

  @override
  String get unlock => 'Unlock';

  @override
  String get unlockReason => 'Confirm that it\'s you to reach your computers';

  @override
  String get unmute => 'Unmute';

  @override
  String get upload => 'Upload';

  @override
  String uptime(String duration) {
    return 'On for $duration';
  }

  @override
  String get useIt => 'Use';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get voiceDenied => 'No microphone permission';

  @override
  String get voiceFailed => 'Speech recognition failed. Try again.';

  @override
  String get voiceHint => 'What you say appears here';

  @override
  String get voiceLanguage => 'Spoken language';

  @override
  String get voiceLanguageMissing => 'This language isn\'t installed on the phone';

  @override
  String get voiceListening => 'Listening';

  @override
  String get voiceNetwork => 'Speech recognition needs the internet';

  @override
  String get voiceNoSpeech => 'Nothing was heard';

  @override
  String get voiceStart => 'Start listening';

  @override
  String get voiceStop => 'Stop listening';

  @override
  String get voiceTitle => 'Dictate';

  @override
  String get voiceUnavailable => 'This phone has no speech recognition service';

  @override
  String get volume => 'Volume';

  @override
  String get wake => 'Wake up';

  @override
  String get wakeAlreadyOn => 'The computer is already on';

  @override
  String get wakeFailed => 'The wake-up request couldn\'t be sent';

  @override
  String get wakeSent => 'Wake-up request sent. It can take a minute.';

  @override
  String get wakeUnavailableText =>
      'Waking up only works if the computer is on the same wired network as the server at home and its network card supports it.';

  @override
  String get wakeUnavailableTitle => 'This computer can\'t be woken up';

  @override
  String get widgetAdd => 'Add to home screen';

  @override
  String get widgetAddByHand =>
      'Long press an empty spot on the home screen and choose Abdy Remote from the widgets';

  @override
  String get widgetAddHelp => 'Status of the computer and your first two macros';

  @override
  String get widgetComputer => 'Computer to show';

  @override
  String widgetOffline(String time) {
    return 'Offline · $time';
  }

  @override
  String widgetOnline(String time) {
    return 'Online · $time';
  }
}
