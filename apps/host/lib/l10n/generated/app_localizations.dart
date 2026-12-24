import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L10n
/// returned by `L10n.of(context)`.
///
/// Applications need to include `L10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L10n.localizationsDelegates,
///   supportedLocales: L10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the L10n.supportedLocales
/// property.
abstract class L10n {
  L10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L10n of(BuildContext context) {
    return Localizations.of<L10n>(context, L10n)!;
  }

  static const LocalizationsDelegate<L10n> delegate = _L10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[delegate, ...GlobalMaterialLocalizations.delegates];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('tr')];

  /// No description provided for @appName.
  ///
  /// In tr, this message translates to:
  /// **'Abdy Remote Desktop'**
  String get appName;

  /// No description provided for @navOverview.
  ///
  /// In tr, this message translates to:
  /// **'Genel bakış'**
  String get navOverview;

  /// No description provided for @navDevices.
  ///
  /// In tr, this message translates to:
  /// **'Telefonlar'**
  String get navDevices;

  /// No description provided for @navPermissions.
  ///
  /// In tr, this message translates to:
  /// **'İzinler'**
  String get navPermissions;

  /// No description provided for @navSettings.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get navSettings;

  /// No description provided for @statusReady.
  ///
  /// In tr, this message translates to:
  /// **'Bağlanmaya hazır'**
  String get statusReady;

  /// No description provided for @statusReadyBody.
  ///
  /// In tr, this message translates to:
  /// **'Eşleştirdiğin telefonlar bu bilgisayara bağlanabilir.'**
  String get statusReadyBody;

  /// No description provided for @statusReadyNoDevices.
  ///
  /// In tr, this message translates to:
  /// **'Sunucuya bağlı. Şimdi bir telefon eşleştir.'**
  String get statusReadyNoDevices;

  /// No description provided for @statusConnecting.
  ///
  /// In tr, this message translates to:
  /// **'Sunucuya bağlanılıyor'**
  String get statusConnecting;

  /// No description provided for @statusOffline.
  ///
  /// In tr, this message translates to:
  /// **'Sunucuya ulaşılamıyor'**
  String get statusOffline;

  /// No description provided for @statusNotConfigured.
  ///
  /// In tr, this message translates to:
  /// **'Kurulum tamamlanmadı'**
  String get statusNotConfigured;

  /// No description provided for @statusNotConfiguredBody.
  ///
  /// In tr, this message translates to:
  /// **'Telefonunun bu bilgisayarı bulabilmesi için önce sunucu adresini gir.'**
  String get statusNotConfiguredBody;

  /// No description provided for @errorUnreachable.
  ///
  /// In tr, this message translates to:
  /// **'Tailscale açık mı ve sunucu çalışıyor mu? Bağlantı kendiliğinden yeniden denenir.'**
  String get errorUnreachable;

  /// No description provided for @errorDisconnected.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı koptu. Kendiliğinden yeniden denenir.'**
  String get errorDisconnected;

  /// No description provided for @errorClockSkew.
  ///
  /// In tr, this message translates to:
  /// **'Bu bilgisayarın saati yanlış. Windows ayarlarından saati eşitle.'**
  String get errorClockSkew;

  /// No description provided for @errorUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu çalışıyor ama veritabanına ulaşamıyor. Kendiliğinden yeniden denenir.'**
  String get errorUnavailable;

  /// No description provided for @errorOther.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu bağlantıyı reddetti ({code}).'**
  String errorOther(String code);

  /// No description provided for @retryNow.
  ///
  /// In tr, this message translates to:
  /// **'Şimdi dene'**
  String get retryNow;

  /// No description provided for @sessionScreenTitle.
  ///
  /// In tr, this message translates to:
  /// **'{device} ekranını görüyor'**
  String sessionScreenTitle(String device);

  /// No description provided for @sessionScreenBody.
  ///
  /// In tr, this message translates to:
  /// **'Telefon bu bilgisayarın ekranını görüyor ve onu kontrol edebiliyor.'**
  String get sessionScreenBody;

  /// No description provided for @sessionDataTitle.
  ///
  /// In tr, this message translates to:
  /// **'{device} bağlı'**
  String sessionDataTitle(String device);

  /// No description provided for @sessionDataBody.
  ///
  /// In tr, this message translates to:
  /// **'Telefon bilgisayarın durumunu görüyor, makro çalıştırabiliyor ve dosya aktarabiliyor. Ekran paylaşılmıyor.'**
  String get sessionDataBody;

  /// No description provided for @sessionConnecting.
  ///
  /// In tr, this message translates to:
  /// **'Bağlanıyor'**
  String get sessionConnecting;

  /// No description provided for @sessionConnected.
  ///
  /// In tr, this message translates to:
  /// **'Bağlı'**
  String get sessionConnected;

  /// No description provided for @sessionReconnecting.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı yenileniyor'**
  String get sessionReconnecting;

  /// No description provided for @sessionSince.
  ///
  /// In tr, this message translates to:
  /// **'Başlangıç: {time}'**
  String sessionSince(String time);

  /// No description provided for @endSession.
  ///
  /// In tr, this message translates to:
  /// **'Oturumu bitir'**
  String get endSession;

  /// No description provided for @pillScreen.
  ///
  /// In tr, this message translates to:
  /// **'{device} ekranı görüyor'**
  String pillScreen(String device);

  /// No description provided for @pillData.
  ///
  /// In tr, this message translates to:
  /// **'{device} bağlı, ekran paylaşılmıyor'**
  String pillData(String device);

  /// No description provided for @pillEnd.
  ///
  /// In tr, this message translates to:
  /// **'Bitir'**
  String get pillEnd;

  /// No description provided for @setupTitle.
  ///
  /// In tr, this message translates to:
  /// **'Başlamak için üç adım'**
  String get setupTitle;

  /// No description provided for @setupServer.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu adresini gir'**
  String get setupServer;

  /// No description provided for @setupServerBody.
  ///
  /// In tr, this message translates to:
  /// **'Ev sunucunun Tailscale adresi.'**
  String get setupServerBody;

  /// No description provided for @setupPhoneApp.
  ///
  /// In tr, this message translates to:
  /// **'Telefona uygulamayı kur'**
  String get setupPhoneApp;

  /// No description provided for @setupPhoneAppBody.
  ///
  /// In tr, this message translates to:
  /// **'Telefonda da Tailscale açık olmalı.'**
  String get setupPhoneAppBody;

  /// No description provided for @setupPair.
  ///
  /// In tr, this message translates to:
  /// **'Telefonu eşleştir'**
  String get setupPair;

  /// No description provided for @setupPairBody.
  ///
  /// In tr, this message translates to:
  /// **'QR kodu telefonla okut ve isteği burada onayla.'**
  String get setupPairBody;

  /// No description provided for @setupEnterServer.
  ///
  /// In tr, this message translates to:
  /// **'Adresi gir'**
  String get setupEnterServer;

  /// No description provided for @pairPhone.
  ///
  /// In tr, this message translates to:
  /// **'Telefon eşleştir'**
  String get pairPhone;

  /// No description provided for @pairPhoneBody.
  ///
  /// In tr, this message translates to:
  /// **'Yeni bir telefona bu bilgisayarı kontrol etme izni ver.'**
  String get pairPhoneBody;

  /// No description provided for @pairedPhones.
  ///
  /// In tr, this message translates to:
  /// **'{count, plural, =0{Eşleşmiş telefon yok} other{{count} telefon eşleşmiş}}'**
  String pairedPhones(int count);

  /// No description provided for @receivedFiles.
  ///
  /// In tr, this message translates to:
  /// **'Gelen dosyalar'**
  String get receivedFiles;

  /// No description provided for @openFolder.
  ///
  /// In tr, this message translates to:
  /// **'Klasörü aç'**
  String get openFolder;

  /// No description provided for @pairTitle.
  ///
  /// In tr, this message translates to:
  /// **'Telefonu eşleştir'**
  String get pairTitle;

  /// No description provided for @pairStep1.
  ///
  /// In tr, this message translates to:
  /// **'Telefonda Abdy Remote Desktop\'ı aç.'**
  String get pairStep1;

  /// No description provided for @pairStep2.
  ///
  /// In tr, this message translates to:
  /// **'Yeni bilgisayar eklemeyi seç ve kodu okut.'**
  String get pairStep2;

  /// No description provided for @pairStep3.
  ///
  /// In tr, this message translates to:
  /// **'Gelen isteği bu ekranda onayla.'**
  String get pairStep3;

  /// No description provided for @pairManual.
  ///
  /// In tr, this message translates to:
  /// **'Kamera yoksa bu kodu yaz'**
  String get pairManual;

  /// No description provided for @pairServer.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu: {server}'**
  String pairServer(String server);

  /// No description provided for @pairQrLabel.
  ///
  /// In tr, this message translates to:
  /// **'Eşleştirme QR kodu'**
  String get pairQrLabel;

  /// No description provided for @pairExpiresIn.
  ///
  /// In tr, this message translates to:
  /// **'{seconds} sn geçerli'**
  String pairExpiresIn(int seconds);

  /// No description provided for @pairPreparing.
  ///
  /// In tr, this message translates to:
  /// **'Kod hazırlanıyor'**
  String get pairPreparing;

  /// No description provided for @pairApproveTitle.
  ///
  /// In tr, this message translates to:
  /// **'{device} bu bilgisayarı kontrol etmek istiyor'**
  String pairApproveTitle(String device);

  /// No description provided for @pairApproveBody.
  ///
  /// In tr, this message translates to:
  /// **'Onaylarsan bu telefon ekranını görebilir, fare ve klavyeyi kullanabilir ve dosya gönderebilir. Yalnızca kendi telefonunu onayla.'**
  String get pairApproveBody;

  /// No description provided for @pairFingerprint.
  ///
  /// In tr, this message translates to:
  /// **'Telefonun kimliği'**
  String get pairFingerprint;

  /// No description provided for @pairAlreadyPaired.
  ///
  /// In tr, this message translates to:
  /// **'Bu telefon zaten eşleşmiş. Onaylarsan eşleşme yenilenir.'**
  String get pairAlreadyPaired;

  /// No description provided for @pairApprove.
  ///
  /// In tr, this message translates to:
  /// **'Onayla'**
  String get pairApprove;

  /// No description provided for @pairDecline.
  ///
  /// In tr, this message translates to:
  /// **'Reddet'**
  String get pairDecline;

  /// No description provided for @pairDone.
  ///
  /// In tr, this message translates to:
  /// **'{device} eşleşti'**
  String pairDone(String device);

  /// No description provided for @pairDoneBody.
  ///
  /// In tr, this message translates to:
  /// **'Telefon artık bu bilgisayara bağlanabilir.'**
  String get pairDoneBody;

  /// No description provided for @pairFailedTitle.
  ///
  /// In tr, this message translates to:
  /// **'Eşleştirme tamamlanmadı'**
  String get pairFailedTitle;

  /// No description provided for @pairFailedOffline.
  ///
  /// In tr, this message translates to:
  /// **'Sunucuya bağlı değilken eşleştirme yapılamaz.'**
  String get pairFailedOffline;

  /// No description provided for @pairFailedExpired.
  ///
  /// In tr, this message translates to:
  /// **'Süre doldu. Yeni bir kodla yeniden dene.'**
  String get pairFailedExpired;

  /// No description provided for @pairFailedProof.
  ///
  /// In tr, this message translates to:
  /// **'Telefonun gönderdiği kod doğrulanamadı. Güvenlik için kod iptal edildi.'**
  String get pairFailedProof;

  /// No description provided for @pairFailedLeft.
  ///
  /// In tr, this message translates to:
  /// **'Onay telefona ulaşmadı. Eşleşme kaydedilmedi.'**
  String get pairFailedLeft;

  /// No description provided for @pairNewCode.
  ///
  /// In tr, this message translates to:
  /// **'Yeni kod'**
  String get pairNewCode;

  /// No description provided for @done.
  ///
  /// In tr, this message translates to:
  /// **'Tamam'**
  String get done;

  /// No description provided for @close.
  ///
  /// In tr, this message translates to:
  /// **'Kapat'**
  String get close;

  /// No description provided for @cancel.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In tr, this message translates to:
  /// **'Kaydet'**
  String get save;

  /// No description provided for @remove.
  ///
  /// In tr, this message translates to:
  /// **'Kaldır'**
  String get remove;

  /// No description provided for @devicesBody.
  ///
  /// In tr, this message translates to:
  /// **'Bu bilgisayarı yalnızca buradaki telefonlar kontrol edebilir.'**
  String get devicesBody;

  /// No description provided for @devicesEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz telefon yok'**
  String get devicesEmpty;

  /// No description provided for @devicesEmptyBody.
  ///
  /// In tr, this message translates to:
  /// **'Bir telefon eşleştirdiğinde burada görünür.'**
  String get devicesEmptyBody;

  /// No description provided for @devicePairedAt.
  ///
  /// In tr, this message translates to:
  /// **'{date} tarihinde eşleşti'**
  String devicePairedAt(String date);

  /// No description provided for @deviceLastSession.
  ///
  /// In tr, this message translates to:
  /// **'Son oturum: {date}'**
  String deviceLastSession(String date);

  /// No description provided for @deviceNeverConnected.
  ///
  /// In tr, this message translates to:
  /// **'Henüz bağlanmadı'**
  String get deviceNeverConnected;

  /// No description provided for @deviceConnected.
  ///
  /// In tr, this message translates to:
  /// **'Şimdi bağlı'**
  String get deviceConnected;

  /// No description provided for @revoke.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşmeyi kaldır'**
  String get revoke;

  /// No description provided for @revokeTitle.
  ///
  /// In tr, this message translates to:
  /// **'{device} kaldırılsın mı?'**
  String revokeTitle(String device);

  /// No description provided for @revokeBody.
  ///
  /// In tr, this message translates to:
  /// **'Telefon erişimini hemen kaybeder ve açık oturumu biter. Yeniden bağlanmak için baştan eşleştirmek gerekir.'**
  String get revokeBody;

  /// No description provided for @permissionsBody.
  ///
  /// In tr, this message translates to:
  /// **'Telefonların bu bilgisayarda neler yapabileceğini belirle. Bu ayarlar yalnızca buradan değişir.'**
  String get permissionsBody;

  /// No description provided for @clipboardTitle.
  ///
  /// In tr, this message translates to:
  /// **'Pano eşitleme'**
  String get clipboardTitle;

  /// No description provided for @clipboardBody.
  ///
  /// In tr, this message translates to:
  /// **'Oturum sürerken kopyalanan metin iki cihazda da olur. Parola yöneticilerinin gizlediği metinler gönderilmez.'**
  String get clipboardBody;

  /// No description provided for @receiveTitle.
  ///
  /// In tr, this message translates to:
  /// **'Gelen dosyalar'**
  String get receiveTitle;

  /// No description provided for @receiveBody.
  ///
  /// In tr, this message translates to:
  /// **'Telefondan gelen dosyalar yalnızca bu klasöre kaydedilir.'**
  String get receiveBody;

  /// No description provided for @changeFolder.
  ///
  /// In tr, this message translates to:
  /// **'Değiştir'**
  String get changeFolder;

  /// No description provided for @sharedTitle.
  ///
  /// In tr, this message translates to:
  /// **'Paylaşılan klasörler'**
  String get sharedTitle;

  /// No description provided for @sharedBody.
  ///
  /// In tr, this message translates to:
  /// **'Telefon yalnızca bu klasörlerdeki dosyaları görüp indirebilir.'**
  String get sharedBody;

  /// No description provided for @sharedEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Paylaşılan klasör yok. Telefon bilgisayardaki dosyaları göremez.'**
  String get sharedEmpty;

  /// No description provided for @addFolder.
  ///
  /// In tr, this message translates to:
  /// **'Klasör ekle'**
  String get addFolder;

  /// No description provided for @appsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Makroların açabileceği uygulamalar'**
  String get appsTitle;

  /// No description provided for @appsBody.
  ///
  /// In tr, this message translates to:
  /// **'Telefondaki makrolar yalnızca bu listedeki uygulamaları açabilir. Komut veya parametre gönderemez; yalnızca \"Site açabilir\" işaretli olanlara web adresi verebilir.'**
  String get appsBody;

  /// No description provided for @opensLinks.
  ///
  /// In tr, this message translates to:
  /// **'Site açabilir'**
  String get opensLinks;

  /// No description provided for @opensLinksBody.
  ///
  /// In tr, this message translates to:
  /// **'Makrolar bu uygulamada http ve https adresleri açabilir'**
  String get opensLinksBody;

  /// No description provided for @claudeAppBody.
  ///
  /// In tr, this message translates to:
  /// **'Makrolar Code sekmesinde yeni oturum başlatabilir'**
  String get claudeAppBody;

  /// No description provided for @appsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'İzin verilen uygulama yok. Makrolar uygulama açamaz.'**
  String get appsEmpty;

  /// No description provided for @addApp.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama seç'**
  String get addApp;

  /// No description provided for @suggestions.
  ///
  /// In tr, this message translates to:
  /// **'Hızlı ekle'**
  String get suggestions;

  /// No description provided for @appNotSupported.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca .exe uzantılı uygulamalar eklenebilir.'**
  String get appNotSupported;

  /// No description provided for @pickFolderShare.
  ///
  /// In tr, this message translates to:
  /// **'Paylaşılacak klasörü seç'**
  String get pickFolderShare;

  /// No description provided for @pickFolderReceive.
  ///
  /// In tr, this message translates to:
  /// **'Gelen dosyalar için klasör seç'**
  String get pickFolderReceive;

  /// No description provided for @pickApp.
  ///
  /// In tr, this message translates to:
  /// **'İzin verilecek uygulamayı seç'**
  String get pickApp;

  /// No description provided for @pickAppFilter.
  ///
  /// In tr, this message translates to:
  /// **'Uygulamalar'**
  String get pickAppFilter;

  /// No description provided for @appNotepad.
  ///
  /// In tr, this message translates to:
  /// **'Not Defteri'**
  String get appNotepad;

  /// No description provided for @appCalculator.
  ///
  /// In tr, this message translates to:
  /// **'Hesap Makinesi'**
  String get appCalculator;

  /// No description provided for @appExplorer.
  ///
  /// In tr, this message translates to:
  /// **'Dosya Gezgini'**
  String get appExplorer;

  /// No description provided for @settingsBody.
  ///
  /// In tr, this message translates to:
  /// **'Bu bilgisayarın bağlantısı, davranışı ve görünümü.'**
  String get settingsBody;

  /// No description provided for @settingsConnection.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı'**
  String get settingsConnection;

  /// No description provided for @serverLabel.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu adresi'**
  String get serverLabel;

  /// No description provided for @serverHint.
  ///
  /// In tr, this message translates to:
  /// **'https://sunucu.tailnet-adi.ts.net'**
  String get serverHint;

  /// No description provided for @serverHelp.
  ///
  /// In tr, this message translates to:
  /// **'Adres https olmalı. http yalnızca yerel ağdaki adreslerde kabul edilir.'**
  String get serverHelp;

  /// No description provided for @serverInvalid.
  ///
  /// In tr, this message translates to:
  /// **'Bu bir sunucu adresi değil.'**
  String get serverInvalid;

  /// No description provided for @serverInsecure.
  ///
  /// In tr, this message translates to:
  /// **'Şifresiz http yalnızca yerel ağ veya Tailscale adresleriyle kullanılabilir.'**
  String get serverInsecure;

  /// No description provided for @nameLabel.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar adı'**
  String get nameLabel;

  /// No description provided for @nameHelp.
  ///
  /// In tr, this message translates to:
  /// **'Telefonda bu adla görünür.'**
  String get nameHelp;

  /// No description provided for @nameInvalid.
  ///
  /// In tr, this message translates to:
  /// **'1 ile 64 karakter arasında bir ad yaz.'**
  String get nameInvalid;

  /// No description provided for @settingsBehavior.
  ///
  /// In tr, this message translates to:
  /// **'Çalışma'**
  String get settingsBehavior;

  /// No description provided for @keepAwakeTitle.
  ///
  /// In tr, this message translates to:
  /// **'Prizdeyken uyanık tut'**
  String get keepAwakeTitle;

  /// No description provided for @keepAwakeBody.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar prizdeyken ekran kapanmaz, uyku ve otomatik kilit devreye girmez. Kilitli bir bilgisayar telefondan yönetilemez.'**
  String get keepAwakeBody;

  /// No description provided for @autostartTitle.
  ///
  /// In tr, this message translates to:
  /// **'Windows ile başlat'**
  String get autostartTitle;

  /// No description provided for @autostartBody.
  ///
  /// In tr, this message translates to:
  /// **'Oturum açtığında arka planda çalışır.'**
  String get autostartBody;

  /// No description provided for @autostartFailed.
  ///
  /// In tr, this message translates to:
  /// **'Windows bu değişikliğe izin vermedi.'**
  String get autostartFailed;

  /// No description provided for @settingsAppearance.
  ///
  /// In tr, this message translates to:
  /// **'Görünüm'**
  String get settingsAppearance;

  /// No description provided for @languageLabel.
  ///
  /// In tr, this message translates to:
  /// **'Dil'**
  String get languageLabel;

  /// No description provided for @languageSystem.
  ///
  /// In tr, this message translates to:
  /// **'Sistem dili'**
  String get languageSystem;

  /// No description provided for @appearanceLabel.
  ///
  /// In tr, this message translates to:
  /// **'Tema'**
  String get appearanceLabel;

  /// No description provided for @appearanceSystem.
  ///
  /// In tr, this message translates to:
  /// **'Sistem'**
  String get appearanceSystem;

  /// No description provided for @appearanceLight.
  ///
  /// In tr, this message translates to:
  /// **'Açık'**
  String get appearanceLight;

  /// No description provided for @appearanceDark.
  ///
  /// In tr, this message translates to:
  /// **'Koyu'**
  String get appearanceDark;

  /// No description provided for @settingsAbout.
  ///
  /// In tr, this message translates to:
  /// **'Hakkında'**
  String get settingsAbout;

  /// No description provided for @aboutVersion.
  ///
  /// In tr, this message translates to:
  /// **'Sürüm {version}'**
  String aboutVersion(String version);

  /// No description provided for @aboutBody.
  ///
  /// In tr, this message translates to:
  /// **'Görüntü, girdi ve dosyalar telefonla bu bilgisayar arasında doğrudan ve şifreli gider. Uygulama kendi sunucundan başka hiçbir yere bağlanmaz.'**
  String get aboutBody;

  /// No description provided for @aboutFingerprint.
  ///
  /// In tr, this message translates to:
  /// **'Bu bilgisayarın kimliği'**
  String get aboutFingerprint;

  /// No description provided for @aboutLicenses.
  ///
  /// In tr, this message translates to:
  /// **'Açık kaynak lisansları'**
  String get aboutLicenses;

  /// No description provided for @aboutLog.
  ///
  /// In tr, this message translates to:
  /// **'Son olaylar'**
  String get aboutLog;

  /// No description provided for @aboutLogBody.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca durum ve hata kodları tutulur. Yazdıkların, pano ve dosya adları kaydedilmez.'**
  String get aboutLogBody;

  /// No description provided for @aboutLogEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt yok.'**
  String get aboutLogEmpty;

  /// No description provided for @trayOpen.
  ///
  /// In tr, this message translates to:
  /// **'Aç'**
  String get trayOpen;

  /// No description provided for @trayQuit.
  ///
  /// In tr, this message translates to:
  /// **'Çıkış'**
  String get trayQuit;

  /// No description provided for @closeHintTitle.
  ///
  /// In tr, this message translates to:
  /// **'Arka planda çalışmaya devam ediyor'**
  String get closeHintTitle;

  /// No description provided for @closeHintBody.
  ///
  /// In tr, this message translates to:
  /// **'Tamamen kapatmak için bildirim alanındaki simgeye sağ tıklayıp Çıkış\'ı seç.'**
  String get closeHintBody;

  /// No description provided for @filesReceivedTitle.
  ///
  /// In tr, this message translates to:
  /// **'Dosya alındı'**
  String get filesReceivedTitle;

  /// No description provided for @filesReceivedBody.
  ///
  /// In tr, this message translates to:
  /// **'{others, plural, =0{{name}} other{{name} ve {others} dosya daha}}'**
  String filesReceivedBody(int others, String name);

  /// No description provided for @monitorName.
  ///
  /// In tr, this message translates to:
  /// **'Ekran {number}'**
  String monitorName(int number);

  /// No description provided for @unnamedPhone.
  ///
  /// In tr, this message translates to:
  /// **'Adsız telefon'**
  String get unnamedPhone;

  /// No description provided for @pairFailedSession.
  ///
  /// In tr, this message translates to:
  /// **'Bir telefon bağlıyken yeni telefon eşleştirilemez. Bağlı telefon bu penceredeki düğmelere basabilir. Önce oturumu bitir.'**
  String get pairFailedSession;

  /// No description provided for @pairApproveBlocked.
  ///
  /// In tr, this message translates to:
  /// **'Bir telefon bağlıyken onay verilemez, çünkü onay düğmesine o telefon basmış olabilir. Önce oturumu bitir.'**
  String get pairApproveBlocked;

  /// No description provided for @permissionsBlockedTitle.
  ///
  /// In tr, this message translates to:
  /// **'İzinler oturum sürerken değiştirilemez'**
  String get permissionsBlockedTitle;

  /// No description provided for @permissionsBlockedBody.
  ///
  /// In tr, this message translates to:
  /// **'Bağlı telefon bu penceredeki düğmelere basabilir ve kendi yetkisini artırabilir. Değişiklik için önce oturumu bitir.'**
  String get permissionsBlockedBody;
}

class _L10nDelegate extends LocalizationsDelegate<L10n> {
  const _L10nDelegate();

  @override
  Future<L10n> load(Locale locale) {
    return SynchronousFuture<L10n>(lookupL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_L10nDelegate old) => false;
}

L10n lookupL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return L10nEn();
    case 'tr':
      return L10nTr();
  }

  throw FlutterError(
    'L10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
