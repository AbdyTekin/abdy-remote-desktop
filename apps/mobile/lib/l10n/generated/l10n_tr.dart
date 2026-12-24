// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class L10nTr extends L10n {
  L10nTr([String locale = 'tr']) : super(locale);

  @override
  String get about => 'Hakkında';

  @override
  String get aboutApp => 'Sürüm, gizlilik ve lisanslar';

  @override
  String get aboutText =>
      'Windows bilgisayarını telefondan yönetmek için kişisel bir uzak masaüstü. Mobile Programming dersi projesidir.';

  @override
  String get add => 'Ekle';

  @override
  String get addComputer => 'Bilgisayar ekle';

  @override
  String get addShortcut => 'Tuş ekle';

  @override
  String get addTemplates => 'Hazır makroları ekle';

  @override
  String agoDays(int days) {
    return '$days gün önce';
  }

  @override
  String agoHours(int hours) {
    return '$hours sa önce';
  }

  @override
  String agoMinutes(int minutes) {
    return '$minutes dk önce';
  }

  @override
  String get agoNow => 'az önce';

  @override
  String get airMouseHelp => 'Telefonu kumanda gibi kullan';

  @override
  String get airMouseHold => 'Basılı tut ve telefonu çevir';

  @override
  String get airMouseMoving => 'İmleç hareket ediyor';

  @override
  String get airMouseNoSensor =>
      'Bu telefonda jiroskop yok. Tuşlar ve kaydırma şeridi yine de çalışır.';

  @override
  String get airMouseSensitivity => 'Air mouse hassasiyeti';

  @override
  String get airMouseTitle => 'Air mouse';

  @override
  String get allComputers => 'Tümü';

  @override
  String get androidKeyboard => 'Android klavyesi';

  @override
  String get androidKeyboardHelp =>
      'Kaydırarak yazma, öneri ve emoji için. Ekranın yarısını kaplar';

  @override
  String get appLock => 'Uygulama kilidi';

  @override
  String get appLockHelp =>
      'Uygulama açılırken ve arka planda 1 dakika kaldıktan sonra parmak izi, yüz ya da PIN ister';

  @override
  String get appName => 'Abdy Remote';

  @override
  String approveAll(int count) {
    return '$count kaydın hepsini ekle';
  }

  @override
  String get backAgainToEnd => 'Oturumu bitirmek için bir kez daha geri git';

  @override
  String get battery => 'Pil';

  @override
  String batteryCharging(String percent) {
    return 'Pil $percent, şarjda';
  }

  @override
  String batteryLevel(String percent) {
    return 'Pil $percent';
  }

  @override
  String get batteryLow => 'Pil azaldı';

  @override
  String get browseFiles => 'PC dosyalarına göz at';

  @override
  String get browseFilesOff => 'PC uygulamasında paylaşılan klasör yok';

  @override
  String get cameraDeniedText =>
      'QR kodu okumak için kamera gerekli. İzni ayarlardan verebilir ya da kodu elle girebilirsin.';

  @override
  String get cameraDeniedTitle => 'Kamera izni yok';

  @override
  String get cameraErrorText => 'Kamera açılamadı. Başka bir uygulama kullanıyor olabilir.';

  @override
  String get cameraErrorTitle => 'Kamera kullanılamıyor';

  @override
  String get cancelTransfer => 'Aktarımı iptal et';

  @override
  String get charging => 'Şarj oluyor';

  @override
  String get chooseKeys => 'Tuş seç';

  @override
  String get claudeEmpty => 'Boş oturum';

  @override
  String get claudeMacroHelp => 'Code sekmesinde yeni oturum, istersen hazır metinle';

  @override
  String get claudePrompt => 'Başlangıç metni';

  @override
  String get claudeSend => 'Yazıp gönder';

  @override
  String get claudeSendHelp => 'Kapalıyken metin yazılır, göndermeyi sen yaparsın';

  @override
  String get clearList => 'Listeyi temizle';

  @override
  String get clipboardEmpty => 'Telefonun panosunda metin yok';

  @override
  String get clipboardOffOnPc => 'Pano paylaşımı PC uygulamasında kapalı';

  @override
  String get clipboardOffer => 'PC\'de metin kopyalandı';

  @override
  String get clipboardSend => 'Telefon panosunu PC\'ye gönder';

  @override
  String get clipboardSent => 'Pano gönderildi';

  @override
  String get clipboardSync => 'Panoyu eşitle';

  @override
  String get clipboardSyncHelp =>
      'Oturum sırasında kopyaladığın metni iki cihazda da yapıştırabilirsin';

  @override
  String get clipboardTooLong => 'Panodaki metin gönderilemeyecek kadar uzun';

  @override
  String get close => 'Kapat';

  @override
  String get closeTools => 'Araçları gizle';

  @override
  String get colorBlue => 'Mavi';

  @override
  String get colorGreen => 'Yeşil';

  @override
  String get colorOrange => 'Turuncu';

  @override
  String get colorSlate => 'Gri';

  @override
  String get colorTeal => 'Çam yeşili';

  @override
  String get colorViolet => 'Mor';

  @override
  String get computer => 'Bilgisayar';

  @override
  String get connect => 'Bağlan';

  @override
  String connectingTo(String name) {
    return 'Bağlanılıyor: $name';
  }

  @override
  String get connectionLocal => 'Yerel ağ';

  @override
  String get connectionUnknown => 'Bağlantı türü bilinmiyor';

  @override
  String get connectionWaiting => 'Bağlantı bekleniyor';

  @override
  String get continueWithoutLock => 'Kilitsiz devam et';

  @override
  String get copy => 'Kopyala';

  @override
  String get cpu => 'İşlemci';

  @override
  String cpuLevel(String percent) {
    return 'İşlemci $percent';
  }

  @override
  String get databaseErrorText => 'Telefonda boş yer kaldığından emin olup uygulamayı yeniden aç.';

  @override
  String get databaseErrorTitle => 'Kayıtlar okunamadı';

  @override
  String get defaultQuality => 'Varsayılan görüntü kalitesi';

  @override
  String delaySeconds(String value) {
    return '$value sn';
  }

  @override
  String get delete => 'Sil';

  @override
  String get deleteMacroText => 'Makro bu telefondan ve sunucudaki yedekten silinir.';

  @override
  String deleteMacroTitle(String name) {
    return '“$name” silinsin mi?';
  }

  @override
  String get deviceFingerprint => 'Bu telefonun parmak izi';

  @override
  String get discard => 'Kaydetmeden çık';

  @override
  String get discardText => 'Şimdi çıkarsan yaptığın değişiklikler kaybolur.';

  @override
  String get discardTitle => 'Değişiklikler kaydedilmedi';

  @override
  String get disk => 'Disk';

  @override
  String diskFree(String size) {
    return '$size boş';
  }

  @override
  String get diskFull => 'Disk neredeyse dolu';

  @override
  String get done => 'Tamam';

  @override
  String get download => 'İndirme';

  @override
  String get downloadFile => 'İndir';

  @override
  String downloadQueued(String name) {
    return 'İndiriliyor: $name';
  }

  @override
  String durationDays(int days, int hours) {
    return '$days gün $hours sa';
  }

  @override
  String durationHours(int hours, int minutes) {
    return '$hours sa $minutes dk';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes dk';
  }

  @override
  String durationSeconds(int seconds) {
    return '$seconds sn';
  }

  @override
  String get edit => 'Düzenle';

  @override
  String get editMacro => 'Makroyu düzenle';

  @override
  String get editShortcuts => 'Kısayol tuşları';

  @override
  String get editShortcutsHelp =>
      'Sıralamak için sağdaki tutamaçtan sürükle. Düzen bu bilgisayara özeldir ve yedeklenir.';

  @override
  String get emptyMacro => 'Adım adım makro';

  @override
  String get emptyMacroHelp => 'Tuş, metin, uygulama, medya ve bekleme';

  @override
  String get enterByHand => 'Kodu elle gir';

  @override
  String get filesAndClipboard => 'Dosya ve pano';

  @override
  String filesQueued(int count, String name) {
    return '$count dosya gönderiliyor: $name';
  }

  @override
  String filesRefusedTitle(int count) {
    return '$count dosya gönderilemiyor';
  }

  @override
  String firstFrame(String time) {
    return 'ilk kare $time';
  }

  @override
  String get folderEmptyText => 'Bu klasörde gösterilecek dosya yok.';

  @override
  String get folderEmptyTitle => 'Klasör boş';

  @override
  String get folderErrorText => 'Klasör taşınmış, silinmiş ya da paylaşımdan kaldırılmış olabilir.';

  @override
  String get folderErrorTitle => 'Klasör açılamadı';

  @override
  String get folderForbidden => 'Bu klasör paylaşılmıyor.';

  @override
  String folderTruncated(int count) {
    return 'Yalnızca ilk $count öğe gösteriliyor.';
  }

  @override
  String get followPhone => 'Telefonla aynı';

  @override
  String get gestureDrag => 'Tek parmakla sürükle';

  @override
  String get gestureGuide => 'Dokunma rehberi';

  @override
  String get gestureLongPress => 'Basılı tut';

  @override
  String get gestureMovesCursor => 'İmleci taşır';

  @override
  String get gesturePinch => 'İki parmakla aç ya da kapat';

  @override
  String get gestureScrolls => 'Kaydırır';

  @override
  String get gestureScrollsOrPans => 'Kaydırır, yakınken görünümü taşır';

  @override
  String get gestureSelects => 'Seçer ya da taşır';

  @override
  String get gestureTap => 'Tek parmakla dokun';

  @override
  String get gestureTapDrag => 'Dokun, hemen ardından basıp sürükle';

  @override
  String get gestureThreeTap => 'Üç parmakla dokun';

  @override
  String get gestureTwoDrag => 'İki parmakla sürükle';

  @override
  String get gestureTwoTap => 'İki parmakla dokun';

  @override
  String get gestureZooms => 'Yakınlaştırır';

  @override
  String get goToList => 'Listeye dön';

  @override
  String get haptics => 'Titreşim';

  @override
  String get history => 'Geçmiş';

  @override
  String get historyEmptyText =>
      'Bir bilgisayara bağlandığında süre, bağlantı türü ve gecikme burada görünür.';

  @override
  String get historyEmptyTitle => 'Henüz oturum yok';

  @override
  String get iconBolt => 'Şimşek';

  @override
  String get iconCode => 'Kod';

  @override
  String get iconDesktop => 'Masaüstü';

  @override
  String get iconFolder => 'Klasör';

  @override
  String get iconKeyboard => 'Klavye';

  @override
  String get iconLock => 'Kilit';

  @override
  String get iconMail => 'Posta';

  @override
  String get iconNext => 'İleri';

  @override
  String get iconPlay => 'Oynat';

  @override
  String get iconPrevious => 'Geri';

  @override
  String get iconScreenshot => 'Ekran görüntüsü';

  @override
  String get iconStar => 'Yıldız';

  @override
  String get iconText => 'Metin';

  @override
  String get iconVideo => 'Kamera';

  @override
  String get iconVolume => 'Ses';

  @override
  String get iconWeb => 'Web';

  @override
  String get keep => 'Sakla';

  @override
  String get keepEditing => 'Düzenlemeye devam et';

  @override
  String get keepMine => 'Benimkini koru';

  @override
  String keyActive(String key) {
    return '$key, sonraki tuş için basılı';
  }

  @override
  String get keyBackspace => 'Geri sil';

  @override
  String get keyDelete => 'Sil';

  @override
  String get keyDown => 'Aşağı ok';

  @override
  String get keyLeft => 'Sol ok';

  @override
  String keyLocked(String key) {
    return '$key, kilitli';
  }

  @override
  String get keyRight => 'Sağ ok';

  @override
  String get keyUp => 'Yukarı ok';

  @override
  String get keyboardHide => 'Klavyeyi kapat';

  @override
  String get keyboardLetters => 'Harfler';

  @override
  String get keyboardOpacity => 'Klavye koyuluğu';

  @override
  String get keyboardShift => 'Büyük harf';

  @override
  String get keyboardSymbols => 'Simgeler';

  @override
  String get keysDigits => 'Rakamlar';

  @override
  String get keysFunction => 'Fonksiyon tuşları';

  @override
  String get keysLetters => 'Harfler';

  @override
  String get keysSigns => 'İşaretler';

  @override
  String get keysSpecial => 'Özel tuşlar';

  @override
  String get language => 'Dil';

  @override
  String lastKnownValues(String ago) {
    return 'Son bilinen değerler, $ago';
  }

  @override
  String get leftClick => 'Sol tık';

  @override
  String get licenses => 'Açık kaynak lisansları';

  @override
  String get lock => 'Kilitle';

  @override
  String get lockDone => 'Bilgisayar kilitlendi';

  @override
  String get lockText =>
      'Kilit ekranı uzaktan açılamaz. Bilgisayarı yeniden kullanmak için başına gitmen gerekir.';

  @override
  String get lockTitle => 'Bilgisayar kilitlensin mi?';

  @override
  String get lockedOutText => 'Çok fazla deneme yapıldı. Biraz bekle ve yeniden dene.';

  @override
  String get lockedText => 'Bilgisayarların yalnızca sana açık.';

  @override
  String get lockedTitle => 'Kilitli';

  @override
  String get macroAppFailed => 'Uygulama açılamadı';

  @override
  String get macroAppNotAllowed => 'Bu uygulama PC\'deki izin listesinde yok';

  @override
  String get macroAppNotInFront => 'Uygulamanın penceresi öne gelmedi, tuşlar gönderilmedi';

  @override
  String get macroBusy => 'Başka bir makro çalışıyor';

  @override
  String get macroCancelled => 'Makro durduruldu';

  @override
  String macroFailed(String code) {
    return 'çalışmadı ($code)';
  }

  @override
  String get macroNameHint => 'Örneğin: Sonraki slayt';

  @override
  String get macroSafety =>
      'Makrolar yalnızca tuşlara basar, metin yazar ve PC\'de izin verdiğin uygulamaları ve onlarda web sitelerini açar.';

  @override
  String get macroTooLong =>
      'Bu makro yedeklenemeyecek kadar uzun. Metinleri kısalt ya da makroyu ikiye böl.';

  @override
  String get macros => 'Makrolar';

  @override
  String get macrosEmptyText =>
      'Tek dokunuşla tuş dizisi çalıştır ya da uygulama aç. Hazır bir setle başlayabilirsin.';

  @override
  String get macrosEmptyTitle => 'Henüz makro yok';

  @override
  String get meaningCopy => 'Kopyala';

  @override
  String get meaningCut => 'Kes';

  @override
  String get meaningPaste => 'Yapıştır';

  @override
  String get meaningRefresh => 'Yenile';

  @override
  String get meaningSave => 'Kaydet';

  @override
  String get meaningShowDesktop => 'Masaüstünü göster';

  @override
  String get meaningSwitchWindow => 'Pencere değiştir';

  @override
  String get meaningTaskManager => 'Görev Yöneticisi';

  @override
  String get meaningUndo => 'Geri al';

  @override
  String get mediaMute => 'Sesi kapat ya da aç';

  @override
  String get mediaNext => 'Sonraki';

  @override
  String get mediaPlayPause => 'Oynat ya da duraklat';

  @override
  String get mediaPrevious => 'Önceki';

  @override
  String get mediaStop => 'Durdur';

  @override
  String get mediaVolumeDown => 'Sesi azalt';

  @override
  String get mediaVolumeUp => 'Sesi artır';

  @override
  String get middleClick => 'Orta tık';

  @override
  String milliseconds(int ms) {
    return '$ms ms';
  }

  @override
  String modeButton(String mode) {
    return 'İmleç modu: $mode';
  }

  @override
  String modeChanged(String mode) {
    return '$mode modu';
  }

  @override
  String get modeTouch => 'Dokunma';

  @override
  String get modeTouchHelp => 'Uzak ekrana parmağınla doğrudan dokunursun.';

  @override
  String get modeTrackpad => 'Trackpad';

  @override
  String get modeTrackpadHelp =>
      'Ekran bir dizüstünün trackpad\'i gibi çalışır; imleç parmağının hareketini izler.';

  @override
  String get modifierKeys => 'Basılı tutulan tuşlar';

  @override
  String get monitor => 'Monitör';

  @override
  String moreActionsFor(String name) {
    return 'Diğer işlemler: $name';
  }

  @override
  String get mute => 'Sesi kapat';

  @override
  String get name => 'Ad';

  @override
  String get naturalScroll => 'Doğal kaydırma';

  @override
  String get naturalScrollHelp => 'İçerik parmaklarınla aynı yöne gider';

  @override
  String get networkEthernet => 'Kablolu ağ';

  @override
  String get networkNone => 'Ağ yok';

  @override
  String get networkOther => 'Diğer ağ';

  @override
  String get newMacro => 'Yeni makro';

  @override
  String get noAllowedApps => 'PC uygulamasındaki izin listesi boş. Önce oradan uygulama ekle.';

  @override
  String get noAppForFile => 'Bu dosyayı açacak bir uygulama yok';

  @override
  String get noBrowser =>
      'PC uygulamasında İzinler sayfasından bir tarayıcı ekle, sonra bir kez bağlan';

  @override
  String get noClaude =>
      'PC uygulamasında İzinler sayfasından Claude\'u ekle, sonra bir kez bağlan';

  @override
  String get noKeys => 'Yok';

  @override
  String get noScreenLockText =>
      'Uygulama kilidi telefonunun kendi kilidini kullanır. Telefonunda PIN, desen ya da parmak izi ayarlı değil; bu yüzden telefonu eline alan herkes bilgisayarına bağlanabilir.';

  @override
  String get noScreenLockTitle => 'Telefonunda ekran kilidi yok';

  @override
  String get noSharesText =>
      'PC\'deki uygulamada “Paylaşılan klasörler” bölümünden bir klasör ekle.';

  @override
  String get noSharesTitle => 'Paylaşılan klasör yok';

  @override
  String get noticeInputBlocked =>
      'PC\'de yönetici yetkili bir pencere açık. Windows bu pencerenin uzaktan kullanılmasına izin vermiyor.';

  @override
  String get noticeLocked =>
      'Kilit ekranı uzaktan açılamaz. Biri PC\'nin kilidini açınca görüntü geri gelir.';

  @override
  String get noticeLockedTitle => 'Bilgisayar kilitli';

  @override
  String get onBattery => 'Pille çalışıyor';

  @override
  String get openSettings => 'Ayarları aç';

  @override
  String get openTools => 'Araçları göster';

  @override
  String get pair => 'Eşleştir';

  @override
  String get pairAgain => 'Yeniden eşleştir';

  @override
  String get pairApproveText => 'Bilgisayarında açılan pencerede bu telefona izin ver.';

  @override
  String get pairApproveTitle => 'PC\'de onayla';

  @override
  String get pairBadCodeText => 'PC\'de yazan 12 karakteri kontrol et. Kod her denemede yenilenir.';

  @override
  String get pairBadCodeTitle => 'Kod doğru değil';

  @override
  String get pairBadLinkText =>
      'Bu QR kod Abdy Remote\'a ait değil. PC\'deki uygulamada “Telefon eşleştir” ekranını aç.';

  @override
  String get pairBadLinkTitle => 'Farklı bir QR kod';

  @override
  String get pairBadServerText => 'Adres, PC uygulamasında kodun altında yazar.';

  @override
  String get pairBadServerTitle => 'Sunucu adresi okunamadı';

  @override
  String get pairConnectingText => 'Bu genellikle birkaç saniye sürer.';

  @override
  String get pairConnectingTitle => 'Sunucuya bağlanılıyor';

  @override
  String get pairDeclinedText =>
      'PC\'de istek reddedildi ya da şu an bir uzaktan oturum sürüyor. Yeni bir kodla yeniden dene.';

  @override
  String get pairDeclinedTitle => 'İstek reddedildi';

  @override
  String get pairDoneText => 'Bilgisayar artık listende. Bir dokunuşla bağlanabilirsin.';

  @override
  String pairDoneTitle(String name) {
    return '$name eşleşti';
  }

  @override
  String get pairExpiredText => 'Kodlar 2 dakika geçerlidir. PC\'de yeni bir kod oluştur.';

  @override
  String get pairExpiredTitle => 'Kodun süresi doldu';

  @override
  String get pairFingerprintHint => 'PC\'de şu kod görünmeli:';

  @override
  String get pairInsecureText =>
      'Şifresiz http yalnızca ev ağındaki adresler için kabul edilir. Adres https ile başlamalı.';

  @override
  String get pairInsecureTitle => 'Güvenli olmayan adres';

  @override
  String get pairManualText =>
      'PC\'deki uygulamada “Telefon eşleştir” ekranını aç ve orada yazanları gir.';

  @override
  String get pairManualTitle => 'Kodu elle gir';

  @override
  String get pairNotFoundText =>
      'Kodun süresi dolmuş ya da PC\'nin bağlantısı kopmuş olabilir. PC\'de yeni bir kod oluştur.';

  @override
  String get pairNotFoundTitle => 'Bu kodla bekleyen PC yok';

  @override
  String get pairNotTrustedText =>
      'Yanıt veren cihaz kodu kanıtlayamadı. Eşleştirme güvenlik için durduruldu.';

  @override
  String get pairNotTrustedTitle => 'Kimlik doğrulanamadı';

  @override
  String get pairRateText => 'Bir dakika bekle ve yeniden dene.';

  @override
  String get pairRateTitle => 'Çok fazla deneme';

  @override
  String get pairServerErrorText => 'Sunucu isteği işleyemedi. Biraz sonra yeniden dene.';

  @override
  String get pairServerErrorTitle => 'Sunucu hatası';

  @override
  String get pairTitle => 'Bilgisayar ekle';

  @override
  String get pairingCode => 'Eşleştirme kodu';

  @override
  String get pairingCodeHelp => 'Büyük ya da küçük harf fark etmez';

  @override
  String get panel => 'Panel';

  @override
  String get panelConnecting => 'Bağlanılıyor';

  @override
  String get panelLive => 'Canlı';

  @override
  String get panelNotConnected => 'Bağlı değil';

  @override
  String get pcSound => 'PC sesini telefonda çal';

  @override
  String get pcSoundUnavailable => 'Bu oturumda kullanılamıyor';

  @override
  String get pickerFailed => 'Dosya açılamadı';

  @override
  String get pointerMode => 'İmleç modu';

  @override
  String get pointerSensitivity => 'İmleç hassasiyeti';

  @override
  String get power => 'Güç';

  @override
  String get powerFailed => 'Bilgisayar isteği yerine getirmedi';

  @override
  String get primaryMonitor => 'ana monitör';

  @override
  String get privacyText =>
      'Görüntü, tuşlar ve dosyalar telefonla bilgisayar arasında doğrudan ve şifreli gider; sunucudan geçmez. Uygulama kullanım verisi toplamaz.';

  @override
  String get privacyTitle => 'Gizlilik';

  @override
  String get problemBusyText => 'Bilgisayara şu an başka bir telefon bağlı.';

  @override
  String get problemBusyTitle => 'Bilgisayar meşgul';

  @override
  String get problemCaptureText =>
      'Bilgisayar ekranını paylaşamadı. Ekran kapalı veya kilitli olabilir ya da bir yönetici penceresi açıktır.';

  @override
  String get problemCaptureTitle => 'Görüntü alınamadı';

  @override
  String get problemClockText =>
      'Telefonun ya da bilgisayarın saati yanlış. İkisinde de otomatik saati aç.';

  @override
  String get problemClockTitle => 'Saatler uyuşmuyor';

  @override
  String get problemEndedText => 'Oturum bilgisayardan sonlandırıldı.';

  @override
  String get problemEndedTitle => 'Oturum PC\'de kapatıldı';

  @override
  String get problemHostText => 'PC\'deki uygulamayı yeniden başlat ve tekrar dene.';

  @override
  String get problemHostTitle => 'Bilgisayarda bir hata oluştu';

  @override
  String get problemLostText => 'Ağ kesildi ya da bilgisayar uykuya geçti.';

  @override
  String get problemLostTitle => 'Bağlantı koptu';

  @override
  String get problemNoAnswerText =>
      'Bilgisayar çevrimiçi görünüyor ama yanıt vermiyor. Biraz sonra yeniden dene.';

  @override
  String get problemNoAnswerTitle => 'Yanıt gelmedi';

  @override
  String get problemNoPathText =>
      'Telefon ve bilgisayar birbirine ulaşamıyor. Tailscale\'in ikisinde de açık olduğunu kontrol et.';

  @override
  String get problemNoPathTitle => 'Doğrudan yol bulunamadı';

  @override
  String get problemNotPairedText =>
      'Eşleşme bilgisayardan kaldırılmış. Bağlanmak için yeniden eşleştir.';

  @override
  String get problemNotPairedTitle => 'Eşleşme sona ermiş';

  @override
  String get problemOfflineText => 'Bilgisayar kapalı, uykuda ya da internete bağlı değil.';

  @override
  String get problemOfflineTitle => 'Bilgisayar çevrimdışı';

  @override
  String get problemReplacedText => 'Aynı bilgisayara yeni bir oturum açıldı.';

  @override
  String get problemReplacedTitle => 'Oturum başka yerde açıldı';

  @override
  String get problemShutdownText => 'PC\'deki uygulama kapatıldı ya da bilgisayar kapanıyor.';

  @override
  String get problemShutdownTitle => 'PC uygulaması kapandı';

  @override
  String get quality => 'Görüntü kalitesi';

  @override
  String get qualityBalanced => 'Dengeli';

  @override
  String get qualityBalancedHelp => '1080p, 30 fps';

  @override
  String get qualitySharp => 'Net';

  @override
  String get qualitySharpHelp => 'tam çözünürlük, 20 fps';

  @override
  String get qualitySmooth => 'Akıcı';

  @override
  String get qualitySmoothHelp => '720p, 60 fps\'ye kadar';

  @override
  String get ram => 'Bellek';

  @override
  String get reconnectingText => 'Ağ değişti ya da kesildi';

  @override
  String get reconnectingTitle => 'Yeniden bağlanılıyor';

  @override
  String get regionApply => 'Odaklan';

  @override
  String get regionHint => 'Odaklanılacak bölgeyi parmağınla çiz';

  @override
  String get remoteScreen => 'Uzak masaüstü';

  @override
  String get remove => 'Kaldır';

  @override
  String get removeComputer => 'Bilgisayarı kaldır';

  @override
  String removeShortcut(String key) {
    return 'Kaldır: $key';
  }

  @override
  String get removeStep => 'Adımı kaldır';

  @override
  String get removeText =>
      'Eşleşme iki tarafta da silinir; bu bilgisayarın geçmişi ve makroları telefondan kaldırılır.';

  @override
  String removeTitle(String name) {
    return '$name kaldırılsın mı?';
  }

  @override
  String get removedOnlyHere =>
      'Sunucuya ulaşılamadığı için yalnızca telefondan kaldırıldı. PC uygulamasından da kaldır.';

  @override
  String get rename => 'Yeniden adlandır';

  @override
  String renameHelp(String name) {
    return 'Yalnızca bu telefonda görünür. PC\'deki ad: $name';
  }

  @override
  String get reorder => 'Sırasını değiştir';

  @override
  String get replace => 'Değiştir';

  @override
  String get resetToDefault => 'Sıfırla';

  @override
  String get restoredDeletion => 'Başka bir telefonda silinmiş, bu telefonda duruyor.';

  @override
  String get restoredEmptyText => 'Onay bekleyen kayıt kalmadı.';

  @override
  String get restoredEmptyTitle => 'Hepsi tamam';

  @override
  String get restoredIntro =>
      'Bunlar sunucudaki yedekten geldi, bu telefonda oluşturulmadı. Adımlara bak ve yalnızca tanıdıklarını ekle.';

  @override
  String restoredNotice(int count) {
    return 'Yedekten gelen $count kayıt onayını bekliyor';
  }

  @override
  String get restoredNoticeText => 'Sen inceleyip onaylayana kadar hiçbiri çalışmaz.';

  @override
  String get restoredReplaces =>
      'Bu telefonda farklı bir sürümü var. Sen karar verene kadar o kullanılır.';

  @override
  String get restoredTitle => 'Yedekten gelenler';

  @override
  String get retry => 'Yeniden dene';

  @override
  String get review => 'İncele';

  @override
  String get revokedText => 'Eşleşme bilgisayardan ya da sunucudan kaldırılmış.';

  @override
  String get rightClick => 'Sağ tık';

  @override
  String runMacro(String name) {
    return 'Çalıştır: $name';
  }

  @override
  String get save => 'Kaydet';

  @override
  String get scanAgain => 'Yeniden tara';

  @override
  String get scanCode => 'QR kodu tara';

  @override
  String get scanHelpText =>
      'Bilgisayardaki uygulamada “Telefon eşleştir”e tıkla ve çıkan kodu çerçeveye getir.';

  @override
  String get scanHelpTitle => 'PC\'deki QR kodu okut';

  @override
  String get scrollSensitivity => 'Kaydırma hassasiyeti';

  @override
  String get scrollStrip => 'Kaydırma şeridi';

  @override
  String get send => 'Gönder';

  @override
  String get sendFile => 'Dosya gönder';

  @override
  String get sendWithEnter => 'Gönder ve Enter';

  @override
  String get sensitivity => 'Hassasiyet';

  @override
  String get serverAddress => 'Sunucu adresi';

  @override
  String get serverAddressHelp => 'PC uygulamasında kodun altında yazar';

  @override
  String get serverUnreachableText =>
      'Telefonda Tailscale açık mı? Liste son bilinen hâliyle gösteriliyor.';

  @override
  String get serverUnreachableTitle => 'Sunucuya ulaşılamıyor';

  @override
  String get sessionCount => 'Oturum';

  @override
  String get settings => 'Ayarlar';

  @override
  String get settingsControl => 'Kontrol';

  @override
  String get settingsLook => 'Görünüm';

  @override
  String get settingsPicture => 'Görüntü';

  @override
  String get settingsSecurity => 'Güvenlik';

  @override
  String get settingsWidget => 'Ana ekran widget\'ı';

  @override
  String get setupHostText => 'Dizüstünde Abdy Remote\'u aç ve “Telefon eşleştir”e tıkla.';

  @override
  String get setupHostTitle => 'PC uygulamasını aç';

  @override
  String get setupScanText =>
      'Ekrandaki kodu okut ve PC\'de izin ver. Bunu yalnızca bir kez yaparsın.';

  @override
  String get setupScanTitle => 'QR kodu tara';

  @override
  String get setupTailscaleText =>
      'Telefonda ve bilgisayarda aynı hesapla açık olmalı. Böylece ikisi farklı ağlarda da birbirini bulur.';

  @override
  String get setupTailscaleTitle => 'Tailscale\'i aç';

  @override
  String get setupText => 'Üç adımda telefonundan bilgisayarına ulaş.';

  @override
  String get setupTitle => 'Bilgisayarını ekle';

  @override
  String get share => 'Paylaş';

  @override
  String get shareNoComputer => 'Önce bir bilgisayar eşleştirmen gerekiyor.';

  @override
  String shareSummary(int count, String size) {
    return '$count dosya · $size';
  }

  @override
  String get shareTitle => 'Hangi bilgisayara?';

  @override
  String shareTitleOne(String name) {
    return '$name cihazına gönder';
  }

  @override
  String get sharedFolders => 'Paylaşılan klasörler';

  @override
  String get shortcutExists => 'Bu tuş zaten var';

  @override
  String get show => 'Göster';

  @override
  String get siteAddress => 'Site adresi';

  @override
  String get siteBrowser => 'Tarayıcı';

  @override
  String get siteInvalid => 'http veya https ile başlayan bir adres yaz';

  @override
  String get siteKeys => 'Önce basılacak kısayol';

  @override
  String get siteKeysHelp =>
      'İsteğe bağlı. Zen\'de bir Space seçmek için: Zen ayarlarında o Space\'e kısayol ver, aynısını buraya gir.';

  @override
  String get siteMacroHelp => 'Tarayıcıyı öne getirir ve adresi açar';

  @override
  String get sleep => 'Uyku';

  @override
  String get sleepDone => 'Bilgisayar uykuya geçiyor';

  @override
  String get sleepText => 'Bağlantı kesilir. Bilgisayar uyanana kadar uzaktan ulaşılamaz.';

  @override
  String get sleepTitle => 'Bilgisayar uyku moduna alınsın mı?';

  @override
  String get statistics => 'İstatistikler';

  @override
  String get statisticsHelp =>
      'Oturum sırasında fps, gecikme, çözünürlük ve bağlantı türünü gösterir';

  @override
  String get statusOffline => 'Çevrimdışı';

  @override
  String statusOfflineSeen(String ago) {
    return 'Çevrimdışı · $ago görüldü';
  }

  @override
  String get statusOnline => 'Çevrimiçi';

  @override
  String get statusRevoked => 'Eşleşme kaldırıldı';

  @override
  String get statusUnknown => 'Durum bilinmiyor';

  @override
  String statusUnknownSeen(String ago) {
    return 'Durum bilinmiyor · $ago görüldü';
  }

  @override
  String get stepApp => 'Uygulama aç';

  @override
  String get stepClaude => 'Claude\'da yeni oturum';

  @override
  String get stepDelay => 'Bekle';

  @override
  String get stepHost => 'Bilgisayarın yanıtı bekleniyor';

  @override
  String get stepKeys => 'Tuşlar';

  @override
  String get stepLink => 'Site aç';

  @override
  String get stepMedia => 'Medya';

  @override
  String get stepPath => 'Doğrudan yol aranıyor';

  @override
  String get stepPicture => 'Görüntü bekleniyor';

  @override
  String get stepServer => 'Sunucuya bağlanılıyor';

  @override
  String get stepText => 'Metin yaz';

  @override
  String get stepTextHelp => 'Parola yazma: makrolar sunucuya yedeklenir.';

  @override
  String get stepTextHint => 'Yazılacak metin';

  @override
  String get steps => 'Adımlar';

  @override
  String get stepsEmpty => 'Aşağıdan bir adım ekle. Adımlar sırayla çalışır.';

  @override
  String get stickyKey => 'Dokun: sonraki tuş için. Çift dokun: kilitle';

  @override
  String get swapSides => 'Tuş ve araçların yerini değiştir';

  @override
  String get templateMute => 'Sesi kapat';

  @override
  String get templateNextSlide => 'Sonraki slayt';

  @override
  String get templatePreviousSlide => 'Önceki slayt';

  @override
  String get templateScreenshot => 'Ekran görüntüsü';

  @override
  String get templateShowDesktop => 'Masaüstü';

  @override
  String get templateTaskView => 'Açık pencereler';

  @override
  String get testMacro => 'PC\'de dene';

  @override
  String get textBoxHint => 'Göndermeden önce yaz';

  @override
  String get textBoxMode => 'Metin kutusuyla yaz';

  @override
  String get textBoxModeHelp => 'Kapalıyken her harf anında gider';

  @override
  String get theme => 'Tema';

  @override
  String get themeDark => 'Koyu';

  @override
  String get themeLight => 'Açık';

  @override
  String get toolAirMouse => 'Air mouse';

  @override
  String get toolEnd => 'Bitir';

  @override
  String get toolKeyboard => 'Klavye';

  @override
  String toolMonitor(int number, int count) {
    return 'Ekran $number/$count';
  }

  @override
  String get toolMore => 'Diğer';

  @override
  String get toolRegion => 'Odak';

  @override
  String get toolRegionOff => 'Odağı kaldır';

  @override
  String get toolVoice => 'Dikte';

  @override
  String get torch => 'Fener';

  @override
  String get totalTime => 'Toplam süre';

  @override
  String get trackpadHint => 'Tek parmakla gezdir, iki parmakla kaydır';

  @override
  String get trackpadSurface => 'Trackpad yüzeyi';

  @override
  String get transferBadName => 'Dosya adı kabul edilmedi';

  @override
  String get transferBusy => 'Bilgisayar başka dosyalar gönderiyor. Biraz sonra yeniden dene.';

  @override
  String get transferCancelled => 'İptal edildi';

  @override
  String get transferChanged => 'Dosya gönderilirken değişti';

  @override
  String get transferConnecting => 'Bilgisayara bağlanılıyor';

  @override
  String get transferDeclined => 'Karşı taraf dosyayı kabul etmedi';

  @override
  String transferDoneText(int count) {
    return '$count dosya aktarıldı';
  }

  @override
  String get transferDoneTitle => 'Aktarım tamamlandı';

  @override
  String transferFailedCode(String code) {
    return 'Aktarılamadı ($code)';
  }

  @override
  String transferFailedText(int total, int failed) {
    return '$total dosyadan $failed tanesi aktarılamadı';
  }

  @override
  String get transferFailedTitle => 'Bazı dosyalar aktarılamadı';

  @override
  String get transferForbidden => 'Bu dosya paylaşılmıyor';

  @override
  String get transferHashMismatch => 'Dosya bozuk geldiği için silindi. Yeniden dene.';

  @override
  String get transferInterrupted => 'Uygulama kapandığı için yarıda kaldı';

  @override
  String get transferNoSpace => 'Yeterli boş yer yok';

  @override
  String get transferNotFound => 'Dosya artık orada değil';

  @override
  String transferNotificationMore(String name, int remaining) {
    return '$name ve $remaining dosya daha';
  }

  @override
  String get transferSizeUnknown => 'Dosyanın boyutu öğrenilemedi';

  @override
  String get transferTooLarge => 'Dosya 4 GB sınırını aşıyor';

  @override
  String get transferUnreadable => 'Dosya okunamadı';

  @override
  String get transferWaiting => 'Sırada';

  @override
  String get transfers => 'Aktarımlar';

  @override
  String get transfersEmptyText =>
      'Başka bir uygulamada Paylaş\'a dokunup Abdy Remote\'u seçerek de dosya gönderebilirsin.';

  @override
  String get transfersEmptyTitle => 'Henüz aktarım yok';

  @override
  String get typicalDelay => 'Tipik gecikme';

  @override
  String get typicalFirstFrame => 'Tipik ilk kare süresi';

  @override
  String get understood => 'Anladım';

  @override
  String get unknownApp => 'Bilinmeyen uygulama';

  @override
  String get unlock => 'Kilidi aç';

  @override
  String get unlockReason => 'Bilgisayarlarına ulaşmak için kimliğini doğrula';

  @override
  String get unmute => 'Sesi aç';

  @override
  String get upload => 'Yükleme';

  @override
  String uptime(String duration) {
    return '$duration süredir açık';
  }

  @override
  String get useIt => 'Kullan';

  @override
  String version(String version) {
    return 'Sürüm $version';
  }

  @override
  String get voiceDenied => 'Mikrofon izni yok';

  @override
  String get voiceFailed => 'Konuşma tanınamadı. Yeniden dene.';

  @override
  String get voiceHint => 'Söylediklerin burada görünür';

  @override
  String get voiceLanguage => 'Konuşma dili';

  @override
  String get voiceLanguageMissing => 'Bu dil telefonda yüklü değil';

  @override
  String get voiceListening => 'Dinliyor';

  @override
  String get voiceNetwork => 'Konuşma tanıma için internet gerekiyor';

  @override
  String get voiceNoSpeech => 'Bir şey duyulmadı';

  @override
  String get voiceStart => 'Dinlemeyi başlat';

  @override
  String get voiceStop => 'Dinlemeyi bitir';

  @override
  String get voiceTitle => 'Sesle yaz';

  @override
  String get voiceUnavailable => 'Bu telefonda konuşma tanıma hizmeti yok';

  @override
  String get volume => 'Ses düzeyi';

  @override
  String get wake => 'Uyandır';

  @override
  String get wakeAlreadyOn => 'Bilgisayar zaten açık';

  @override
  String get wakeFailed => 'Uyandırma isteği gönderilemedi';

  @override
  String get wakeSent => 'Uyandırma isteği gönderildi. Bir dakika kadar sürebilir.';

  @override
  String get wakeUnavailableText =>
      'Uyandırma yalnızca bilgisayar evdeki sunucuyla aynı kablolu ağdaysa ve ağ kartı destekliyorsa çalışır.';

  @override
  String get wakeUnavailableTitle => 'Bu bilgisayar uyandırılamıyor';

  @override
  String get widgetAdd => 'Ana ekrana ekle';

  @override
  String get widgetAddByHand =>
      'Ana ekranda boş bir yere basılı tut ve widget listesinden Abdy Remote\'u seç';

  @override
  String get widgetAddHelp => 'Bilgisayarın durumu ve ilk iki makron';

  @override
  String get widgetComputer => 'Gösterilecek bilgisayar';

  @override
  String widgetOffline(String time) {
    return 'Çevrimdışı · $time';
  }

  @override
  String widgetOnline(String time) {
    return 'Çevrimiçi · $time';
  }
}
