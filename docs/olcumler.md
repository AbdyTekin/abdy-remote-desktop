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

## T-051: Kapanan pencerenin izi

24 Aralık 2026, T-005'teki dizüstü. Uçtan uca denemede, koyu ve duran bir arka planın üstünde kapanan
pencerenin soluk bir kopyası telefondaki görüntüde kalıyordu. Yöntem: `apps/host/dev/picture_check.dart`
koyu bir metin sayfasının üstünde 12 sn boyunca bir pencere gösterip kapatıyor; çözülen görüntü, pencere
açılmadan önceki görüntüyle 8×8 piksellik bloklar hâlinde karşılaştırılıyor. "İzli alan", ortalaması
255'te en az 1,5 kayan blokların oranı. Dengeli mod, 1920×1080, iki uç aynı süreçte.

| Kodlayıcı | En kötü piksel | En kötü blok | İzli alan | Duran metin hatası | Kodlama | CPU, hareketli / duran |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| VP8 (önceki) | 11 | 3,1 | %2,3 | 0,91 | 6,8 ms | %9,0 / %4,2 |
| H.264 (OpenH264) | 28 | 4,0 | %6,4 | 1,33 | 6,1 ms | %5,0 / %1,5 |
| AV1 (libaom) | 38 | 2,8 | %0,7 | 0,98 | 13,8 ms | %14,0 / %2,3 |
| **VP9 (seçilen)** | 6 | 2,1 | **%0,1** | **0,75** | 5,3 ms | %6,4 / %2,4 |
| VP8, 1,5 Mbit/s sınırıyla | 15 | 3,7 | %3,5 | 1,03 | 5,6 ms | %7,0 / %4,8 |
| VP9, 1,5 Mbit/s sınırıyla | 7 | 2,2 | %0,2 | 0,76 | 4,7 ms | %5,6 / %2,8 |

- Değerler pencere kapandıktan 1, 2, 3 ve 10 sn sonra aynı: iz kendiliğinden silinmiyor, VP9'da ise ilk
  saniyede yok. Kalan %0,1, harf kenarlarının yeniden kodlanmasından geliyor.
- Zorla anahtar kare göndermek denendi ve bırakıldı: görüntü bir an bozuluyor (2. saniyede piksellerin
  %7'si değişiyor), VP9'da ise gerek kalmıyor.
- NFR-03 korunuyor: Dengeli 1080p 30 fps, Net 1440p 20 fps, Akıcı 720p hareketliyken 46 fps, dururken 57 fps.
  İlk kare VP8 ile aynı (0,6-0,8 sn; ölçüm aracının resmi dosyaya yazması dâhil).
- VP9 çözemeyen bir telefon VP8 ile çalışmayı sürdürür. **Gerçek telefonda ölçülmedi.**

## T-051: Güvenlik duvarı sorusu

İlk oturumda Windows "Bu uygulamaya ağ erişimi verilsin mi?" diye soruyordu. Neden: WebRTC her ağ adresinde
bir TCP portu dinliyordu (bu bilgisayarda bağlantı başına 6). Bu yol hiç kullanılmadığı için kapatıldı.
Sonra: dinlenen TCP portu 0; daha önce hiç çalışmamış bir yoldan başlatılan program soru sordurmadı,
kural oluşmadı ve oturum kuruldu. İki uç aynı bilgisayardaydı; ayrı cihazla denenmedi.

## T-051: Kötü ağda dosya hızı

Öykünücüden, ekran yayını sürerken 100 MB göndermek yaklaşık 100 sn sürdü. Yöntem:
`apps/host/dev/file_speed_check.dart`; paketler, gecikme ve kayıp ekleyen bir UDP aracısından geçiyor.
12 MB'lık dosyanın beş denemesinin ortancası, parantezde en düşük ve en yüksek.

| Ağ | 4 MB pencere (kullanılan) | 512 KB pencere |
| :--- | ---: | ---: |
| Gecikme ve kayıp yok | 15,2 MB/s (14,4-15,7) | 15,5 (13,4-17,1) |
| Tek yön 5 ms | 8,2 (3,7-9,2) | 9,2 (9,0-13,4) |
| Tek yön 5 ms, %0,1 kayıp | 3,6 (2,2-4,4) | 4,5 (3,8-5,6) |
| Aynısı, ekran yayını sürerken | 4,2 (3,5-4,3) | - |
| Tek yön 5 ms, %1 kayıp | 1,2 (1,2-1,2) | 1,1 (1,1-1,2) |
| Tek yön 25 ms, %0,1 kayıp | 0,8 (0,6-1,0) | 1,0 (0,9-1,0) |

**Sonuç.** Hızı uygulamanın akış denetimi değil, WebRTC veri kanallarının altındaki SCTP'nin tıkanıklık
denetimi belirliyor: her kayıpta yavaşlıyor ve kayıpsız ağda bile gecikme arttıkça hızlanması uzun sürüyor.
Pencere boyutu sonucu denemeler arası farktan belirgin biçimde değiştirmiyor, bu yüzden değiştirilmedi. %1 kayıpta
100 MB 85 sn sürüyor; öykünücüdeki süre bununla uyumlu, ama oradaki kayıp ölçülmedi.

Telefonun her parçayı okuması 10 ms sürerse hız 4,1 MB/s'te kalıyor; sekiz parça önden okununca 8,8 MB/s
(2,7-9,1) oluyor (tek yön 5 ms, kayıp yok).
