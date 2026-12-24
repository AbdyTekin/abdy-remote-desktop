// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class L10nEn extends L10n {
  L10nEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Abdy Remote Desktop';

  @override
  String get navOverview => 'Overview';

  @override
  String get navDevices => 'Phones';

  @override
  String get navPermissions => 'Permissions';

  @override
  String get navSettings => 'Settings';

  @override
  String get statusReady => 'Ready to connect';

  @override
  String get statusReadyBody => 'Your paired phones can connect to this PC.';

  @override
  String get statusReadyNoDevices => 'Connected to the server. Now pair a phone.';

  @override
  String get statusConnecting => 'Connecting to the server';

  @override
  String get statusOffline => 'Can\'t reach the server';

  @override
  String get statusNotConfigured => 'Setup isn\'t finished';

  @override
  String get statusNotConfiguredBody =>
      'Enter the server address first, so your phone can find this PC.';

  @override
  String get errorUnreachable =>
      'Is Tailscale on, and is the server running? The connection is retried automatically.';

  @override
  String get errorDisconnected => 'The connection was lost. It is retried automatically.';

  @override
  String get errorClockSkew => 'The clock of this PC is wrong. Sync it in the Windows settings.';

  @override
  String get errorUnavailable =>
      'The server is running but can\'t reach its database. The connection is retried automatically.';

  @override
  String errorOther(String code) {
    return 'The server refused the connection ($code).';
  }

  @override
  String get retryNow => 'Try now';

  @override
  String sessionScreenTitle(String device) {
    return '$device sees your screen';
  }

  @override
  String get sessionScreenBody => 'The phone sees the screen of this PC and can control it.';

  @override
  String sessionDataTitle(String device) {
    return '$device is connected';
  }

  @override
  String get sessionDataBody =>
      'The phone sees the state of the PC, can run macros and transfer files. The screen isn\'t shared.';

  @override
  String get sessionConnecting => 'Connecting';

  @override
  String get sessionConnected => 'Connected';

  @override
  String get sessionReconnecting => 'Reconnecting';

  @override
  String sessionSince(String time) {
    return 'Started at $time';
  }

  @override
  String get endSession => 'End session';

  @override
  String pillScreen(String device) {
    return '$device sees your screen';
  }

  @override
  String pillData(String device) {
    return '$device is connected, screen not shared';
  }

  @override
  String get pillEnd => 'End';

  @override
  String get setupTitle => 'Three steps to get started';

  @override
  String get setupServer => 'Enter the server address';

  @override
  String get setupServerBody => 'The Tailscale address of your home server.';

  @override
  String get setupPhoneApp => 'Install the app on your phone';

  @override
  String get setupPhoneAppBody => 'Tailscale has to be on there as well.';

  @override
  String get setupPair => 'Pair the phone';

  @override
  String get setupPairBody => 'Scan the QR code with the phone and approve the request here.';

  @override
  String get setupEnterServer => 'Enter address';

  @override
  String get pairPhone => 'Pair a phone';

  @override
  String get pairPhoneBody => 'Allow a new phone to control this PC.';

  @override
  String pairedPhones(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paired phones',
      one: '1 paired phone',
      zero: 'No paired phones',
    );
    return '$_temp0';
  }

  @override
  String get receivedFiles => 'Received files';

  @override
  String get openFolder => 'Open folder';

  @override
  String get pairTitle => 'Pair your phone';

  @override
  String get pairStep1 => 'Open Abdy Remote Desktop on the phone.';

  @override
  String get pairStep2 => 'Choose to add a new computer and scan the code.';

  @override
  String get pairStep3 => 'Approve the request on this screen.';

  @override
  String get pairManual => 'No camera? Type this code';

  @override
  String pairServer(String server) {
    return 'Server: $server';
  }

  @override
  String get pairQrLabel => 'Pairing QR code';

  @override
  String pairExpiresIn(int seconds) {
    return 'Valid for $seconds s';
  }

  @override
  String get pairPreparing => 'Preparing the code';

  @override
  String pairApproveTitle(String device) {
    return '$device wants to control this PC';
  }

  @override
  String get pairApproveBody =>
      'If you approve, this phone can see your screen, use the mouse and keyboard, and send files. Only approve your own phone.';

  @override
  String get pairFingerprint => 'Identity of the phone';

  @override
  String get pairAlreadyPaired => 'This phone is already paired. Approving renews the pairing.';

  @override
  String get pairApprove => 'Approve';

  @override
  String get pairDecline => 'Decline';

  @override
  String pairDone(String device) {
    return '$device is paired';
  }

  @override
  String get pairDoneBody => 'The phone can connect to this PC now.';

  @override
  String get pairFailedTitle => 'Pairing wasn\'t completed';

  @override
  String get pairFailedOffline => 'Pairing needs a connection to the server.';

  @override
  String get pairFailedExpired => 'The time is up. Try again with a new code.';

  @override
  String get pairFailedProof =>
      'The code sent by the phone couldn\'t be verified. It was cancelled for safety.';

  @override
  String get pairFailedLeft => 'The approval didn\'t reach the phone. The pairing wasn\'t saved.';

  @override
  String get pairNewCode => 'New code';

  @override
  String get done => 'Done';

  @override
  String get close => 'Close';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get remove => 'Remove';

  @override
  String get devicesBody => 'Only the phones listed here can control this PC.';

  @override
  String get devicesEmpty => 'No phones yet';

  @override
  String get devicesEmptyBody => 'A phone appears here once you have paired it.';

  @override
  String devicePairedAt(String date) {
    return 'Paired on $date';
  }

  @override
  String deviceLastSession(String date) {
    return 'Last session: $date';
  }

  @override
  String get deviceNeverConnected => 'Hasn\'t connected yet';

  @override
  String get deviceConnected => 'Connected now';

  @override
  String get revoke => 'Remove pairing';

  @override
  String revokeTitle(String device) {
    return 'Remove $device?';
  }

  @override
  String get revokeBody =>
      'The phone loses access at once and its open session ends. It has to be paired again before it can reconnect.';

  @override
  String get permissionsBody =>
      'Choose what phones may do on this PC. These settings can only be changed here.';

  @override
  String get clipboardTitle => 'Clipboard sync';

  @override
  String get clipboardBody =>
      'Text copied during a session is available on both devices. Text hidden by password managers is never sent.';

  @override
  String get receiveTitle => 'Received files';

  @override
  String get receiveBody => 'Files from the phone are only saved to this folder.';

  @override
  String get changeFolder => 'Change';

  @override
  String get sharedTitle => 'Shared folders';

  @override
  String get sharedBody => 'The phone can only see and download files in these folders.';

  @override
  String get sharedEmpty => 'No shared folders. The phone can\'t see any files on this PC.';

  @override
  String get addFolder => 'Add folder';

  @override
  String get appsTitle => 'Apps that macros may open';

  @override
  String get appsBody =>
      'Macros on the phone can only open the apps in this list. They can\'t pass commands or parameters; only apps marked \"Opens sites\" can be given a web address.';

  @override
  String get opensLinks => 'Opens sites';

  @override
  String get opensLinksBody => 'Macros can open http and https addresses in this app';

  @override
  String get claudeAppBody => 'Macros can start a new session in the Code tab';

  @override
  String get appsEmpty => 'No allowed apps. Macros can\'t open anything.';

  @override
  String get addApp => 'Choose app';

  @override
  String get suggestions => 'Quick add';

  @override
  String get appNotSupported => 'Only .exe programs can be added.';

  @override
  String get pickFolderShare => 'Choose a folder to share';

  @override
  String get pickFolderReceive => 'Choose a folder for received files';

  @override
  String get pickApp => 'Choose an app to allow';

  @override
  String get pickAppFilter => 'Apps';

  @override
  String get appNotepad => 'Notepad';

  @override
  String get appCalculator => 'Calculator';

  @override
  String get appExplorer => 'File Explorer';

  @override
  String get settingsBody => 'Connection, behavior and appearance of this PC.';

  @override
  String get settingsConnection => 'Connection';

  @override
  String get serverLabel => 'Server address';

  @override
  String get serverHint => 'https://server.tailnet-name.ts.net';

  @override
  String get serverHelp =>
      'The address has to be https. http is only accepted for addresses on the local network.';

  @override
  String get serverInvalid => 'This isn\'t a server address.';

  @override
  String get serverInsecure =>
      'Unencrypted http only works with local network or Tailscale addresses.';

  @override
  String get nameLabel => 'PC name';

  @override
  String get nameHelp => 'The phone shows this name.';

  @override
  String get nameInvalid => 'Enter a name with 1 to 64 characters.';

  @override
  String get settingsBehavior => 'Behavior';

  @override
  String get keepAwakeTitle => 'Keep awake while plugged in';

  @override
  String get keepAwakeBody =>
      'While the PC is plugged in, the display stays on and sleep and automatic lock are held off. A locked PC can\'t be controlled from the phone.';

  @override
  String get autostartTitle => 'Start with Windows';

  @override
  String get autostartBody => 'Runs in the background after you sign in.';

  @override
  String get autostartFailed => 'Windows didn\'t allow this change.';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get languageLabel => 'Language';

  @override
  String get languageSystem => 'System language';

  @override
  String get appearanceLabel => 'Theme';

  @override
  String get appearanceSystem => 'System';

  @override
  String get appearanceLight => 'Light';

  @override
  String get appearanceDark => 'Dark';

  @override
  String get settingsAbout => 'About';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutBody =>
      'Picture, input and files travel directly between the phone and this PC, encrypted. The app connects to nothing but your own server.';

  @override
  String get aboutFingerprint => 'Identity of this PC';

  @override
  String get aboutLicenses => 'Open source licenses';

  @override
  String get aboutLog => 'Recent events';

  @override
  String get aboutLogBody =>
      'Only status and error codes are kept. What you type, the clipboard and file names are never recorded.';

  @override
  String get aboutLogEmpty => 'Nothing recorded.';

  @override
  String get trayOpen => 'Open';

  @override
  String get trayQuit => 'Quit';

  @override
  String get closeHintTitle => 'Still running in the background';

  @override
  String get closeHintBody =>
      'To quit completely, right-click the icon in the notification area and choose Quit.';

  @override
  String get filesReceivedTitle => 'File received';

  @override
  String filesReceivedBody(int others, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      others,
      locale: localeName,
      other: '$name and $others more',
      zero: '$name',
    );
    return '$_temp0';
  }

  @override
  String monitorName(int number) {
    return 'Display $number';
  }

  @override
  String get unnamedPhone => 'Unnamed phone';

  @override
  String get pairFailedSession =>
      'A new phone can\'t be paired while a phone is connected. The connected phone can press the buttons in this window. End the session first.';

  @override
  String get pairApproveBlocked =>
      'You can\'t approve while a phone is connected, because that phone could have pressed the button. End the session first.';

  @override
  String get permissionsBlockedTitle => 'Permissions can\'t be changed during a session';

  @override
  String get permissionsBlockedBody =>
      'The connected phone can press the buttons in this window and give itself more rights. End the session first to make changes.';
}
