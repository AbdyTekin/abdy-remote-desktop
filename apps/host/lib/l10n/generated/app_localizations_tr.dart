// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class L10nTr extends L10n {
  L10nTr([String locale = 'tr']) : super(locale);

  @override
  String get appName => 'Abdy Remote Desktop';

  @override
  String get navOverview => 'Genel bakış';

  @override
  String get navDevices => 'Telefonlar';

  @override
  String get navPermissions => 'İzinler';

  @override
  String get navSettings => 'Ayarlar';

  @override
  String get statusReady => 'Bağlanmaya hazır';

  @override
  String get statusReadyBody => 'Eşleştirdiğin telefonlar bu bilgisayara bağlanabilir.';

  @override
  String get statusReadyNoDevices => 'Sunucuya bağlı. Şimdi bir telefon eşleştir.';

  @override
  String get statusConnecting => 'Sunucuya bağlanılıyor';

  @override
  String get statusOffline => 'Sunucuya ulaşılamıyor';

  @override
  String get statusNotConfigured => 'Kurulum tamamlanmadı';

  @override
  String get statusNotConfiguredBody =>
      'Telefonunun bu bilgisayarı bulabilmesi için önce sunucu adresini gir.';

  @override
  String get errorUnreachable =>
      'Tailscale açık mı ve sunucu çalışıyor mu? Bağlantı kendiliğinden yeniden denenir.';

  @override
  String get errorDisconnected => 'Bağlantı koptu. Kendiliğinden yeniden denenir.';

  @override
  String get errorClockSkew => 'Bu bilgisayarın saati yanlış. Windows ayarlarından saati eşitle.';

  @override
  String get errorUnavailable =>
      'Sunucu çalışıyor ama veritabanına ulaşamıyor. Kendiliğinden yeniden denenir.';

  @override
  String errorOther(String code) {
    return 'Sunucu bağlantıyı reddetti ($code).';
  }

  @override
  String get retryNow => 'Şimdi dene';

  @override
  String sessionScreenTitle(String device) {
    return '$device ekranını görüyor';
  }

  @override
  String get sessionScreenBody =>
      'Telefon bu bilgisayarın ekranını görüyor ve onu kontrol edebiliyor.';

  @override
  String sessionDataTitle(String device) {
    return '$device bağlı';
  }

  @override
  String get sessionDataBody =>
      'Telefon bilgisayarın durumunu görüyor, makro çalıştırabiliyor ve dosya aktarabiliyor. Ekran paylaşılmıyor.';

  @override
  String get sessionConnecting => 'Bağlanıyor';

  @override
  String get sessionConnected => 'Bağlı';

  @override
  String get sessionReconnecting => 'Bağlantı yenileniyor';

  @override
  String sessionSince(String time) {
    return 'Başlangıç: $time';
  }

  @override
  String get endSession => 'Oturumu bitir';

  @override
  String pillScreen(String device) {
    return '$device ekranı görüyor';
  }

  @override
  String pillData(String device) {
    return '$device bağlı, ekran paylaşılmıyor';
  }

  @override
  String get pillEnd => 'Bitir';

  @override
  String get setupTitle => 'Başlamak için üç adım';

  @override
  String get setupServer => 'Sunucu adresini gir';

  @override
  String get setupServerBody => 'Ev sunucunun Tailscale adresi.';

  @override
  String get setupPhoneApp => 'Telefona uygulamayı kur';

  @override
  String get setupPhoneAppBody => 'Telefonda da Tailscale açık olmalı.';

  @override
  String get setupPair => 'Telefonu eşleştir';

  @override
  String get setupPairBody => 'QR kodu telefonla okut ve isteği burada onayla.';

  @override
  String get setupEnterServer => 'Adresi gir';

  @override
  String get pairPhone => 'Telefon eşleştir';

  @override
  String get pairPhoneBody => 'Yeni bir telefona bu bilgisayarı kontrol etme izni ver.';

  @override
  String pairedPhones(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count telefon eşleşmiş',
      zero: 'Eşleşmiş telefon yok',
    );
    return '$_temp0';
  }

  @override
  String get receivedFiles => 'Gelen dosyalar';

  @override
  String get openFolder => 'Klasörü aç';

  @override
  String get pairTitle => 'Telefonu eşleştir';

  @override
  String get pairStep1 => 'Telefonda Abdy Remote Desktop\'ı aç.';

  @override
  String get pairStep2 => 'Yeni bilgisayar eklemeyi seç ve kodu okut.';

  @override
  String get pairStep3 => 'Gelen isteği bu ekranda onayla.';

  @override
  String get pairManual => 'Kamera yoksa bu kodu yaz';

  @override
  String pairServer(String server) {
    return 'Sunucu: $server';
  }

  @override
  String get pairQrLabel => 'Eşleştirme QR kodu';

  @override
  String pairExpiresIn(int seconds) {
    return '$seconds sn geçerli';
  }

  @override
  String get pairPreparing => 'Kod hazırlanıyor';

  @override
  String pairApproveTitle(String device) {
    return '$device bu bilgisayarı kontrol etmek istiyor';
  }

  @override
  String get pairApproveBody =>
      'Onaylarsan bu telefon ekranını görebilir, fare ve klavyeyi kullanabilir ve dosya gönderebilir. Yalnızca kendi telefonunu onayla.';

  @override
  String get pairFingerprint => 'Telefonun kimliği';

  @override
  String get pairAlreadyPaired => 'Bu telefon zaten eşleşmiş. Onaylarsan eşleşme yenilenir.';

  @override
  String get pairApprove => 'Onayla';

  @override
  String get pairDecline => 'Reddet';

  @override
  String pairDone(String device) {
    return '$device eşleşti';
  }

  @override
  String get pairDoneBody => 'Telefon artık bu bilgisayara bağlanabilir.';

  @override
  String get pairFailedTitle => 'Eşleştirme tamamlanmadı';

  @override
  String get pairFailedOffline => 'Sunucuya bağlı değilken eşleştirme yapılamaz.';

  @override
  String get pairFailedExpired => 'Süre doldu. Yeni bir kodla yeniden dene.';

  @override
  String get pairFailedProof =>
      'Telefonun gönderdiği kod doğrulanamadı. Güvenlik için kod iptal edildi.';

  @override
  String get pairFailedLeft => 'Onay telefona ulaşmadı. Eşleşme kaydedilmedi.';

  @override
  String get pairNewCode => 'Yeni kod';

  @override
  String get done => 'Tamam';

  @override
  String get close => 'Kapat';

  @override
  String get cancel => 'Vazgeç';

  @override
  String get save => 'Kaydet';

  @override
  String get remove => 'Kaldır';

  @override
  String get devicesBody => 'Bu bilgisayarı yalnızca buradaki telefonlar kontrol edebilir.';

  @override
  String get devicesEmpty => 'Henüz telefon yok';

  @override
  String get devicesEmptyBody => 'Bir telefon eşleştirdiğinde burada görünür.';

  @override
  String devicePairedAt(String date) {
    return '$date tarihinde eşleşti';
  }

  @override
  String deviceLastSession(String date) {
    return 'Son oturum: $date';
  }

  @override
  String get deviceNeverConnected => 'Henüz bağlanmadı';

  @override
  String get deviceConnected => 'Şimdi bağlı';

  @override
  String get revoke => 'Eşleşmeyi kaldır';

  @override
  String revokeTitle(String device) {
    return '$device kaldırılsın mı?';
  }

  @override
  String get revokeBody =>
      'Telefon erişimini hemen kaybeder ve açık oturumu biter. Yeniden bağlanmak için baştan eşleştirmek gerekir.';

  @override
  String get permissionsBody =>
      'Telefonların bu bilgisayarda neler yapabileceğini belirle. Bu ayarlar yalnızca buradan değişir.';

  @override
  String get clipboardTitle => 'Pano eşitleme';

  @override
  String get clipboardBody =>
      'Oturum sürerken kopyalanan metin iki cihazda da olur. Parola yöneticilerinin gizlediği metinler gönderilmez.';

  @override
  String get receiveTitle => 'Gelen dosyalar';

  @override
  String get receiveBody => 'Telefondan gelen dosyalar yalnızca bu klasöre kaydedilir.';

  @override
  String get changeFolder => 'Değiştir';

  @override
  String get sharedTitle => 'Paylaşılan klasörler';

  @override
  String get sharedBody => 'Telefon yalnızca bu klasörlerdeki dosyaları görüp indirebilir.';

  @override
  String get sharedEmpty => 'Paylaşılan klasör yok. Telefon bilgisayardaki dosyaları göremez.';

  @override
  String get addFolder => 'Klasör ekle';

  @override
  String get appsTitle => 'Makroların açabileceği uygulamalar';

  @override
  String get appsBody =>
      'Telefondaki makrolar yalnızca bu listedeki uygulamaları açabilir. Komut veya parametre gönderemez; yalnızca \"Site açabilir\" işaretli olanlara web adresi verebilir.';

  @override
  String get opensLinks => 'Site açabilir';

  @override
  String get opensLinksBody => 'Makrolar bu uygulamada http ve https adresleri açabilir';

  @override
  String get claudeAppBody => 'Makrolar Code sekmesinde yeni oturum başlatabilir';

  @override
  String get appsEmpty => 'İzin verilen uygulama yok. Makrolar uygulama açamaz.';

  @override
  String get addApp => 'Uygulama seç';

  @override
  String get suggestions => 'Hızlı ekle';

  @override
  String get appNotSupported => 'Yalnızca .exe uzantılı uygulamalar eklenebilir.';

  @override
  String get pickFolderShare => 'Paylaşılacak klasörü seç';

  @override
  String get pickFolderReceive => 'Gelen dosyalar için klasör seç';

  @override
  String get pickApp => 'İzin verilecek uygulamayı seç';

  @override
  String get pickAppFilter => 'Uygulamalar';

  @override
  String get appNotepad => 'Not Defteri';

  @override
  String get appCalculator => 'Hesap Makinesi';

  @override
  String get appExplorer => 'Dosya Gezgini';

  @override
  String get settingsBody => 'Bu bilgisayarın bağlantısı, davranışı ve görünümü.';

  @override
  String get settingsConnection => 'Bağlantı';

  @override
  String get serverLabel => 'Sunucu adresi';

  @override
  String get serverHint => 'https://sunucu.tailnet-adi.ts.net';

  @override
  String get serverHelp =>
      'Adres https olmalı. http yalnızca yerel ağdaki adreslerde kabul edilir.';

  @override
  String get serverInvalid => 'Bu bir sunucu adresi değil.';

  @override
  String get serverInsecure =>
      'Şifresiz http yalnızca yerel ağ veya Tailscale adresleriyle kullanılabilir.';

  @override
  String get nameLabel => 'Bilgisayar adı';

  @override
  String get nameHelp => 'Telefonda bu adla görünür.';

  @override
  String get nameInvalid => '1 ile 64 karakter arasında bir ad yaz.';

  @override
  String get settingsBehavior => 'Çalışma';

  @override
  String get keepAwakeTitle => 'Prizdeyken uyanık tut';

  @override
  String get keepAwakeBody =>
      'Bilgisayar prizdeyken ekran kapanmaz, uyku ve otomatik kilit devreye girmez. Kilitli bir bilgisayar telefondan yönetilemez.';

  @override
  String get autostartTitle => 'Windows ile başlat';

  @override
  String get autostartBody => 'Oturum açtığında arka planda çalışır.';

  @override
  String get autostartFailed => 'Windows bu değişikliğe izin vermedi.';

  @override
  String get settingsAppearance => 'Görünüm';

  @override
  String get languageLabel => 'Dil';

  @override
  String get languageSystem => 'Sistem dili';

  @override
  String get appearanceLabel => 'Tema';

  @override
  String get appearanceSystem => 'Sistem';

  @override
  String get appearanceLight => 'Açık';

  @override
  String get appearanceDark => 'Koyu';

  @override
  String get settingsAbout => 'Hakkında';

  @override
  String aboutVersion(String version) {
    return 'Sürüm $version';
  }

  @override
  String get aboutBody =>
      'Görüntü, girdi ve dosyalar telefonla bu bilgisayar arasında doğrudan ve şifreli gider. Uygulama kendi sunucundan başka hiçbir yere bağlanmaz.';

  @override
  String get aboutFingerprint => 'Bu bilgisayarın kimliği';

  @override
  String get aboutLicenses => 'Açık kaynak lisansları';

  @override
  String get aboutLog => 'Son olaylar';

  @override
  String get aboutLogBody =>
      'Yalnızca durum ve hata kodları tutulur. Yazdıkların, pano ve dosya adları kaydedilmez.';

  @override
  String get aboutLogEmpty => 'Kayıt yok.';

  @override
  String get trayOpen => 'Aç';

  @override
  String get trayQuit => 'Çıkış';

  @override
  String get closeHintTitle => 'Arka planda çalışmaya devam ediyor';

  @override
  String get closeHintBody =>
      'Tamamen kapatmak için bildirim alanındaki simgeye sağ tıklayıp Çıkış\'ı seç.';

  @override
  String get filesReceivedTitle => 'Dosya alındı';

  @override
  String filesReceivedBody(int others, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      others,
      locale: localeName,
      other: '$name ve $others dosya daha',
      zero: '$name',
    );
    return '$_temp0';
  }

  @override
  String monitorName(int number) {
    return 'Ekran $number';
  }

  @override
  String get unnamedPhone => 'Adsız telefon';

  @override
  String get pairFailedSession =>
      'Bir telefon bağlıyken yeni telefon eşleştirilemez. Bağlı telefon bu penceredeki düğmelere basabilir. Önce oturumu bitir.';

  @override
  String get pairApproveBlocked =>
      'Bir telefon bağlıyken onay verilemez, çünkü onay düğmesine o telefon basmış olabilir. Önce oturumu bitir.';

  @override
  String get permissionsBlockedTitle => 'İzinler oturum sürerken değiştirilemez';

  @override
  String get permissionsBlockedBody =>
      'Bağlı telefon bu penceredeki düğmelere basabilir ve kendi yetkisini artırabilir. Değişiklik için önce oturumu bitir.';
}
