# Uygulama anlatım videosu: metin

Her bölüm videoda bir sahnedir. Başlıktaki `[...]` ekranda ne göründüğünü söyler. Metni doğal hızında
oku; sahnenin süresi metne göre ayarlandı, erken bitirirsen bekle. Toplam yaklaşık 15 dakika.

## a01 [slide:kapak]
Merhaba, ben Abdullah Tekin. Bu videoda Mobile Programming dersi için hazırladığım Abdy Remote Desktop projesini anlatacağım. Uygulama, Android telefonumdan Windows dizüstümü yönetmemi sağlıyor; üstelik telefon, dizüstü ve sunucu farklı ağlardayken bile. İlk yarıda kodu ve modüllerin birbiriyle ilişkisini, ikinci yarıda uygulamanın kullanımını göstereceğim.

## a02 [slide:neden]
Çıkış noktam Chrome Remote Desktop. Her gün kullanıyorum, altyapısı sağlam ama telefonda rahat değil. Ekran görüntülerinde piksel saydım: araç çubuğu açıkken uzak bilgisayara telefon ekranının yalnızca yüzde 55'i kalıyor. Yazı yazmak için metni önce bir kutuya girip sonra göndermek gerekiyor. Telefonun sensörleri ve paylaşım menüsü de hiç kullanılmıyor. Ben bağlantı fikrini koruyup mobil tarafı baştan tasarlamak istedim.

## a03 [slide:mimari]
Sistem üç parçadan oluşuyor. Telefonda Flutter ile yazılmış Android uygulaması, dizüstünde yine Flutter ile yazılmış Windows uygulaması, evde de TrueNAS üzerinde Docker ile çalışan Dart sunucusu var. Üçü de Tailscale özel ağında, yani internete açık bir port yok. Buradaki en önemli karar şu: sunucu yalnızca cihazları buluşturuyor. Kim çevrimiçi, kim kiminle eşleşmiş ve bağlantı bilgisi neyse onu iletiyor. Bağlantı kurulunca görüntü, girdi ve dosyalar WebRTC ile doğrudan telefon ve dizüstü arasında akıyor.

## a04 [slide:moduller]
Kod tek bir depoda, Dart workspace olarak duruyor. Ortadaki protocol paketi üç uygulamanın ortak dili: bütün mesajlar, imzalar ve kurallar yalnızca burada tanımlı. Onun üstünde rtc paketi var; sunucu bağlantısını ve WebRTC oturumunu yönetiyor, telefon ve dizüstü aynı kodu kullanıyor. ui paketi ortak temayı ve yazı tiplerini taşıyor. Sunucu yalnızca protocol'e bağlı, Flutter'dan haberi bile yok. Bu yapının faydası şu: bir mesajı değiştirdiğimde üç uygulama aynı anda, aynı pull request içinde güncelleniyor.

## a05 [kod:packages/protocol/lib/src/envelope.dart@  final int version;]
Şimdi koda bakalım. Bu sınıf, sunucudan geçen her mesajın zarfı. İçinde sürüm, tür, gönderen, alıcı, zaman ve asıl veri var. En alttaki sig alanı gönderen cihazın Ed25519 imzası. İmza diğer bütün alanları kapsıyor. Yani sunucu ele geçse bile mesajın ne göndereni ne de içeriği değiştirilebilir, çünkü sunucuda cihazların özel anahtarı yok.

## a06 [kod:packages/protocol/lib/src/envelope.dart@class ReplayGuard {]
İmza tek başına yetmiyor. Biri geçerli bir mesajı kaydedip sonra yeniden gönderebilir. ReplayGuard bunu engelliyor: iki dakikadan eski mesajları reddediyor ve gördüğü mesaj numaralarını hatırlıyor. Aynı mesaj ikinci kez gelirse geçmiyor.

## a07 [kod:packages/protocol/lib/src/pairing.dart@class PairingCode {]
Cihazların birbirini ilk tanıması da burada. Dizüstü 12 karakterlik, 120 saniye geçerli ve tek kullanımlık bir kod üretiyor. Telefon kodu QR ile okuyor ya da elle giriyor. Kod sunucuya hiç gitmiyor; sunucu yalnızca koddan türetilmiş bir arama anahtarı ve bir kanıt görüyor. Böylece araya giren biri kendi anahtarını telefonun anahtarı gibi gösteremiyor. Son adımda da dizüstünde benim onayım gerekiyor.

## a08 [kod:packages/protocol/lib/src/file_transfer.dart@String sanitizeFileName(String name) {]
Güvenlik kurallarından bir örnek daha. Telefondan gelen dosya adına güvenmiyorum. Adın içinde klasör ayırıcı, iki nokta ya da görünmez karakter varsa dosya reddediliyor. Böylece hiçbir dosya izin verilen klasörün dışına yazılamıyor. Var olan bir dosyanın üstüne de yazılmıyor, yeni ad veriliyor. Bu kuralların hepsinin reddetme testi var.

## a09 [kod:apps/server/lib/src/hub/hub.dart@Future<void> handle(DeviceSession sender, Envelope message, String frame) async {]
Sunucuya geçelim. Hub sınıfı kimin bağlı olduğunu biliyor ve mesajları yönlendiriyor. Buradaki kural basit: iki cihaz eşleşmemişse mesaj iletilmiyor, alıcı çevrimdışıysa gönderene hata dönüyor. Mesajın metni hiç değiştirilmeden, olduğu gibi iletiliyor; çünkü imzayı karşı taraf kontrol edecek. Kayıtlar PostgreSQL'de: cihazlar, eşleşmeler, son görülme, oturum geçmişi ve senkronize edilen makrolar.

## a10 [kod:infra/compose.yaml@services:]
Sunucunun kurulumu bu Docker Compose dosyası. Dört konteyner var: Tailscale, sunucu, veritabanı ve gece yedeği. Hiçbirinde dışarı açılan port yok. Veritabanı konteynerinin internete çıkışı da kapalı. Bunu bir otomatik test denetliyor; biri yanlışlıkla port eklerse test kırılıyor.

## a11 [kod:packages/rtc/lib/src/rtc_link.dart@  Future<void> _open() async {]
rtc paketinin merkezi RtcLink. Bir WebRTC bağlantısı ve dört veri kanalı açıyor. İmleç hareketi sırasız ve tekrarsız kanaldan gidiyor, çünkü geciken bir imleç konumunun değeri yok. Tıklar ve tuşlar sıralı ve güvenilir kanaldan gidiyor, çünkü tek bir tık bile kaybolmamalı. Dosyalar ve telemetri için de ayrı kanallar var. Ağ koparsa oturum kapanmıyor; yeni yol bulunana kadar bekleyip kaldığı yerden sürüyor.

## a12 [kod:packages/rtc/lib/src/address_filter.dart@bool isAllowedCandidate(String candidate) {]
Bağlantı adayları burada süzülüyor. WebRTC normalde genel internet adreslerini de dener. Ben yalnızca yerel ağ ve Tailscale adreslerine izin veriyorum. Diğer adaylar hem gönderirken hem alırken atılıyor.

## a13 [kod:apps/host/lib/src/session/session_controller.dart@class SessionController]
Windows uygulamasında oturumlara SessionController karar veriyor. Aynı anda tek telefon bağlanabiliyor. Aynı telefon yeniden bağlanırsa eski oturumun yerine geçiyor, başka bir telefon ise meşgul yanıtı alıyor. Oturum başladığında ekranın üstünde kapatılamayan bir çubuk çıkıyor. Çubuk gösterilemezse oturum da açılmıyor; yani bilgisayar gizlice izlenemiyor.

## a14 [kod:apps/host/lib/src/input/send_input_injector.dart@class SendInputInjector]
Telefondan gelen dokunuşlar Windows'un SendInput fonksiyonuyla gerçek girdiye dönüşüyor. Yazı, tuş kodu olarak değil Unicode olarak gidiyor. Bu yüzden bilgisayarın klavye düzeni ne olursa olsun ğ, ü, ş, ı, ö ve ç doğru çıkıyor. Oturum bittiğinde basılı kalan bütün tuşlar bırakılıyor.

## a15 [kod:apps/mobile/lib/src/session/gesture_engine.dart@class GestureEngine]
Mobil tarafta en çok uğraştıran parça hareket motoru. Tek dokunuş, çift dokunup sürükleme, iki parmakla kaydırma ve yakınlaştırma birbirine çok benziyor. Bunları ayıran kodu arayüzden tamamen bağımsız yazdım. Böylece parmak hareketlerini testte taklit edip her birini telefonsuz deneyebiliyorum.

## a16 [kod:apps/mobile/lib/src/data/database.dart@class AppDatabase]
Telefondaki veriler SQLite'ta, drift kütüphanesiyle. Bilgisayarlar, oturum geçmişi, kısayol düzeni, makrolar, aktarımlar ve ayarlar burada. Sunucu kapalıyken de bilgisayar listesi açılıyor. Yapılan değişiklikler senkron kuyruğuna yazılıyor ve bağlantı gelince sunucuya gidiyor. Cihazın özel anahtarı ise bu veritabanında değil, Android Keystore ile korunan güvenli depoda.

## a17 [slide:kalite]
Kaliteyi nasıl denetledim? Beş yüzden fazla otomatik test var ve her değişiklik GitHub Actions'ta bu testlerden geçiyor. Kodu yazarken yapay zekâ kodlama ajanları kullandım. Ne yapılacağı, kabul ölçütleri ve güvenlik kuralları PRD dokümanında yazılı; ajanlar bu kurallara göre çalıştı. Bir ajanın yazdığını başka bir ajan inceledi. Bu incelemeler gerçek hatalar buldu; örneğin bilgisayar uykudan uyanınca kendini çevrimiçi sanabiliyordu. Hepsi düzeltildi ve her biri için test eklendi.

## b01 [slide:kullanim]
Şimdi uygulamayı kullanalım. Önce bilgisayarı ekleyeceğim, sonra ekranına bağlanıp yöneteceğim, ardından diğer özelliklere geçeceğim.

## b02 [clip:kurulum]
Uygulamayı ilk açtığımda bilgisayar listesi boş ve üç kurulum adımı görünüyor: Tailscale'i aç, PC uygulamasını aç, QR kodu tara. Bu adımlar yalnızca liste boşken çıkıyor. Chrome Remote Desktop'ta cihaz ekli olsa bile ekranın yarısını kaplıyorlardı.

## b03 [clip:host-eslestirme]
Dizüstünde uygulamayı açıp Telefon eşleştir düğmesine basıyorum. Ekranda bir QR kod ve kamerası olmayanlar için elle yazılabilen bir kod çıkıyor. Altta kalan süre görünüyor; iki dakika dolunca kod geçersiz oluyor.

## b04 [clip:eslestirme]
Telefonda kodu okutuyorum ya da elle giriyorum. Telefon bilgisayarın onayını beklerken ekranda kısa bir kod gösteriyor. Aynı kod dizüstünde de yazıyor. İkisi aynıysa doğru telefon olduğundan eminim ve izin veriyorum. Artık bilgisayar listemde.

## b05 [clip:ana-ekran]
Ana ekranda bilgisayarımın kartı var. Çevrimiçi olup olmadığı, pili ve işlemci kullanımı yazıyor. Kapalıysa en son ne zaman görüldüğünü söylüyor. Altta sık kullandığım makrolar duruyor. Menü yok, her şey tek ekranda.

## b06 [clip:baglan]
Bağlan'a basıyorum ve bilgisayarımın ekranı geliyor. Videoda gizlilik için örnek bir bilgisayar görüntüsü kullanıyorum. Gerçek dizüstümle yaptığım testte ilk kare çoğunlukla bir saniyenin altında geldi. İlk bağlantıda dokunma rehberi açılıyor ve hangi hareketin ne yaptığını gösteriyor.

## b07 [clip:oturum-dikey]
Telefon dikken ekranın üstünde bilgisayar, altında geniş bir trackpad alanı var. Parmağımı gezdirince imleç hareket ediyor. İmleci telefon kendisi çizdiği için hareket gecikmesiz görünüyor. Bir dokunuş sol tık, iki parmakla dokunuş sağ tık, iki parmakla sürükleme kaydırma yapıyor.

## b08 [clip:oturum-yatay]
Telefonu yan çevirince görüntü büyüyor. Kısayol tuşları solda, araçlar sağda, ikisi de görüntünün yanındaki boş alanda. Uzak ekranın hiçbir pikselini kapatmıyorlar. Aynı piksel yöntemiyle ölçtüm: telefon ekranının yüzde 72'si bilgisayarı gösteriyor. Bu oran Chrome Remote Desktop'ta yüzde 55'ti. İstersem araçları tek dokunuşla tamamen gizleyebiliyorum.

## b09 [clip:yazma]
Klavyeyi açıyorum ve doğrudan yazıyorum. Bu, uygulamanın kendi klavyesi: saydam, görüntünün üzerine geliyor ve onu yukarı itmiyor. Kutu yok, gönder düğmesi yok; her harf anında bilgisayara gidiyor. Türkçe karakterler de doğru çıkıyor. Ctrl, Alt, Shift ve Windows tuşlarına bir kez dokununca sonraki tuş için, iki kez dokununca kilitli kalıyorlar. Bu çubuğu ayarlardan istediğim gibi düzenleyebiliyorum.

## b09b [clip:odak]
Bazen ekranın yalnızca bir bölümü gerekiyor. Odak'a basıp bölgeyi parmağımla çiziyorum. Artık yalnızca orası görünüyor ve ben odağı kaldırana kadar imleç dışarı çıkamıyor. Bilgisayara birden çok monitör bağlıysa hemen yanındaki düğmeyle aralarında geçiyorum.

## b10 [clip:kalite]
Diğer menüsünde görüntü kalitesi var. Akıcı mod hareketli içerik için, Net mod küçük yazıları okumak için, Dengeli de günlük kullanım için. Mod değişince oturum kesilmiyor. İstatistikleri açınca saniyedeki kareyi, gecikmeyi ve bağlantının yerel ağdan mı Tailscale üzerinden mi gittiğini görüyorum. Bilgisayarın sesini telefondan da duyabiliyorum.

## b11 [clip:air-mouse]
Air mouse jiroskopu kullanıyor. Ortadaki alana basılı tutup telefonu çevirince imleç hareket ediyor, parmağımı kaldırınca hemen duruyor. Dizüstü televizyona bağlıyken ya da sunum yaparken işe yarıyor. Hassasiyetini buradan ayarlayabiliyorum.

## b12 [clip:dikte]
Yazmak yerine konuşabiliyorum da. Söylediklerim önce burada metin olarak görünüyor, gerekirse düzeltiyorum, sonra bilgisayara gönderiyorum.

## b13 [clip:panel]
PC paneli için ekrana bağlanmam gerekmiyor. İşlemci, bellek, pil, disk ve ağ durumu canlı geliyor. Alttan müziği oynatıp durdurabiliyor, sesi ayarlayabiliyorum. En altta uyku ve kilitleme var. Kilitlemeyi seçince uygulama, bilgisayarı uzaktan açamayacağım konusunda beni uyarıyor.

## b14 [clip:makro]
Makrolar tek dokunuşla iş yaptırıyor. Tarayıcıda bir siteyi açabiliyor ya da Claude'da hazır bir metinle yeni oturum başlatabiliyorum. Başka işler için tuş, metin, uygulama, medya ve bekleme adımlarını sırayla ekliyorum. Hangi uygulamaların açılabileceğine yalnızca dizüstünde karar veriliyor ve serbest komut çalıştırma bilerek yok. Makrolar sunucuya yedekleniyor; yeni bir telefona geçersem geri geliyorlar.

## b15 [clip:paylas]
Dosya göndermek için uygulamayı açmam bile gerekmiyor. Galeride bir fotoğraf seçip Paylaş menüsünden PC'ye gönder diyorum. Aktarım arka planda sürüyor, ilerlemeyi bildirimde görüyorum. Dosya bitince özeti karşılaştırılıyor, bozuk dosya kabul edilmiyor. Yüz megabaytlık dosyayla iki yönde denedim, ikisinde de birebir aynı çıktı.

## b16 [clip:dosyalar]
Ters yönde, bilgisayarda paylaştığım klasörlere göz atıp dosya indirebiliyorum. Hangi klasörlerin görüneceğine yalnızca dizüstünden karar veriliyor; başlangıçta hiçbiri paylaşılmıyor.

## b17 [clip:host-oturum]
Dizüstü tarafında oturum boyunca ekranın üstünde hangi telefonun bağlı olduğu yazıyor. Buradan tek tıkla oturumu bitirebiliyorum. Telefonumu kaybedersem de Telefonlar sayfasından eşleşmeyi iptal ediyorum ve o telefon bir daha bağlanamıyor.

## b18 [clip:kilit]
Telefon tarafında uygulama açılırken ve bir dakikadan uzun arka planda kalınca parmak izi ya da PIN istiyor. Geçmiş ekranında oturumlarımın süresi, bağlantı türü ve gecikmesi duruyor. Uygulama Türkçe ve İngilizce, açık ve koyu temayla çalışıyor.

## b19 [slide:sinirlar]
Sınırlarını da söyleyeyim. Windows kilit ekranını ve yönetici onayı penceresini yönetemiyorum; Chrome Remote Desktop bunu yapabiliyor. Yalnızca Android ve Windows destekleniyor. Telefonda Tailscale'in açık olması da gerekiyor.

## b20 [slide:son]
Özetle, telefonun yeteneklerini gerçekten kullanan, kendi sunucumda çalışan ve aylık maliyeti olmayan bir uzak masaüstü ortaya çıktı. Kaynak kodun tamamı ve dokümanlar GitHub'da. İzlediğiniz için teşekkür ederim.
