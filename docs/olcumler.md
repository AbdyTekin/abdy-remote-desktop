# Ölçümler

Her satır gerçekten çalıştırılmış bir ölçümdür; ölçülmeyen değer yazılmaz.

## T-005: Windows ekran yakalama (R-02)

24 Aralık 2026. Dizüstü: HP OMEN, Intel 12. nesil, 20 mantıksal çekirdek, 2560×1440 ekran.
Yöntem: aynı süreçte iki `RtcLink`; biri ekranı yakalayıp gönderiyor, diğeri çözüp gösteriyor.
Pencere kendi görüntüsünü de gösterdiği için içerik sürekli değişiyor. Kodlayıcı libvpx VP8.

| Mod | Çözünürlük | fps | Kodlama | Çözme | Bit hızı |
| :--- | :--- | ---: | ---: | ---: | ---: |
| Akıcı | 1280×720 | 47,7 | 2,2 ms | 1,1 ms | 1,6 Mbit/s |
| Dengeli | 1920×1080 | 30,0 | 5,0 ms | 2,3 ms | 2,2 Mbit/s |
| Net | 2560×1440 | 20,0 | 9,3 ms | 4,0 ms | 2,9 Mbit/s |

- İlk ölçümde (kalite sınırı uygulanmadan, 38-46 fps) yakalama, kodlama ve çözmenin üçü birlikte
  toplam CPU'nun %4-8'ini kullandı.
- Bağlantı kurulumu (dört veri kanalı açık) 91-108 ms, ilk kare 165-271 ms. Sistem sesi açıkken
  1290 ms ve 1491 ms.

**Karar.** R-02 gerçekleşmedi: yazılım kodlaması NFR-03'ü (1080p, 30 fps) karşılıyor, donanım
kodlaması gerekmiyor. Ölçüm sırasında bulunan ve `packages/rtc` içinde çözülen üç sorun:

| Sorun | Çözüm |
| :--- | :--- |
| Kalite sınırları sessizce reddediliyordu | Kodlayıcıya yalnızca değiştirilen alanlar gönderiliyor |
| İlk saniyelerde görüntü 720×405'e düşüyordu | Başlangıç bit hızı 4 Mbit/s; ilk 2 sn içinde 1080p |
| Titreşim tamponu 35 ms gecikme ekliyordu | `zeroPlayoutDelay` ile yaklaşık 0-4 ms |

İmleç görüntüye katılmıyor. Telefon imleci kendisi çiziyor; böylece imleç hareketi görüntü
gecikmesinden etkilenmiyor.

## T-013, T-015: Windows host

24 Aralık 2026, aynı dizüstü. Yöntem: `apps/host/dev/session_check.dart`; gerçek host oturum kodu ve
aynı süreçte betikle yönetilen sahte telefon, bellek içi signaling, release derlemesi. İki uç da aynı
makinede olduğu için sayılar ağ gecikmesini içermez. Aralıklar en düşük ve en yüksek değerdir: bağlantı
üç çalıştırmada dokuz kez, görüntü ve dosya iki çalıştırmada ölçüldü.

| Ölçüm | Sonuç |
| :--- | :--- |
| İstekten kullanılabilir oturuma | 142-205 ms |
| İstekten ilk kareye | 171-222 ms |
| Akıcı / Dengeli / Net | 1280×720 48,6-49,6 fps / 1920×1080 30 fps / 2560×1440 20 fps |
| İlk telemetri | 200 ms |
| Oturum içinde sistem sesini açma | 0,5 sn; görüntü 30 fps'te kalır |
| 100 MB telefondan PC'ye, SHA-256 eşleşti | 4,5-4,8 sn, 22-23 MB/s |
| 100 MB PC'den telefona, SHA-256 eşleşti | 4,7-6,8 sn, 15-22 MB/s |
| Aktarım sırasında arayüzün en uzun duraklaması | 9-14 ms |
| Tepside boşta | bir çekirdeğin %1,9'u, 211 MB bellek |

**Sistem sesi.** Baştan açıldığında ilk kareyi bir saniyeden fazla geciktiriyordu. Artık görüntü geldikten
sonra, istenirse ekleniyor. Ses yakalanırken mikrofon kullanılmıyor (Windows gizlilik kayıtlarında
uygulama için mikrofon kaydı oluşmadı).

## T-014 - T-043: Android istemci

24 Aralık 2026. Android 16 öykünücüsü (1080×2400, 20:9, x86_64). Gerçek telefon ve gerçek PC ile
**ölçülmedi**. Bağlantı ve dosya satırları `apps/mobile/dev/loopback_main.dart` ile alındı: gerçek
uygulama, gerçek sunucu imajı ve PostgreSQL, gerçek WebRTC; host aynı süreçte çalışıyor ve ekran yerine
öykünücü kamerasını yayınlıyor. Bu yüzden ağ gecikmesini içermezler.

| Ölçüm | Sonuç |
| :--- | :--- |
| NFR-04: denetimler açıkken görünen uzak alan (16:10 ekran, yatay) | **%72,0**; görüntünün hiçbir pikseli kapanmıyor |
| Dokunuştan ilk kareye, kamera açılışı dâhil (profil derlemesi, 3 oturum) | 1,1 / 1,3 / 1,4 sn |
| Wi-Fi kapatılınca ve açılınca aynı oturumun sürmesi (FR-07) | değişimden yaklaşık 3 sn sonra |
| 100 MB telefondan, uygulama arka plandayken, SHA-256 eşleşti (hata ayıklama derlemesi) | 8,7 sn |
| 100 MB telefona, SHA-256 eşleşti (profil derlemesi) | 11,8 sn |
| İmzalama ve doğrulama, zarf başına (profil derlemesi) | 4-4,6 ms |
| Release APK, arm64 | 43,2 MB |

**NFR-04 yöntemi.** CRD analizindeki gibi ekran görüntüsünde piksel sayıldı. Denetimler açık ve kapalıyken
alınan iki görüntüde uzak masaüstünün 1728×1080 piksellik alanı karşılaştırıldı; fark 0 piksel. 16:10 bir
ekran bu telefonda en fazla %72 yer kaplayabildiği için sonuç kuramsal sınıra eşit. CRD aynı durumda %55.

**Bulunan ve çözülen sorunlar.** Yalnızca cihazda görülebildiler:

| Sorun | Çözüm |
| :--- | :--- |
| Ağ değişince oturum "Yeniden bağlanılıyor"da takılıyordu; koda göre 60 sn sonra kapanacaktı | ICE yenilemesi bağlantıyı kesmediyse `RtcLink` aramayı bitiriyor |
| Klavyenin silme tuşu telefondaki metni PC'dekinden ayırıyordu | Tuş olarak gelen düzenlemeler telefonda da uygulanıyor |
| Okuma izni olmayan dosya paylaşılınca uygulama kapanıyordu | Yalnızca izinli dosyalar aktarılıyor, diğerleri açıklanıyor |
| Widget yüklenemiyordu | Başlatıcıların desteklemediği görünüm kaldırıldı |
| Klavye kullanılınca Android bütün uygulamayı ince yeşil çerçeveyle çeviriyordu | Varsayılan odak çerçevesi kapatıldı |
