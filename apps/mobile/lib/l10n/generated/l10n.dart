import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'l10n_en.dart';
import 'l10n_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L10n
/// returned by `L10n.of(context)`.
///
/// Applications need to include `L10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/l10n.dart';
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
  static const List<Locale> supportedLocales = <Locale>[Locale('tr'), Locale('en')];

  /// No description provided for @about.
  ///
  /// In tr, this message translates to:
  /// **'Hakkında'**
  String get about;

  /// No description provided for @aboutApp.
  ///
  /// In tr, this message translates to:
  /// **'Sürüm, gizlilik ve lisanslar'**
  String get aboutApp;

  /// No description provided for @aboutText.
  ///
  /// In tr, this message translates to:
  /// **'Windows bilgisayarını telefondan yönetmek için kişisel bir uzak masaüstü. Mobile Programming dersi projesidir.'**
  String get aboutText;

  /// No description provided for @add.
  ///
  /// In tr, this message translates to:
  /// **'Ekle'**
  String get add;

  /// No description provided for @addComputer.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar ekle'**
  String get addComputer;

  /// No description provided for @addShortcut.
  ///
  /// In tr, this message translates to:
  /// **'Tuş ekle'**
  String get addShortcut;

  /// No description provided for @addTemplates.
  ///
  /// In tr, this message translates to:
  /// **'Hazır makroları ekle'**
  String get addTemplates;

  /// No description provided for @agoDays.
  ///
  /// In tr, this message translates to:
  /// **'{days} gün önce'**
  String agoDays(int days);

  /// No description provided for @agoHours.
  ///
  /// In tr, this message translates to:
  /// **'{hours} sa önce'**
  String agoHours(int hours);

  /// No description provided for @agoMinutes.
  ///
  /// In tr, this message translates to:
  /// **'{minutes} dk önce'**
  String agoMinutes(int minutes);

  /// No description provided for @agoNow.
  ///
  /// In tr, this message translates to:
  /// **'az önce'**
  String get agoNow;

  /// No description provided for @airMouseHelp.
  ///
  /// In tr, this message translates to:
  /// **'Telefonu kumanda gibi kullan'**
  String get airMouseHelp;

  /// No description provided for @airMouseHold.
  ///
  /// In tr, this message translates to:
  /// **'Basılı tut ve telefonu çevir'**
  String get airMouseHold;

  /// No description provided for @airMouseMoving.
  ///
  /// In tr, this message translates to:
  /// **'İmleç hareket ediyor'**
  String get airMouseMoving;

  /// No description provided for @airMouseNoSensor.
  ///
  /// In tr, this message translates to:
  /// **'Bu telefonda jiroskop yok. Tuşlar ve kaydırma şeridi yine de çalışır.'**
  String get airMouseNoSensor;

  /// No description provided for @airMouseSensitivity.
  ///
  /// In tr, this message translates to:
  /// **'Air mouse hassasiyeti'**
  String get airMouseSensitivity;

  /// No description provided for @airMouseTitle.
  ///
  /// In tr, this message translates to:
  /// **'Air mouse'**
  String get airMouseTitle;

  /// No description provided for @allComputers.
  ///
  /// In tr, this message translates to:
  /// **'Tümü'**
  String get allComputers;

  /// No description provided for @androidKeyboard.
  ///
  /// In tr, this message translates to:
  /// **'Android klavyesi'**
  String get androidKeyboard;

  /// No description provided for @androidKeyboardHelp.
  ///
  /// In tr, this message translates to:
  /// **'Kaydırarak yazma, öneri ve emoji için. Ekranın yarısını kaplar'**
  String get androidKeyboardHelp;

  /// No description provided for @appLock.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama kilidi'**
  String get appLock;

  /// No description provided for @appLockHelp.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama açılırken ve arka planda 1 dakika kaldıktan sonra parmak izi, yüz ya da PIN ister'**
  String get appLockHelp;

  /// No description provided for @appName.
  ///
  /// In tr, this message translates to:
  /// **'Abdy Remote'**
  String get appName;

  /// No description provided for @approveAll.
  ///
  /// In tr, this message translates to:
  /// **'{count} kaydın hepsini ekle'**
  String approveAll(int count);

  /// No description provided for @backAgainToEnd.
  ///
  /// In tr, this message translates to:
  /// **'Oturumu bitirmek için bir kez daha geri git'**
  String get backAgainToEnd;

  /// No description provided for @battery.
  ///
  /// In tr, this message translates to:
  /// **'Pil'**
  String get battery;

  /// No description provided for @batteryCharging.
  ///
  /// In tr, this message translates to:
  /// **'Pil {percent}, şarjda'**
  String batteryCharging(String percent);

  /// No description provided for @batteryLevel.
  ///
  /// In tr, this message translates to:
  /// **'Pil {percent}'**
  String batteryLevel(String percent);

  /// No description provided for @batteryLow.
  ///
  /// In tr, this message translates to:
  /// **'Pil azaldı'**
  String get batteryLow;

  /// No description provided for @browseFiles.
  ///
  /// In tr, this message translates to:
  /// **'PC dosyalarına göz at'**
  String get browseFiles;

  /// No description provided for @browseFilesOff.
  ///
  /// In tr, this message translates to:
  /// **'PC uygulamasında paylaşılan klasör yok'**
  String get browseFilesOff;

  /// No description provided for @cameraDeniedText.
  ///
  /// In tr, this message translates to:
  /// **'QR kodu okumak için kamera gerekli. İzni ayarlardan verebilir ya da kodu elle girebilirsin.'**
  String get cameraDeniedText;

  /// No description provided for @cameraDeniedTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kamera izni yok'**
  String get cameraDeniedTitle;

  /// No description provided for @cameraErrorText.
  ///
  /// In tr, this message translates to:
  /// **'Kamera açılamadı. Başka bir uygulama kullanıyor olabilir.'**
  String get cameraErrorText;

  /// No description provided for @cameraErrorTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kamera kullanılamıyor'**
  String get cameraErrorTitle;

  /// No description provided for @cancelTransfer.
  ///
  /// In tr, this message translates to:
  /// **'Aktarımı iptal et'**
  String get cancelTransfer;

  /// No description provided for @charging.
  ///
  /// In tr, this message translates to:
  /// **'Şarj oluyor'**
  String get charging;

  /// No description provided for @chooseKeys.
  ///
  /// In tr, this message translates to:
  /// **'Tuş seç'**
  String get chooseKeys;

  /// No description provided for @claudeEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Boş oturum'**
  String get claudeEmpty;

  /// No description provided for @claudeMacroHelp.
  ///
  /// In tr, this message translates to:
  /// **'Code sekmesinde yeni oturum, istersen hazır metinle'**
  String get claudeMacroHelp;

  /// No description provided for @claudePrompt.
  ///
  /// In tr, this message translates to:
  /// **'Başlangıç metni'**
  String get claudePrompt;

  /// No description provided for @claudeSend.
  ///
  /// In tr, this message translates to:
  /// **'Yazıp gönder'**
  String get claudeSend;

  /// No description provided for @claudeSendHelp.
  ///
  /// In tr, this message translates to:
  /// **'Kapalıyken metin yazılır, göndermeyi sen yaparsın'**
  String get claudeSendHelp;

  /// No description provided for @clearList.
  ///
  /// In tr, this message translates to:
  /// **'Listeyi temizle'**
  String get clearList;

  /// No description provided for @clipboardEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Telefonun panosunda metin yok'**
  String get clipboardEmpty;

  /// No description provided for @clipboardOffOnPc.
  ///
  /// In tr, this message translates to:
  /// **'Pano paylaşımı PC uygulamasında kapalı'**
  String get clipboardOffOnPc;

  /// No description provided for @clipboardOffer.
  ///
  /// In tr, this message translates to:
  /// **'PC\'de metin kopyalandı'**
  String get clipboardOffer;

  /// No description provided for @clipboardSend.
  ///
  /// In tr, this message translates to:
  /// **'Telefon panosunu PC\'ye gönder'**
  String get clipboardSend;

  /// No description provided for @clipboardSent.
  ///
  /// In tr, this message translates to:
  /// **'Pano gönderildi'**
  String get clipboardSent;

  /// No description provided for @clipboardSync.
  ///
  /// In tr, this message translates to:
  /// **'Panoyu eşitle'**
  String get clipboardSync;

  /// No description provided for @clipboardSyncHelp.
  ///
  /// In tr, this message translates to:
  /// **'Oturum sırasında kopyaladığın metni iki cihazda da yapıştırabilirsin'**
  String get clipboardSyncHelp;

  /// No description provided for @clipboardTooLong.
  ///
  /// In tr, this message translates to:
  /// **'Panodaki metin gönderilemeyecek kadar uzun'**
  String get clipboardTooLong;

  /// No description provided for @close.
  ///
  /// In tr, this message translates to:
  /// **'Kapat'**
  String get close;

  /// No description provided for @closeTools.
  ///
  /// In tr, this message translates to:
  /// **'Araçları gizle'**
  String get closeTools;

  /// No description provided for @colorBlue.
  ///
  /// In tr, this message translates to:
  /// **'Mavi'**
  String get colorBlue;

  /// No description provided for @colorGreen.
  ///
  /// In tr, this message translates to:
  /// **'Yeşil'**
  String get colorGreen;

  /// No description provided for @colorOrange.
  ///
  /// In tr, this message translates to:
  /// **'Turuncu'**
  String get colorOrange;

  /// No description provided for @colorSlate.
  ///
  /// In tr, this message translates to:
  /// **'Gri'**
  String get colorSlate;

  /// No description provided for @colorTeal.
  ///
  /// In tr, this message translates to:
  /// **'Çam yeşili'**
  String get colorTeal;

  /// No description provided for @colorViolet.
  ///
  /// In tr, this message translates to:
  /// **'Mor'**
  String get colorViolet;

  /// No description provided for @computer.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar'**
  String get computer;

  /// No description provided for @connect.
  ///
  /// In tr, this message translates to:
  /// **'Bağlan'**
  String get connect;

  /// No description provided for @connectingTo.
  ///
  /// In tr, this message translates to:
  /// **'Bağlanılıyor: {name}'**
  String connectingTo(String name);

  /// No description provided for @connectionLocal.
  ///
  /// In tr, this message translates to:
  /// **'Yerel ağ'**
  String get connectionLocal;

  /// No description provided for @connectionUnknown.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı türü bilinmiyor'**
  String get connectionUnknown;

  /// No description provided for @connectionWaiting.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı bekleniyor'**
  String get connectionWaiting;

  /// No description provided for @continueWithoutLock.
  ///
  /// In tr, this message translates to:
  /// **'Kilitsiz devam et'**
  String get continueWithoutLock;

  /// No description provided for @copy.
  ///
  /// In tr, this message translates to:
  /// **'Kopyala'**
  String get copy;

  /// No description provided for @cpu.
  ///
  /// In tr, this message translates to:
  /// **'İşlemci'**
  String get cpu;

  /// No description provided for @cpuLevel.
  ///
  /// In tr, this message translates to:
  /// **'İşlemci {percent}'**
  String cpuLevel(String percent);

  /// No description provided for @databaseErrorText.
  ///
  /// In tr, this message translates to:
  /// **'Telefonda boş yer kaldığından emin olup uygulamayı yeniden aç.'**
  String get databaseErrorText;

  /// No description provided for @databaseErrorTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kayıtlar okunamadı'**
  String get databaseErrorTitle;

  /// No description provided for @defaultQuality.
  ///
  /// In tr, this message translates to:
  /// **'Varsayılan görüntü kalitesi'**
  String get defaultQuality;

  /// No description provided for @delaySeconds.
  ///
  /// In tr, this message translates to:
  /// **'{value} sn'**
  String delaySeconds(String value);

  /// No description provided for @delete.
  ///
  /// In tr, this message translates to:
  /// **'Sil'**
  String get delete;

  /// No description provided for @deleteMacroText.
  ///
  /// In tr, this message translates to:
  /// **'Makro bu telefondan ve sunucudaki yedekten silinir.'**
  String get deleteMacroText;

  /// No description provided for @deleteMacroTitle.
  ///
  /// In tr, this message translates to:
  /// **'“{name}” silinsin mi?'**
  String deleteMacroTitle(String name);

  /// No description provided for @deviceFingerprint.
  ///
  /// In tr, this message translates to:
  /// **'Bu telefonun parmak izi'**
  String get deviceFingerprint;

  /// No description provided for @discard.
  ///
  /// In tr, this message translates to:
  /// **'Kaydetmeden çık'**
  String get discard;

  /// No description provided for @discardText.
  ///
  /// In tr, this message translates to:
  /// **'Şimdi çıkarsan yaptığın değişiklikler kaybolur.'**
  String get discardText;

  /// No description provided for @discardTitle.
  ///
  /// In tr, this message translates to:
  /// **'Değişiklikler kaydedilmedi'**
  String get discardTitle;

  /// No description provided for @disk.
  ///
  /// In tr, this message translates to:
  /// **'Disk'**
  String get disk;

  /// No description provided for @diskFree.
  ///
  /// In tr, this message translates to:
  /// **'{size} boş'**
  String diskFree(String size);

  /// No description provided for @diskFull.
  ///
  /// In tr, this message translates to:
  /// **'Disk neredeyse dolu'**
  String get diskFull;

  /// No description provided for @done.
  ///
  /// In tr, this message translates to:
  /// **'Tamam'**
  String get done;

  /// No description provided for @download.
  ///
  /// In tr, this message translates to:
  /// **'İndirme'**
  String get download;

  /// No description provided for @downloadFile.
  ///
  /// In tr, this message translates to:
  /// **'İndir'**
  String get downloadFile;

  /// No description provided for @downloadQueued.
  ///
  /// In tr, this message translates to:
  /// **'İndiriliyor: {name}'**
  String downloadQueued(String name);

  /// No description provided for @durationDays.
  ///
  /// In tr, this message translates to:
  /// **'{days} gün {hours} sa'**
  String durationDays(int days, int hours);

  /// No description provided for @durationHours.
  ///
  /// In tr, this message translates to:
  /// **'{hours} sa {minutes} dk'**
  String durationHours(int hours, int minutes);

  /// No description provided for @durationMinutes.
  ///
  /// In tr, this message translates to:
  /// **'{minutes} dk'**
  String durationMinutes(int minutes);

  /// No description provided for @durationSeconds.
  ///
  /// In tr, this message translates to:
  /// **'{seconds} sn'**
  String durationSeconds(int seconds);

  /// No description provided for @edit.
  ///
  /// In tr, this message translates to:
  /// **'Düzenle'**
  String get edit;

  /// No description provided for @editMacro.
  ///
  /// In tr, this message translates to:
  /// **'Makroyu düzenle'**
  String get editMacro;

  /// No description provided for @editShortcuts.
  ///
  /// In tr, this message translates to:
  /// **'Kısayol tuşları'**
  String get editShortcuts;

  /// No description provided for @editShortcutsHelp.
  ///
  /// In tr, this message translates to:
  /// **'Sıralamak için sağdaki tutamaçtan sürükle. Düzen bu bilgisayara özeldir ve yedeklenir.'**
  String get editShortcutsHelp;

  /// No description provided for @emptyMacro.
  ///
  /// In tr, this message translates to:
  /// **'Adım adım makro'**
  String get emptyMacro;

  /// No description provided for @emptyMacroHelp.
  ///
  /// In tr, this message translates to:
  /// **'Tuş, metin, uygulama, medya ve bekleme'**
  String get emptyMacroHelp;

  /// No description provided for @enterByHand.
  ///
  /// In tr, this message translates to:
  /// **'Kodu elle gir'**
  String get enterByHand;

  /// No description provided for @filesAndClipboard.
  ///
  /// In tr, this message translates to:
  /// **'Dosya ve pano'**
  String get filesAndClipboard;

  /// No description provided for @filesQueued.
  ///
  /// In tr, this message translates to:
  /// **'{count} dosya gönderiliyor: {name}'**
  String filesQueued(int count, String name);

  /// No description provided for @filesRefusedTitle.
  ///
  /// In tr, this message translates to:
  /// **'{count} dosya gönderilemiyor'**
  String filesRefusedTitle(int count);

  /// No description provided for @firstFrame.
  ///
  /// In tr, this message translates to:
  /// **'ilk kare {time}'**
  String firstFrame(String time);

  /// No description provided for @folderEmptyText.
  ///
  /// In tr, this message translates to:
  /// **'Bu klasörde gösterilecek dosya yok.'**
  String get folderEmptyText;

  /// No description provided for @folderEmptyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Klasör boş'**
  String get folderEmptyTitle;

  /// No description provided for @folderErrorText.
  ///
  /// In tr, this message translates to:
  /// **'Klasör taşınmış, silinmiş ya da paylaşımdan kaldırılmış olabilir.'**
  String get folderErrorText;

  /// No description provided for @folderErrorTitle.
  ///
  /// In tr, this message translates to:
  /// **'Klasör açılamadı'**
  String get folderErrorTitle;

  /// No description provided for @folderForbidden.
  ///
  /// In tr, this message translates to:
  /// **'Bu klasör paylaşılmıyor.'**
  String get folderForbidden;

  /// No description provided for @folderTruncated.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca ilk {count} öğe gösteriliyor.'**
  String folderTruncated(int count);

  /// No description provided for @followPhone.
  ///
  /// In tr, this message translates to:
  /// **'Telefonla aynı'**
  String get followPhone;

  /// No description provided for @gestureDrag.
  ///
  /// In tr, this message translates to:
  /// **'Tek parmakla sürükle'**
  String get gestureDrag;

  /// No description provided for @gestureGuide.
  ///
  /// In tr, this message translates to:
  /// **'Dokunma rehberi'**
  String get gestureGuide;

  /// No description provided for @gestureLongPress.
  ///
  /// In tr, this message translates to:
  /// **'Basılı tut'**
  String get gestureLongPress;

  /// No description provided for @gestureMovesCursor.
  ///
  /// In tr, this message translates to:
  /// **'İmleci taşır'**
  String get gestureMovesCursor;

  /// No description provided for @gesturePinch.
  ///
  /// In tr, this message translates to:
  /// **'İki parmakla aç ya da kapat'**
  String get gesturePinch;

  /// No description provided for @gestureScrolls.
  ///
  /// In tr, this message translates to:
  /// **'Kaydırır'**
  String get gestureScrolls;

  /// No description provided for @gestureScrollsOrPans.
  ///
  /// In tr, this message translates to:
  /// **'Kaydırır, yakınken görünümü taşır'**
  String get gestureScrollsOrPans;

  /// No description provided for @gestureSelects.
  ///
  /// In tr, this message translates to:
  /// **'Seçer ya da taşır'**
  String get gestureSelects;

  /// No description provided for @gestureTap.
  ///
  /// In tr, this message translates to:
  /// **'Tek parmakla dokun'**
  String get gestureTap;

  /// No description provided for @gestureTapDrag.
  ///
  /// In tr, this message translates to:
  /// **'Dokun, hemen ardından basıp sürükle'**
  String get gestureTapDrag;

  /// No description provided for @gestureThreeTap.
  ///
  /// In tr, this message translates to:
  /// **'Üç parmakla dokun'**
  String get gestureThreeTap;

  /// No description provided for @gestureTwoDrag.
  ///
  /// In tr, this message translates to:
  /// **'İki parmakla sürükle'**
  String get gestureTwoDrag;

  /// No description provided for @gestureTwoTap.
  ///
  /// In tr, this message translates to:
  /// **'İki parmakla dokun'**
  String get gestureTwoTap;

  /// No description provided for @gestureZooms.
  ///
  /// In tr, this message translates to:
  /// **'Yakınlaştırır'**
  String get gestureZooms;

  /// No description provided for @goToList.
  ///
  /// In tr, this message translates to:
  /// **'Listeye dön'**
  String get goToList;

  /// No description provided for @haptics.
  ///
  /// In tr, this message translates to:
  /// **'Titreşim'**
  String get haptics;

  /// No description provided for @history.
  ///
  /// In tr, this message translates to:
  /// **'Geçmiş'**
  String get history;

  /// No description provided for @historyEmptyText.
  ///
  /// In tr, this message translates to:
  /// **'Bir bilgisayara bağlandığında süre, bağlantı türü ve gecikme burada görünür.'**
  String get historyEmptyText;

  /// No description provided for @historyEmptyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Henüz oturum yok'**
  String get historyEmptyTitle;

  /// No description provided for @iconBolt.
  ///
  /// In tr, this message translates to:
  /// **'Şimşek'**
  String get iconBolt;

  /// No description provided for @iconCode.
  ///
  /// In tr, this message translates to:
  /// **'Kod'**
  String get iconCode;

  /// No description provided for @iconDesktop.
  ///
  /// In tr, this message translates to:
  /// **'Masaüstü'**
  String get iconDesktop;

  /// No description provided for @iconFolder.
  ///
  /// In tr, this message translates to:
  /// **'Klasör'**
  String get iconFolder;

  /// No description provided for @iconKeyboard.
  ///
  /// In tr, this message translates to:
  /// **'Klavye'**
  String get iconKeyboard;

  /// No description provided for @iconLock.
  ///
  /// In tr, this message translates to:
  /// **'Kilit'**
  String get iconLock;

  /// No description provided for @iconMail.
  ///
  /// In tr, this message translates to:
  /// **'Posta'**
  String get iconMail;

  /// No description provided for @iconNext.
  ///
  /// In tr, this message translates to:
  /// **'İleri'**
  String get iconNext;

  /// No description provided for @iconPlay.
  ///
  /// In tr, this message translates to:
  /// **'Oynat'**
  String get iconPlay;

  /// No description provided for @iconPrevious.
  ///
  /// In tr, this message translates to:
  /// **'Geri'**
  String get iconPrevious;

  /// No description provided for @iconScreenshot.
  ///
  /// In tr, this message translates to:
  /// **'Ekran görüntüsü'**
  String get iconScreenshot;

  /// No description provided for @iconStar.
  ///
  /// In tr, this message translates to:
  /// **'Yıldız'**
  String get iconStar;

  /// No description provided for @iconText.
  ///
  /// In tr, this message translates to:
  /// **'Metin'**
  String get iconText;

  /// No description provided for @iconVideo.
  ///
  /// In tr, this message translates to:
  /// **'Kamera'**
  String get iconVideo;

  /// No description provided for @iconVolume.
  ///
  /// In tr, this message translates to:
  /// **'Ses'**
  String get iconVolume;

  /// No description provided for @iconWeb.
  ///
  /// In tr, this message translates to:
  /// **'Web'**
  String get iconWeb;

  /// No description provided for @keep.
  ///
  /// In tr, this message translates to:
  /// **'Sakla'**
  String get keep;

  /// No description provided for @keepEditing.
  ///
  /// In tr, this message translates to:
  /// **'Düzenlemeye devam et'**
  String get keepEditing;

  /// No description provided for @keepMine.
  ///
  /// In tr, this message translates to:
  /// **'Benimkini koru'**
  String get keepMine;

  /// No description provided for @keyActive.
  ///
  /// In tr, this message translates to:
  /// **'{key}, sonraki tuş için basılı'**
  String keyActive(String key);

  /// No description provided for @keyBackspace.
  ///
  /// In tr, this message translates to:
  /// **'Geri sil'**
  String get keyBackspace;

  /// No description provided for @keyDelete.
  ///
  /// In tr, this message translates to:
  /// **'Sil'**
  String get keyDelete;

  /// No description provided for @keyDown.
  ///
  /// In tr, this message translates to:
  /// **'Aşağı ok'**
  String get keyDown;

  /// No description provided for @keyLeft.
  ///
  /// In tr, this message translates to:
  /// **'Sol ok'**
  String get keyLeft;

  /// No description provided for @keyLocked.
  ///
  /// In tr, this message translates to:
  /// **'{key}, kilitli'**
  String keyLocked(String key);

  /// No description provided for @keyRight.
  ///
  /// In tr, this message translates to:
  /// **'Sağ ok'**
  String get keyRight;

  /// No description provided for @keyUp.
  ///
  /// In tr, this message translates to:
  /// **'Yukarı ok'**
  String get keyUp;

  /// No description provided for @keyboardHide.
  ///
  /// In tr, this message translates to:
  /// **'Klavyeyi kapat'**
  String get keyboardHide;

  /// No description provided for @keyboardLetters.
  ///
  /// In tr, this message translates to:
  /// **'Harfler'**
  String get keyboardLetters;

  /// No description provided for @keyboardOpacity.
  ///
  /// In tr, this message translates to:
  /// **'Klavye koyuluğu'**
  String get keyboardOpacity;

  /// No description provided for @keyboardShift.
  ///
  /// In tr, this message translates to:
  /// **'Büyük harf'**
  String get keyboardShift;

  /// No description provided for @keyboardSymbols.
  ///
  /// In tr, this message translates to:
  /// **'Simgeler'**
  String get keyboardSymbols;

  /// No description provided for @keysDigits.
  ///
  /// In tr, this message translates to:
  /// **'Rakamlar'**
  String get keysDigits;

  /// No description provided for @keysFunction.
  ///
  /// In tr, this message translates to:
  /// **'Fonksiyon tuşları'**
  String get keysFunction;

  /// No description provided for @keysLetters.
  ///
  /// In tr, this message translates to:
  /// **'Harfler'**
  String get keysLetters;

  /// No description provided for @keysSigns.
  ///
  /// In tr, this message translates to:
  /// **'İşaretler'**
  String get keysSigns;

  /// No description provided for @keysSpecial.
  ///
  /// In tr, this message translates to:
  /// **'Özel tuşlar'**
  String get keysSpecial;

  /// No description provided for @language.
  ///
  /// In tr, this message translates to:
  /// **'Dil'**
  String get language;

  /// No description provided for @lastKnownValues.
  ///
  /// In tr, this message translates to:
  /// **'Son bilinen değerler, {ago}'**
  String lastKnownValues(String ago);

  /// No description provided for @leftClick.
  ///
  /// In tr, this message translates to:
  /// **'Sol tık'**
  String get leftClick;

  /// No description provided for @licenses.
  ///
  /// In tr, this message translates to:
  /// **'Açık kaynak lisansları'**
  String get licenses;

  /// No description provided for @lock.
  ///
  /// In tr, this message translates to:
  /// **'Kilitle'**
  String get lock;

  /// No description provided for @lockDone.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar kilitlendi'**
  String get lockDone;

  /// No description provided for @lockText.
  ///
  /// In tr, this message translates to:
  /// **'Kilit ekranı uzaktan açılamaz. Bilgisayarı yeniden kullanmak için başına gitmen gerekir.'**
  String get lockText;

  /// No description provided for @lockTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar kilitlensin mi?'**
  String get lockTitle;

  /// No description provided for @lockedOutText.
  ///
  /// In tr, this message translates to:
  /// **'Çok fazla deneme yapıldı. Biraz bekle ve yeniden dene.'**
  String get lockedOutText;

  /// No description provided for @lockedText.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayarların yalnızca sana açık.'**
  String get lockedText;

  /// No description provided for @lockedTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kilitli'**
  String get lockedTitle;

  /// No description provided for @macroAppFailed.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama açılamadı'**
  String get macroAppFailed;

  /// No description provided for @macroAppNotAllowed.
  ///
  /// In tr, this message translates to:
  /// **'Bu uygulama PC\'deki izin listesinde yok'**
  String get macroAppNotAllowed;

  /// No description provided for @macroAppNotInFront.
  ///
  /// In tr, this message translates to:
  /// **'Uygulamanın penceresi öne gelmedi, tuşlar gönderilmedi'**
  String get macroAppNotInFront;

  /// No description provided for @macroBusy.
  ///
  /// In tr, this message translates to:
  /// **'Başka bir makro çalışıyor'**
  String get macroBusy;

  /// No description provided for @macroCancelled.
  ///
  /// In tr, this message translates to:
  /// **'Makro durduruldu'**
  String get macroCancelled;

  /// No description provided for @macroFailed.
  ///
  /// In tr, this message translates to:
  /// **'çalışmadı ({code})'**
  String macroFailed(String code);

  /// No description provided for @macroNameHint.
  ///
  /// In tr, this message translates to:
  /// **'Örneğin: Sonraki slayt'**
  String get macroNameHint;

  /// No description provided for @macroSafety.
  ///
  /// In tr, this message translates to:
  /// **'Makrolar yalnızca tuşlara basar, metin yazar ve PC\'de izin verdiğin uygulamaları ve onlarda web sitelerini açar.'**
  String get macroSafety;

  /// No description provided for @macroTooLong.
  ///
  /// In tr, this message translates to:
  /// **'Bu makro yedeklenemeyecek kadar uzun. Metinleri kısalt ya da makroyu ikiye böl.'**
  String get macroTooLong;

  /// No description provided for @macros.
  ///
  /// In tr, this message translates to:
  /// **'Makrolar'**
  String get macros;

  /// No description provided for @macrosEmptyText.
  ///
  /// In tr, this message translates to:
  /// **'Tek dokunuşla tuş dizisi çalıştır ya da uygulama aç. Hazır bir setle başlayabilirsin.'**
  String get macrosEmptyText;

  /// No description provided for @macrosEmptyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Henüz makro yok'**
  String get macrosEmptyTitle;

  /// No description provided for @meaningCopy.
  ///
  /// In tr, this message translates to:
  /// **'Kopyala'**
  String get meaningCopy;

  /// No description provided for @meaningCut.
  ///
  /// In tr, this message translates to:
  /// **'Kes'**
  String get meaningCut;

  /// No description provided for @meaningPaste.
  ///
  /// In tr, this message translates to:
  /// **'Yapıştır'**
  String get meaningPaste;

  /// No description provided for @meaningRefresh.
  ///
  /// In tr, this message translates to:
  /// **'Yenile'**
  String get meaningRefresh;

  /// No description provided for @meaningSave.
  ///
  /// In tr, this message translates to:
  /// **'Kaydet'**
  String get meaningSave;

  /// No description provided for @meaningShowDesktop.
  ///
  /// In tr, this message translates to:
  /// **'Masaüstünü göster'**
  String get meaningShowDesktop;

  /// No description provided for @meaningSwitchWindow.
  ///
  /// In tr, this message translates to:
  /// **'Pencere değiştir'**
  String get meaningSwitchWindow;

  /// No description provided for @meaningTaskManager.
  ///
  /// In tr, this message translates to:
  /// **'Görev Yöneticisi'**
  String get meaningTaskManager;

  /// No description provided for @meaningUndo.
  ///
  /// In tr, this message translates to:
  /// **'Geri al'**
  String get meaningUndo;

  /// No description provided for @mediaMute.
  ///
  /// In tr, this message translates to:
  /// **'Sesi kapat ya da aç'**
  String get mediaMute;

  /// No description provided for @mediaNext.
  ///
  /// In tr, this message translates to:
  /// **'Sonraki'**
  String get mediaNext;

  /// No description provided for @mediaPlayPause.
  ///
  /// In tr, this message translates to:
  /// **'Oynat ya da duraklat'**
  String get mediaPlayPause;

  /// No description provided for @mediaPrevious.
  ///
  /// In tr, this message translates to:
  /// **'Önceki'**
  String get mediaPrevious;

  /// No description provided for @mediaStop.
  ///
  /// In tr, this message translates to:
  /// **'Durdur'**
  String get mediaStop;

  /// No description provided for @mediaVolumeDown.
  ///
  /// In tr, this message translates to:
  /// **'Sesi azalt'**
  String get mediaVolumeDown;

  /// No description provided for @mediaVolumeUp.
  ///
  /// In tr, this message translates to:
  /// **'Sesi artır'**
  String get mediaVolumeUp;

  /// No description provided for @middleClick.
  ///
  /// In tr, this message translates to:
  /// **'Orta tık'**
  String get middleClick;

  /// No description provided for @milliseconds.
  ///
  /// In tr, this message translates to:
  /// **'{ms} ms'**
  String milliseconds(int ms);

  /// No description provided for @modeButton.
  ///
  /// In tr, this message translates to:
  /// **'İmleç modu: {mode}'**
  String modeButton(String mode);

  /// No description provided for @modeChanged.
  ///
  /// In tr, this message translates to:
  /// **'{mode} modu'**
  String modeChanged(String mode);

  /// No description provided for @modeTouch.
  ///
  /// In tr, this message translates to:
  /// **'Dokunma'**
  String get modeTouch;

  /// No description provided for @modeTouchHelp.
  ///
  /// In tr, this message translates to:
  /// **'Uzak ekrana parmağınla doğrudan dokunursun.'**
  String get modeTouchHelp;

  /// No description provided for @modeTrackpad.
  ///
  /// In tr, this message translates to:
  /// **'Trackpad'**
  String get modeTrackpad;

  /// No description provided for @modeTrackpadHelp.
  ///
  /// In tr, this message translates to:
  /// **'Ekran bir dizüstünün trackpad\'i gibi çalışır; imleç parmağının hareketini izler.'**
  String get modeTrackpadHelp;

  /// No description provided for @modifierKeys.
  ///
  /// In tr, this message translates to:
  /// **'Basılı tutulan tuşlar'**
  String get modifierKeys;

  /// No description provided for @monitor.
  ///
  /// In tr, this message translates to:
  /// **'Monitör'**
  String get monitor;

  /// No description provided for @moreActionsFor.
  ///
  /// In tr, this message translates to:
  /// **'Diğer işlemler: {name}'**
  String moreActionsFor(String name);

  /// No description provided for @mute.
  ///
  /// In tr, this message translates to:
  /// **'Sesi kapat'**
  String get mute;

  /// No description provided for @name.
  ///
  /// In tr, this message translates to:
  /// **'Ad'**
  String get name;

  /// No description provided for @naturalScroll.
  ///
  /// In tr, this message translates to:
  /// **'Doğal kaydırma'**
  String get naturalScroll;

  /// No description provided for @naturalScrollHelp.
  ///
  /// In tr, this message translates to:
  /// **'İçerik parmaklarınla aynı yöne gider'**
  String get naturalScrollHelp;

  /// No description provided for @networkEthernet.
  ///
  /// In tr, this message translates to:
  /// **'Kablolu ağ'**
  String get networkEthernet;

  /// No description provided for @networkNone.
  ///
  /// In tr, this message translates to:
  /// **'Ağ yok'**
  String get networkNone;

  /// No description provided for @networkOther.
  ///
  /// In tr, this message translates to:
  /// **'Diğer ağ'**
  String get networkOther;

  /// No description provided for @newMacro.
  ///
  /// In tr, this message translates to:
  /// **'Yeni makro'**
  String get newMacro;

  /// No description provided for @noAllowedApps.
  ///
  /// In tr, this message translates to:
  /// **'PC uygulamasındaki izin listesi boş. Önce oradan uygulama ekle.'**
  String get noAllowedApps;

  /// No description provided for @noAppForFile.
  ///
  /// In tr, this message translates to:
  /// **'Bu dosyayı açacak bir uygulama yok'**
  String get noAppForFile;

  /// No description provided for @noBrowser.
  ///
  /// In tr, this message translates to:
  /// **'PC uygulamasında İzinler sayfasından bir tarayıcı ekle, sonra bir kez bağlan'**
  String get noBrowser;

  /// No description provided for @noClaude.
  ///
  /// In tr, this message translates to:
  /// **'PC uygulamasında İzinler sayfasından Claude\'u ekle, sonra bir kez bağlan'**
  String get noClaude;

  /// No description provided for @noKeys.
  ///
  /// In tr, this message translates to:
  /// **'Yok'**
  String get noKeys;

  /// No description provided for @noScreenLockText.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama kilidi telefonunun kendi kilidini kullanır. Telefonunda PIN, desen ya da parmak izi ayarlı değil; bu yüzden telefonu eline alan herkes bilgisayarına bağlanabilir.'**
  String get noScreenLockText;

  /// No description provided for @noScreenLockTitle.
  ///
  /// In tr, this message translates to:
  /// **'Telefonunda ekran kilidi yok'**
  String get noScreenLockTitle;

  /// No description provided for @noSharesText.
  ///
  /// In tr, this message translates to:
  /// **'PC\'deki uygulamada “Paylaşılan klasörler” bölümünden bir klasör ekle.'**
  String get noSharesText;

  /// No description provided for @noSharesTitle.
  ///
  /// In tr, this message translates to:
  /// **'Paylaşılan klasör yok'**
  String get noSharesTitle;

  /// No description provided for @noticeInputBlocked.
  ///
  /// In tr, this message translates to:
  /// **'PC\'de yönetici yetkili bir pencere açık. Windows bu pencerenin uzaktan kullanılmasına izin vermiyor.'**
  String get noticeInputBlocked;

  /// No description provided for @noticeLocked.
  ///
  /// In tr, this message translates to:
  /// **'Kilit ekranı uzaktan açılamaz. Biri PC\'nin kilidini açınca görüntü geri gelir.'**
  String get noticeLocked;

  /// No description provided for @noticeLockedTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar kilitli'**
  String get noticeLockedTitle;

  /// No description provided for @onBattery.
  ///
  /// In tr, this message translates to:
  /// **'Pille çalışıyor'**
  String get onBattery;

  /// No description provided for @openSettings.
  ///
  /// In tr, this message translates to:
  /// **'Ayarları aç'**
  String get openSettings;

  /// No description provided for @openTools.
  ///
  /// In tr, this message translates to:
  /// **'Araçları göster'**
  String get openTools;

  /// No description provided for @pair.
  ///
  /// In tr, this message translates to:
  /// **'Eşleştir'**
  String get pair;

  /// No description provided for @pairAgain.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden eşleştir'**
  String get pairAgain;

  /// No description provided for @pairApproveText.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayarında açılan pencerede bu telefona izin ver.'**
  String get pairApproveText;

  /// No description provided for @pairApproveTitle.
  ///
  /// In tr, this message translates to:
  /// **'PC\'de onayla'**
  String get pairApproveTitle;

  /// No description provided for @pairBadCodeText.
  ///
  /// In tr, this message translates to:
  /// **'PC\'de yazan 12 karakteri kontrol et. Kod her denemede yenilenir.'**
  String get pairBadCodeText;

  /// No description provided for @pairBadCodeTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kod doğru değil'**
  String get pairBadCodeTitle;

  /// No description provided for @pairBadLinkText.
  ///
  /// In tr, this message translates to:
  /// **'Bu QR kod Abdy Remote\'a ait değil. PC\'deki uygulamada “Telefon eşleştir” ekranını aç.'**
  String get pairBadLinkText;

  /// No description provided for @pairBadLinkTitle.
  ///
  /// In tr, this message translates to:
  /// **'Farklı bir QR kod'**
  String get pairBadLinkTitle;

  /// No description provided for @pairBadServerText.
  ///
  /// In tr, this message translates to:
  /// **'Adres, PC uygulamasında kodun altında yazar.'**
  String get pairBadServerText;

  /// No description provided for @pairBadServerTitle.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu adresi okunamadı'**
  String get pairBadServerTitle;

  /// No description provided for @pairConnectingText.
  ///
  /// In tr, this message translates to:
  /// **'Bu genellikle birkaç saniye sürer.'**
  String get pairConnectingText;

  /// No description provided for @pairConnectingTitle.
  ///
  /// In tr, this message translates to:
  /// **'Sunucuya bağlanılıyor'**
  String get pairConnectingTitle;

  /// No description provided for @pairDeclinedText.
  ///
  /// In tr, this message translates to:
  /// **'PC\'de istek reddedildi ya da şu an bir uzaktan oturum sürüyor. Yeni bir kodla yeniden dene.'**
  String get pairDeclinedText;

  /// No description provided for @pairDeclinedTitle.
  ///
  /// In tr, this message translates to:
  /// **'İstek reddedildi'**
  String get pairDeclinedTitle;

  /// No description provided for @pairDoneText.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar artık listende. Bir dokunuşla bağlanabilirsin.'**
  String get pairDoneText;

  /// No description provided for @pairDoneTitle.
  ///
  /// In tr, this message translates to:
  /// **'{name} eşleşti'**
  String pairDoneTitle(String name);

  /// No description provided for @pairExpiredText.
  ///
  /// In tr, this message translates to:
  /// **'Kodlar 2 dakika geçerlidir. PC\'de yeni bir kod oluştur.'**
  String get pairExpiredText;

  /// No description provided for @pairExpiredTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kodun süresi doldu'**
  String get pairExpiredTitle;

  /// No description provided for @pairFingerprintHint.
  ///
  /// In tr, this message translates to:
  /// **'PC\'de şu kod görünmeli:'**
  String get pairFingerprintHint;

  /// No description provided for @pairInsecureText.
  ///
  /// In tr, this message translates to:
  /// **'Şifresiz http yalnızca ev ağındaki adresler için kabul edilir. Adres https ile başlamalı.'**
  String get pairInsecureText;

  /// No description provided for @pairInsecureTitle.
  ///
  /// In tr, this message translates to:
  /// **'Güvenli olmayan adres'**
  String get pairInsecureTitle;

  /// No description provided for @pairManualText.
  ///
  /// In tr, this message translates to:
  /// **'PC\'deki uygulamada “Telefon eşleştir” ekranını aç ve orada yazanları gir.'**
  String get pairManualText;

  /// No description provided for @pairManualTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kodu elle gir'**
  String get pairManualTitle;

  /// No description provided for @pairNotFoundText.
  ///
  /// In tr, this message translates to:
  /// **'Kodun süresi dolmuş ya da PC\'nin bağlantısı kopmuş olabilir. PC\'de yeni bir kod oluştur.'**
  String get pairNotFoundText;

  /// No description provided for @pairNotFoundTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bu kodla bekleyen PC yok'**
  String get pairNotFoundTitle;

  /// No description provided for @pairNotTrustedText.
  ///
  /// In tr, this message translates to:
  /// **'Yanıt veren cihaz kodu kanıtlayamadı. Eşleştirme güvenlik için durduruldu.'**
  String get pairNotTrustedText;

  /// No description provided for @pairNotTrustedTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kimlik doğrulanamadı'**
  String get pairNotTrustedTitle;

  /// No description provided for @pairRateText.
  ///
  /// In tr, this message translates to:
  /// **'Bir dakika bekle ve yeniden dene.'**
  String get pairRateText;

  /// No description provided for @pairRateTitle.
  ///
  /// In tr, this message translates to:
  /// **'Çok fazla deneme'**
  String get pairRateTitle;

  /// No description provided for @pairServerErrorText.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu isteği işleyemedi. Biraz sonra yeniden dene.'**
  String get pairServerErrorText;

  /// No description provided for @pairServerErrorTitle.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu hatası'**
  String get pairServerErrorTitle;

  /// No description provided for @pairTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar ekle'**
  String get pairTitle;

  /// No description provided for @pairingCode.
  ///
  /// In tr, this message translates to:
  /// **'Eşleştirme kodu'**
  String get pairingCode;

  /// No description provided for @pairingCodeHelp.
  ///
  /// In tr, this message translates to:
  /// **'Büyük ya da küçük harf fark etmez'**
  String get pairingCodeHelp;

  /// No description provided for @panel.
  ///
  /// In tr, this message translates to:
  /// **'Panel'**
  String get panel;

  /// No description provided for @panelConnecting.
  ///
  /// In tr, this message translates to:
  /// **'Bağlanılıyor'**
  String get panelConnecting;

  /// No description provided for @panelLive.
  ///
  /// In tr, this message translates to:
  /// **'Canlı'**
  String get panelLive;

  /// No description provided for @panelNotConnected.
  ///
  /// In tr, this message translates to:
  /// **'Bağlı değil'**
  String get panelNotConnected;

  /// No description provided for @pcSound.
  ///
  /// In tr, this message translates to:
  /// **'PC sesini telefonda çal'**
  String get pcSound;

  /// No description provided for @pcSoundUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Bu oturumda kullanılamıyor'**
  String get pcSoundUnavailable;

  /// No description provided for @pickerFailed.
  ///
  /// In tr, this message translates to:
  /// **'Dosya açılamadı'**
  String get pickerFailed;

  /// No description provided for @pointerMode.
  ///
  /// In tr, this message translates to:
  /// **'İmleç modu'**
  String get pointerMode;

  /// No description provided for @pointerSensitivity.
  ///
  /// In tr, this message translates to:
  /// **'İmleç hassasiyeti'**
  String get pointerSensitivity;

  /// No description provided for @power.
  ///
  /// In tr, this message translates to:
  /// **'Güç'**
  String get power;

  /// No description provided for @powerFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar isteği yerine getirmedi'**
  String get powerFailed;

  /// No description provided for @primaryMonitor.
  ///
  /// In tr, this message translates to:
  /// **'ana monitör'**
  String get primaryMonitor;

  /// No description provided for @privacyText.
  ///
  /// In tr, this message translates to:
  /// **'Görüntü, tuşlar ve dosyalar telefonla bilgisayar arasında doğrudan ve şifreli gider; sunucudan geçmez. Uygulama kullanım verisi toplamaz.'**
  String get privacyText;

  /// No description provided for @privacyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Gizlilik'**
  String get privacyTitle;

  /// No description provided for @problemBusyText.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayara şu an başka bir telefon bağlı.'**
  String get problemBusyText;

  /// No description provided for @problemBusyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar meşgul'**
  String get problemBusyTitle;

  /// No description provided for @problemCaptureText.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar ekranını paylaşamadı. Ekran kapalı veya kilitli olabilir ya da bir yönetici penceresi açıktır.'**
  String get problemCaptureText;

  /// No description provided for @problemCaptureTitle.
  ///
  /// In tr, this message translates to:
  /// **'Görüntü alınamadı'**
  String get problemCaptureTitle;

  /// No description provided for @problemClockText.
  ///
  /// In tr, this message translates to:
  /// **'Telefonun ya da bilgisayarın saati yanlış. İkisinde de otomatik saati aç.'**
  String get problemClockText;

  /// No description provided for @problemClockTitle.
  ///
  /// In tr, this message translates to:
  /// **'Saatler uyuşmuyor'**
  String get problemClockTitle;

  /// No description provided for @problemEndedText.
  ///
  /// In tr, this message translates to:
  /// **'Oturum bilgisayardan sonlandırıldı.'**
  String get problemEndedText;

  /// No description provided for @problemEndedTitle.
  ///
  /// In tr, this message translates to:
  /// **'Oturum PC\'de kapatıldı'**
  String get problemEndedTitle;

  /// No description provided for @problemHostText.
  ///
  /// In tr, this message translates to:
  /// **'PC\'deki uygulamayı yeniden başlat ve tekrar dene.'**
  String get problemHostText;

  /// No description provided for @problemHostTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayarda bir hata oluştu'**
  String get problemHostTitle;

  /// No description provided for @problemLostText.
  ///
  /// In tr, this message translates to:
  /// **'Ağ kesildi ya da bilgisayar uykuya geçti.'**
  String get problemLostText;

  /// No description provided for @problemLostTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı koptu'**
  String get problemLostTitle;

  /// No description provided for @problemNoAnswerText.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar çevrimiçi görünüyor ama yanıt vermiyor. Biraz sonra yeniden dene.'**
  String get problemNoAnswerText;

  /// No description provided for @problemNoAnswerTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yanıt gelmedi'**
  String get problemNoAnswerTitle;

  /// No description provided for @problemNoPathText.
  ///
  /// In tr, this message translates to:
  /// **'Telefon ve bilgisayar birbirine ulaşamıyor. Tailscale\'in ikisinde de açık olduğunu kontrol et.'**
  String get problemNoPathText;

  /// No description provided for @problemNoPathTitle.
  ///
  /// In tr, this message translates to:
  /// **'Doğrudan yol bulunamadı'**
  String get problemNoPathTitle;

  /// No description provided for @problemNotPairedText.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşme bilgisayardan kaldırılmış. Bağlanmak için yeniden eşleştir.'**
  String get problemNotPairedText;

  /// No description provided for @problemNotPairedTitle.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşme sona ermiş'**
  String get problemNotPairedTitle;

  /// No description provided for @problemOfflineText.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar kapalı, uykuda ya da internete bağlı değil.'**
  String get problemOfflineText;

  /// No description provided for @problemOfflineTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar çevrimdışı'**
  String get problemOfflineTitle;

  /// No description provided for @problemReplacedText.
  ///
  /// In tr, this message translates to:
  /// **'Aynı bilgisayara yeni bir oturum açıldı.'**
  String get problemReplacedText;

  /// No description provided for @problemReplacedTitle.
  ///
  /// In tr, this message translates to:
  /// **'Oturum başka yerde açıldı'**
  String get problemReplacedTitle;

  /// No description provided for @problemShutdownText.
  ///
  /// In tr, this message translates to:
  /// **'PC\'deki uygulama kapatıldı ya da bilgisayar kapanıyor.'**
  String get problemShutdownText;

  /// No description provided for @problemShutdownTitle.
  ///
  /// In tr, this message translates to:
  /// **'PC uygulaması kapandı'**
  String get problemShutdownTitle;

  /// No description provided for @quality.
  ///
  /// In tr, this message translates to:
  /// **'Görüntü kalitesi'**
  String get quality;

  /// No description provided for @qualityBalanced.
  ///
  /// In tr, this message translates to:
  /// **'Dengeli'**
  String get qualityBalanced;

  /// No description provided for @qualityBalancedHelp.
  ///
  /// In tr, this message translates to:
  /// **'1080p, 30 fps'**
  String get qualityBalancedHelp;

  /// No description provided for @qualitySharp.
  ///
  /// In tr, this message translates to:
  /// **'Net'**
  String get qualitySharp;

  /// No description provided for @qualitySharpHelp.
  ///
  /// In tr, this message translates to:
  /// **'tam çözünürlük, 20 fps'**
  String get qualitySharpHelp;

  /// No description provided for @qualitySmooth.
  ///
  /// In tr, this message translates to:
  /// **'Akıcı'**
  String get qualitySmooth;

  /// No description provided for @qualitySmoothHelp.
  ///
  /// In tr, this message translates to:
  /// **'720p, 60 fps\'ye kadar'**
  String get qualitySmoothHelp;

  /// No description provided for @ram.
  ///
  /// In tr, this message translates to:
  /// **'Bellek'**
  String get ram;

  /// No description provided for @reconnectingText.
  ///
  /// In tr, this message translates to:
  /// **'Ağ değişti ya da kesildi'**
  String get reconnectingText;

  /// No description provided for @reconnectingTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden bağlanılıyor'**
  String get reconnectingTitle;

  /// No description provided for @regionApply.
  ///
  /// In tr, this message translates to:
  /// **'Odaklan'**
  String get regionApply;

  /// No description provided for @regionHint.
  ///
  /// In tr, this message translates to:
  /// **'Odaklanılacak bölgeyi parmağınla çiz'**
  String get regionHint;

  /// No description provided for @remoteScreen.
  ///
  /// In tr, this message translates to:
  /// **'Uzak masaüstü'**
  String get remoteScreen;

  /// No description provided for @remove.
  ///
  /// In tr, this message translates to:
  /// **'Kaldır'**
  String get remove;

  /// No description provided for @removeComputer.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayarı kaldır'**
  String get removeComputer;

  /// No description provided for @removeShortcut.
  ///
  /// In tr, this message translates to:
  /// **'Kaldır: {key}'**
  String removeShortcut(String key);

  /// No description provided for @removeStep.
  ///
  /// In tr, this message translates to:
  /// **'Adımı kaldır'**
  String get removeStep;

  /// No description provided for @removeText.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşme iki tarafta da silinir; bu bilgisayarın geçmişi ve makroları telefondan kaldırılır.'**
  String get removeText;

  /// No description provided for @removeTitle.
  ///
  /// In tr, this message translates to:
  /// **'{name} kaldırılsın mı?'**
  String removeTitle(String name);

  /// No description provided for @removedOnlyHere.
  ///
  /// In tr, this message translates to:
  /// **'Sunucuya ulaşılamadığı için yalnızca telefondan kaldırıldı. PC uygulamasından da kaldır.'**
  String get removedOnlyHere;

  /// No description provided for @rename.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden adlandır'**
  String get rename;

  /// No description provided for @renameHelp.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca bu telefonda görünür. PC\'deki ad: {name}'**
  String renameHelp(String name);

  /// No description provided for @reorder.
  ///
  /// In tr, this message translates to:
  /// **'Sırasını değiştir'**
  String get reorder;

  /// No description provided for @replace.
  ///
  /// In tr, this message translates to:
  /// **'Değiştir'**
  String get replace;

  /// No description provided for @resetToDefault.
  ///
  /// In tr, this message translates to:
  /// **'Sıfırla'**
  String get resetToDefault;

  /// No description provided for @restoredDeletion.
  ///
  /// In tr, this message translates to:
  /// **'Başka bir telefonda silinmiş, bu telefonda duruyor.'**
  String get restoredDeletion;

  /// No description provided for @restoredEmptyText.
  ///
  /// In tr, this message translates to:
  /// **'Onay bekleyen kayıt kalmadı.'**
  String get restoredEmptyText;

  /// No description provided for @restoredEmptyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hepsi tamam'**
  String get restoredEmptyTitle;

  /// No description provided for @restoredIntro.
  ///
  /// In tr, this message translates to:
  /// **'Bunlar sunucudaki yedekten geldi, bu telefonda oluşturulmadı. Adımlara bak ve yalnızca tanıdıklarını ekle.'**
  String get restoredIntro;

  /// No description provided for @restoredNotice.
  ///
  /// In tr, this message translates to:
  /// **'Yedekten gelen {count} kayıt onayını bekliyor'**
  String restoredNotice(int count);

  /// No description provided for @restoredNoticeText.
  ///
  /// In tr, this message translates to:
  /// **'Sen inceleyip onaylayana kadar hiçbiri çalışmaz.'**
  String get restoredNoticeText;

  /// No description provided for @restoredReplaces.
  ///
  /// In tr, this message translates to:
  /// **'Bu telefonda farklı bir sürümü var. Sen karar verene kadar o kullanılır.'**
  String get restoredReplaces;

  /// No description provided for @restoredTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yedekten gelenler'**
  String get restoredTitle;

  /// No description provided for @retry.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden dene'**
  String get retry;

  /// No description provided for @review.
  ///
  /// In tr, this message translates to:
  /// **'İncele'**
  String get review;

  /// No description provided for @revokedText.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşme bilgisayardan ya da sunucudan kaldırılmış.'**
  String get revokedText;

  /// No description provided for @rightClick.
  ///
  /// In tr, this message translates to:
  /// **'Sağ tık'**
  String get rightClick;

  /// No description provided for @runMacro.
  ///
  /// In tr, this message translates to:
  /// **'Çalıştır: {name}'**
  String runMacro(String name);

  /// No description provided for @save.
  ///
  /// In tr, this message translates to:
  /// **'Kaydet'**
  String get save;

  /// No description provided for @scanAgain.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden tara'**
  String get scanAgain;

  /// No description provided for @scanCode.
  ///
  /// In tr, this message translates to:
  /// **'QR kodu tara'**
  String get scanCode;

  /// No description provided for @scanHelpText.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayardaki uygulamada “Telefon eşleştir”e tıkla ve çıkan kodu çerçeveye getir.'**
  String get scanHelpText;

  /// No description provided for @scanHelpTitle.
  ///
  /// In tr, this message translates to:
  /// **'PC\'deki QR kodu okut'**
  String get scanHelpTitle;

  /// No description provided for @scrollSensitivity.
  ///
  /// In tr, this message translates to:
  /// **'Kaydırma hassasiyeti'**
  String get scrollSensitivity;

  /// No description provided for @scrollStrip.
  ///
  /// In tr, this message translates to:
  /// **'Kaydırma şeridi'**
  String get scrollStrip;

  /// No description provided for @send.
  ///
  /// In tr, this message translates to:
  /// **'Gönder'**
  String get send;

  /// No description provided for @sendFile.
  ///
  /// In tr, this message translates to:
  /// **'Dosya gönder'**
  String get sendFile;

  /// No description provided for @sendWithEnter.
  ///
  /// In tr, this message translates to:
  /// **'Gönder ve Enter'**
  String get sendWithEnter;

  /// No description provided for @sensitivity.
  ///
  /// In tr, this message translates to:
  /// **'Hassasiyet'**
  String get sensitivity;

  /// No description provided for @serverAddress.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu adresi'**
  String get serverAddress;

  /// No description provided for @serverAddressHelp.
  ///
  /// In tr, this message translates to:
  /// **'PC uygulamasında kodun altında yazar'**
  String get serverAddressHelp;

  /// No description provided for @serverUnreachableText.
  ///
  /// In tr, this message translates to:
  /// **'Telefonda Tailscale açık mı? Liste son bilinen hâliyle gösteriliyor.'**
  String get serverUnreachableText;

  /// No description provided for @serverUnreachableTitle.
  ///
  /// In tr, this message translates to:
  /// **'Sunucuya ulaşılamıyor'**
  String get serverUnreachableTitle;

  /// No description provided for @sessionCount.
  ///
  /// In tr, this message translates to:
  /// **'Oturum'**
  String get sessionCount;

  /// No description provided for @settings.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get settings;

  /// No description provided for @settingsControl.
  ///
  /// In tr, this message translates to:
  /// **'Kontrol'**
  String get settingsControl;

  /// No description provided for @settingsLook.
  ///
  /// In tr, this message translates to:
  /// **'Görünüm'**
  String get settingsLook;

  /// No description provided for @settingsPicture.
  ///
  /// In tr, this message translates to:
  /// **'Görüntü'**
  String get settingsPicture;

  /// No description provided for @settingsSecurity.
  ///
  /// In tr, this message translates to:
  /// **'Güvenlik'**
  String get settingsSecurity;

  /// No description provided for @settingsWidget.
  ///
  /// In tr, this message translates to:
  /// **'Ana ekran widget\'ı'**
  String get settingsWidget;

  /// No description provided for @setupHostText.
  ///
  /// In tr, this message translates to:
  /// **'Dizüstünde Abdy Remote\'u aç ve “Telefon eşleştir”e tıkla.'**
  String get setupHostText;

  /// No description provided for @setupHostTitle.
  ///
  /// In tr, this message translates to:
  /// **'PC uygulamasını aç'**
  String get setupHostTitle;

  /// No description provided for @setupScanText.
  ///
  /// In tr, this message translates to:
  /// **'Ekrandaki kodu okut ve PC\'de izin ver. Bunu yalnızca bir kez yaparsın.'**
  String get setupScanText;

  /// No description provided for @setupScanTitle.
  ///
  /// In tr, this message translates to:
  /// **'QR kodu tara'**
  String get setupScanTitle;

  /// No description provided for @setupTailscaleText.
  ///
  /// In tr, this message translates to:
  /// **'Telefonda ve bilgisayarda aynı hesapla açık olmalı. Böylece ikisi farklı ağlarda da birbirini bulur.'**
  String get setupTailscaleText;

  /// No description provided for @setupTailscaleTitle.
  ///
  /// In tr, this message translates to:
  /// **'Tailscale\'i aç'**
  String get setupTailscaleTitle;

  /// No description provided for @setupText.
  ///
  /// In tr, this message translates to:
  /// **'Üç adımda telefonundan bilgisayarına ulaş.'**
  String get setupText;

  /// No description provided for @setupTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayarını ekle'**
  String get setupTitle;

  /// No description provided for @share.
  ///
  /// In tr, this message translates to:
  /// **'Paylaş'**
  String get share;

  /// No description provided for @shareNoComputer.
  ///
  /// In tr, this message translates to:
  /// **'Önce bir bilgisayar eşleştirmen gerekiyor.'**
  String get shareNoComputer;

  /// No description provided for @shareSummary.
  ///
  /// In tr, this message translates to:
  /// **'{count} dosya · {size}'**
  String shareSummary(int count, String size);

  /// No description provided for @shareTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hangi bilgisayara?'**
  String get shareTitle;

  /// No description provided for @shareTitleOne.
  ///
  /// In tr, this message translates to:
  /// **'{name} cihazına gönder'**
  String shareTitleOne(String name);

  /// No description provided for @sharedFolders.
  ///
  /// In tr, this message translates to:
  /// **'Paylaşılan klasörler'**
  String get sharedFolders;

  /// No description provided for @shortcutExists.
  ///
  /// In tr, this message translates to:
  /// **'Bu tuş zaten var'**
  String get shortcutExists;

  /// No description provided for @show.
  ///
  /// In tr, this message translates to:
  /// **'Göster'**
  String get show;

  /// No description provided for @siteAddress.
  ///
  /// In tr, this message translates to:
  /// **'Site adresi'**
  String get siteAddress;

  /// No description provided for @siteBrowser.
  ///
  /// In tr, this message translates to:
  /// **'Tarayıcı'**
  String get siteBrowser;

  /// No description provided for @siteInvalid.
  ///
  /// In tr, this message translates to:
  /// **'http veya https ile başlayan bir adres yaz'**
  String get siteInvalid;

  /// No description provided for @siteKeys.
  ///
  /// In tr, this message translates to:
  /// **'Önce basılacak kısayol'**
  String get siteKeys;

  /// No description provided for @siteKeysHelp.
  ///
  /// In tr, this message translates to:
  /// **'İsteğe bağlı. Zen\'de bir Space seçmek için: Zen ayarlarında o Space\'e kısayol ver, aynısını buraya gir.'**
  String get siteKeysHelp;

  /// No description provided for @siteMacroHelp.
  ///
  /// In tr, this message translates to:
  /// **'Tarayıcıyı öne getirir ve adresi açar'**
  String get siteMacroHelp;

  /// No description provided for @sleep.
  ///
  /// In tr, this message translates to:
  /// **'Uyku'**
  String get sleep;

  /// No description provided for @sleepDone.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar uykuya geçiyor'**
  String get sleepDone;

  /// No description provided for @sleepText.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı kesilir. Bilgisayar uyanana kadar uzaktan ulaşılamaz.'**
  String get sleepText;

  /// No description provided for @sleepTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar uyku moduna alınsın mı?'**
  String get sleepTitle;

  /// No description provided for @statistics.
  ///
  /// In tr, this message translates to:
  /// **'İstatistikler'**
  String get statistics;

  /// No description provided for @statisticsHelp.
  ///
  /// In tr, this message translates to:
  /// **'Oturum sırasında fps, gecikme, çözünürlük ve bağlantı türünü gösterir'**
  String get statisticsHelp;

  /// No description provided for @statusOffline.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışı'**
  String get statusOffline;

  /// No description provided for @statusOfflineSeen.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışı · {ago} görüldü'**
  String statusOfflineSeen(String ago);

  /// No description provided for @statusOnline.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimiçi'**
  String get statusOnline;

  /// No description provided for @statusRevoked.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşme kaldırıldı'**
  String get statusRevoked;

  /// No description provided for @statusUnknown.
  ///
  /// In tr, this message translates to:
  /// **'Durum bilinmiyor'**
  String get statusUnknown;

  /// No description provided for @statusUnknownSeen.
  ///
  /// In tr, this message translates to:
  /// **'Durum bilinmiyor · {ago} görüldü'**
  String statusUnknownSeen(String ago);

  /// No description provided for @stepApp.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama aç'**
  String get stepApp;

  /// No description provided for @stepClaude.
  ///
  /// In tr, this message translates to:
  /// **'Claude\'da yeni oturum'**
  String get stepClaude;

  /// No description provided for @stepDelay.
  ///
  /// In tr, this message translates to:
  /// **'Bekle'**
  String get stepDelay;

  /// No description provided for @stepHost.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayarın yanıtı bekleniyor'**
  String get stepHost;

  /// No description provided for @stepKeys.
  ///
  /// In tr, this message translates to:
  /// **'Tuşlar'**
  String get stepKeys;

  /// No description provided for @stepLink.
  ///
  /// In tr, this message translates to:
  /// **'Site aç'**
  String get stepLink;

  /// No description provided for @stepMedia.
  ///
  /// In tr, this message translates to:
  /// **'Medya'**
  String get stepMedia;

  /// No description provided for @stepPath.
  ///
  /// In tr, this message translates to:
  /// **'Doğrudan yol aranıyor'**
  String get stepPath;

  /// No description provided for @stepPicture.
  ///
  /// In tr, this message translates to:
  /// **'Görüntü bekleniyor'**
  String get stepPicture;

  /// No description provided for @stepServer.
  ///
  /// In tr, this message translates to:
  /// **'Sunucuya bağlanılıyor'**
  String get stepServer;

  /// No description provided for @stepText.
  ///
  /// In tr, this message translates to:
  /// **'Metin yaz'**
  String get stepText;

  /// No description provided for @stepTextHelp.
  ///
  /// In tr, this message translates to:
  /// **'Parola yazma: makrolar sunucuya yedeklenir.'**
  String get stepTextHelp;

  /// No description provided for @stepTextHint.
  ///
  /// In tr, this message translates to:
  /// **'Yazılacak metin'**
  String get stepTextHint;

  /// No description provided for @steps.
  ///
  /// In tr, this message translates to:
  /// **'Adımlar'**
  String get steps;

  /// No description provided for @stepsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Aşağıdan bir adım ekle. Adımlar sırayla çalışır.'**
  String get stepsEmpty;

  /// No description provided for @stickyKey.
  ///
  /// In tr, this message translates to:
  /// **'Dokun: sonraki tuş için. Çift dokun: kilitle'**
  String get stickyKey;

  /// No description provided for @swapSides.
  ///
  /// In tr, this message translates to:
  /// **'Tuş ve araçların yerini değiştir'**
  String get swapSides;

  /// No description provided for @templateMute.
  ///
  /// In tr, this message translates to:
  /// **'Sesi kapat'**
  String get templateMute;

  /// No description provided for @templateNextSlide.
  ///
  /// In tr, this message translates to:
  /// **'Sonraki slayt'**
  String get templateNextSlide;

  /// No description provided for @templatePreviousSlide.
  ///
  /// In tr, this message translates to:
  /// **'Önceki slayt'**
  String get templatePreviousSlide;

  /// No description provided for @templateScreenshot.
  ///
  /// In tr, this message translates to:
  /// **'Ekran görüntüsü'**
  String get templateScreenshot;

  /// No description provided for @templateShowDesktop.
  ///
  /// In tr, this message translates to:
  /// **'Masaüstü'**
  String get templateShowDesktop;

  /// No description provided for @templateTaskView.
  ///
  /// In tr, this message translates to:
  /// **'Açık pencereler'**
  String get templateTaskView;

  /// No description provided for @testMacro.
  ///
  /// In tr, this message translates to:
  /// **'PC\'de dene'**
  String get testMacro;

  /// No description provided for @textBoxHint.
  ///
  /// In tr, this message translates to:
  /// **'Göndermeden önce yaz'**
  String get textBoxHint;

  /// No description provided for @textBoxMode.
  ///
  /// In tr, this message translates to:
  /// **'Metin kutusuyla yaz'**
  String get textBoxMode;

  /// No description provided for @textBoxModeHelp.
  ///
  /// In tr, this message translates to:
  /// **'Kapalıyken her harf anında gider'**
  String get textBoxModeHelp;

  /// No description provided for @theme.
  ///
  /// In tr, this message translates to:
  /// **'Tema'**
  String get theme;

  /// No description provided for @themeDark.
  ///
  /// In tr, this message translates to:
  /// **'Koyu'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In tr, this message translates to:
  /// **'Açık'**
  String get themeLight;

  /// No description provided for @toolAirMouse.
  ///
  /// In tr, this message translates to:
  /// **'Air mouse'**
  String get toolAirMouse;

  /// No description provided for @toolEnd.
  ///
  /// In tr, this message translates to:
  /// **'Bitir'**
  String get toolEnd;

  /// No description provided for @toolKeyboard.
  ///
  /// In tr, this message translates to:
  /// **'Klavye'**
  String get toolKeyboard;

  /// No description provided for @toolMonitor.
  ///
  /// In tr, this message translates to:
  /// **'Ekran {number}/{count}'**
  String toolMonitor(int number, int count);

  /// No description provided for @toolMore.
  ///
  /// In tr, this message translates to:
  /// **'Diğer'**
  String get toolMore;

  /// No description provided for @toolRegion.
  ///
  /// In tr, this message translates to:
  /// **'Odak'**
  String get toolRegion;

  /// No description provided for @toolRegionOff.
  ///
  /// In tr, this message translates to:
  /// **'Odağı kaldır'**
  String get toolRegionOff;

  /// No description provided for @toolVoice.
  ///
  /// In tr, this message translates to:
  /// **'Dikte'**
  String get toolVoice;

  /// No description provided for @torch.
  ///
  /// In tr, this message translates to:
  /// **'Fener'**
  String get torch;

  /// No description provided for @totalTime.
  ///
  /// In tr, this message translates to:
  /// **'Toplam süre'**
  String get totalTime;

  /// No description provided for @trackpadHint.
  ///
  /// In tr, this message translates to:
  /// **'Tek parmakla gezdir, iki parmakla kaydır'**
  String get trackpadHint;

  /// No description provided for @trackpadSurface.
  ///
  /// In tr, this message translates to:
  /// **'Trackpad yüzeyi'**
  String get trackpadSurface;

  /// No description provided for @transferBadName.
  ///
  /// In tr, this message translates to:
  /// **'Dosya adı kabul edilmedi'**
  String get transferBadName;

  /// No description provided for @transferBusy.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar başka dosyalar gönderiyor. Biraz sonra yeniden dene.'**
  String get transferBusy;

  /// No description provided for @transferCancelled.
  ///
  /// In tr, this message translates to:
  /// **'İptal edildi'**
  String get transferCancelled;

  /// No description provided for @transferChanged.
  ///
  /// In tr, this message translates to:
  /// **'Dosya gönderilirken değişti'**
  String get transferChanged;

  /// No description provided for @transferConnecting.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayara bağlanılıyor'**
  String get transferConnecting;

  /// No description provided for @transferDeclined.
  ///
  /// In tr, this message translates to:
  /// **'Karşı taraf dosyayı kabul etmedi'**
  String get transferDeclined;

  /// No description provided for @transferDoneText.
  ///
  /// In tr, this message translates to:
  /// **'{count} dosya aktarıldı'**
  String transferDoneText(int count);

  /// No description provided for @transferDoneTitle.
  ///
  /// In tr, this message translates to:
  /// **'Aktarım tamamlandı'**
  String get transferDoneTitle;

  /// No description provided for @transferFailedCode.
  ///
  /// In tr, this message translates to:
  /// **'Aktarılamadı ({code})'**
  String transferFailedCode(String code);

  /// No description provided for @transferFailedText.
  ///
  /// In tr, this message translates to:
  /// **'{total} dosyadan {failed} tanesi aktarılamadı'**
  String transferFailedText(int total, int failed);

  /// No description provided for @transferFailedTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bazı dosyalar aktarılamadı'**
  String get transferFailedTitle;

  /// No description provided for @transferForbidden.
  ///
  /// In tr, this message translates to:
  /// **'Bu dosya paylaşılmıyor'**
  String get transferForbidden;

  /// No description provided for @transferHashMismatch.
  ///
  /// In tr, this message translates to:
  /// **'Dosya bozuk geldiği için silindi. Yeniden dene.'**
  String get transferHashMismatch;

  /// No description provided for @transferInterrupted.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama kapandığı için yarıda kaldı'**
  String get transferInterrupted;

  /// No description provided for @transferNoSpace.
  ///
  /// In tr, this message translates to:
  /// **'Yeterli boş yer yok'**
  String get transferNoSpace;

  /// No description provided for @transferNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Dosya artık orada değil'**
  String get transferNotFound;

  /// No description provided for @transferNotificationMore.
  ///
  /// In tr, this message translates to:
  /// **'{name} ve {remaining} dosya daha'**
  String transferNotificationMore(String name, int remaining);

  /// No description provided for @transferSizeUnknown.
  ///
  /// In tr, this message translates to:
  /// **'Dosyanın boyutu öğrenilemedi'**
  String get transferSizeUnknown;

  /// No description provided for @transferTooLarge.
  ///
  /// In tr, this message translates to:
  /// **'Dosya 4 GB sınırını aşıyor'**
  String get transferTooLarge;

  /// No description provided for @transferUnreadable.
  ///
  /// In tr, this message translates to:
  /// **'Dosya okunamadı'**
  String get transferUnreadable;

  /// No description provided for @transferWaiting.
  ///
  /// In tr, this message translates to:
  /// **'Sırada'**
  String get transferWaiting;

  /// No description provided for @transfers.
  ///
  /// In tr, this message translates to:
  /// **'Aktarımlar'**
  String get transfers;

  /// No description provided for @transfersEmptyText.
  ///
  /// In tr, this message translates to:
  /// **'Başka bir uygulamada Paylaş\'a dokunup Abdy Remote\'u seçerek de dosya gönderebilirsin.'**
  String get transfersEmptyText;

  /// No description provided for @transfersEmptyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Henüz aktarım yok'**
  String get transfersEmptyTitle;

  /// No description provided for @typicalDelay.
  ///
  /// In tr, this message translates to:
  /// **'Tipik gecikme'**
  String get typicalDelay;

  /// No description provided for @typicalFirstFrame.
  ///
  /// In tr, this message translates to:
  /// **'Tipik ilk kare süresi'**
  String get typicalFirstFrame;

  /// No description provided for @understood.
  ///
  /// In tr, this message translates to:
  /// **'Anladım'**
  String get understood;

  /// No description provided for @unknownApp.
  ///
  /// In tr, this message translates to:
  /// **'Bilinmeyen uygulama'**
  String get unknownApp;

  /// No description provided for @unlock.
  ///
  /// In tr, this message translates to:
  /// **'Kilidi aç'**
  String get unlock;

  /// No description provided for @unlockReason.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayarlarına ulaşmak için kimliğini doğrula'**
  String get unlockReason;

  /// No description provided for @unmute.
  ///
  /// In tr, this message translates to:
  /// **'Sesi aç'**
  String get unmute;

  /// No description provided for @upload.
  ///
  /// In tr, this message translates to:
  /// **'Yükleme'**
  String get upload;

  /// No description provided for @uptime.
  ///
  /// In tr, this message translates to:
  /// **'{duration} süredir açık'**
  String uptime(String duration);

  /// No description provided for @useIt.
  ///
  /// In tr, this message translates to:
  /// **'Kullan'**
  String get useIt;

  /// No description provided for @version.
  ///
  /// In tr, this message translates to:
  /// **'Sürüm {version}'**
  String version(String version);

  /// No description provided for @voiceDenied.
  ///
  /// In tr, this message translates to:
  /// **'Mikrofon izni yok'**
  String get voiceDenied;

  /// No description provided for @voiceFailed.
  ///
  /// In tr, this message translates to:
  /// **'Konuşma tanınamadı. Yeniden dene.'**
  String get voiceFailed;

  /// No description provided for @voiceHint.
  ///
  /// In tr, this message translates to:
  /// **'Söylediklerin burada görünür'**
  String get voiceHint;

  /// No description provided for @voiceLanguage.
  ///
  /// In tr, this message translates to:
  /// **'Konuşma dili'**
  String get voiceLanguage;

  /// No description provided for @voiceLanguageMissing.
  ///
  /// In tr, this message translates to:
  /// **'Bu dil telefonda yüklü değil'**
  String get voiceLanguageMissing;

  /// No description provided for @voiceListening.
  ///
  /// In tr, this message translates to:
  /// **'Dinliyor'**
  String get voiceListening;

  /// No description provided for @voiceNetwork.
  ///
  /// In tr, this message translates to:
  /// **'Konuşma tanıma için internet gerekiyor'**
  String get voiceNetwork;

  /// No description provided for @voiceNoSpeech.
  ///
  /// In tr, this message translates to:
  /// **'Bir şey duyulmadı'**
  String get voiceNoSpeech;

  /// No description provided for @voiceStart.
  ///
  /// In tr, this message translates to:
  /// **'Dinlemeyi başlat'**
  String get voiceStart;

  /// No description provided for @voiceStop.
  ///
  /// In tr, this message translates to:
  /// **'Dinlemeyi bitir'**
  String get voiceStop;

  /// No description provided for @voiceTitle.
  ///
  /// In tr, this message translates to:
  /// **'Sesle yaz'**
  String get voiceTitle;

  /// No description provided for @voiceUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Bu telefonda konuşma tanıma hizmeti yok'**
  String get voiceUnavailable;

  /// No description provided for @volume.
  ///
  /// In tr, this message translates to:
  /// **'Ses düzeyi'**
  String get volume;

  /// No description provided for @wake.
  ///
  /// In tr, this message translates to:
  /// **'Uyandır'**
  String get wake;

  /// No description provided for @wakeAlreadyOn.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar zaten açık'**
  String get wakeAlreadyOn;

  /// No description provided for @wakeFailed.
  ///
  /// In tr, this message translates to:
  /// **'Uyandırma isteği gönderilemedi'**
  String get wakeFailed;

  /// No description provided for @wakeSent.
  ///
  /// In tr, this message translates to:
  /// **'Uyandırma isteği gönderildi. Bir dakika kadar sürebilir.'**
  String get wakeSent;

  /// No description provided for @wakeUnavailableText.
  ///
  /// In tr, this message translates to:
  /// **'Uyandırma yalnızca bilgisayar evdeki sunucuyla aynı kablolu ağdaysa ve ağ kartı destekliyorsa çalışır.'**
  String get wakeUnavailableText;

  /// No description provided for @wakeUnavailableTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bu bilgisayar uyandırılamıyor'**
  String get wakeUnavailableTitle;

  /// No description provided for @widgetAdd.
  ///
  /// In tr, this message translates to:
  /// **'Ana ekrana ekle'**
  String get widgetAdd;

  /// No description provided for @widgetAddByHand.
  ///
  /// In tr, this message translates to:
  /// **'Ana ekranda boş bir yere basılı tut ve widget listesinden Abdy Remote\'u seç'**
  String get widgetAddByHand;

  /// No description provided for @widgetAddHelp.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayarın durumu ve ilk iki makron'**
  String get widgetAddHelp;

  /// No description provided for @widgetComputer.
  ///
  /// In tr, this message translates to:
  /// **'Gösterilecek bilgisayar'**
  String get widgetComputer;

  /// No description provided for @widgetOffline.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışı · {time}'**
  String widgetOffline(String time);

  /// No description provided for @widgetOnline.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimiçi · {time}'**
  String widgetOnline(String time);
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
