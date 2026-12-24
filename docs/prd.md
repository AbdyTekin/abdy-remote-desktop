# PRD: Abdy Remote Desktop

| | |
| :--- | :--- |
| Ders | Mobile Programming, 2026-2027 Güz |
| Proje konusu | Remote Control Cihazı (duyurudaki konu listesinden) |
| Yürütücü | Abdullah Tekin (tek kişilik ekip) |
| Durum | v1, 24 Kasım 2026 |
| İlgili | [CRD analizi](crd-analizi.md), [Roadmap](roadmap.md) |

## 1. Özet

Telefondan Windows dizüstünü, üç cihaz da farklı ağlardayken bile yönetmeyi sağlayan kişisel
uzak masaüstü. Flutter ile yazılmış Android istemci, Flutter Windows host'u ve evdeki TrueNAS
SCALE üzerinde çalışan kendi sunucusundan oluşur. Chrome Remote Desktop'ın (CRD) fikrini alır,
mobil deneyimi telefonun yeteneklerini kullanacak şekilde yeniden tasarlar. Aylık maliyeti
sıfırdır.

## 2. Problem

CRD'yi her gün kullanıyorum ve dört noktada takılıyorum. Kanıtlar: [analiz bölüm 3](crd-analizi.md#3-mobil-arayüz-incelemesi).

1. Araç çubuğu açıkken uzak masaüstü ekranın yalnızca %55'ini, metin kutusu açıkken %39'unu kaplıyor.
2. Yazmak için metni bir kutuya girip göndermek gerekiyor; Ctrl, Alt ve Win tuşları o ekranda yok.
3. Telefonun sensörleri, biyometrisi, paylaşım menüsü ve bildirimleri kullanılmıyor.
4. Bilgisayar hakkında "Online" dışında bilgi yok.

## 3. Hedefler ve kapsam dışı

**Hedefler**

- H1. Farklı ağlardaki telefon ve dizüstü arasında ücretsiz, port açmadan bağlantı.
- H2. Görüntüyü kapatmayan, tek elle kullanılabilen kontrol deneyimi.
- H3. Telefon sensörlerini gerçek bir işe yarar hâlde kullanmak.
- H4. Dosya ve panoyu iki cihaz arasında sürtünmesiz taşımak.
- H5. Bilgisayarı bağlanmadan izlemek ve tek dokunuşla iş yaptırmak.

**Kapsam dışı (v1)**

- Kilit ekranı, oturum açma ekranı ve UAC penceresini yönetmek (K-01'in sonucu).
- iOS istemci, macOS ve Linux host.
- Başkasına uzaktan destek (Remote Support) ve çok kullanıcılı hesaplar.
- Sınırsız kabuk komutu çalıştırma.
- Oyun seviyesinde gecikme hedefi.

## 4. Kullanıcı senaryoları

| # | Senaryo |
| :--- | :--- |
| S1 | Okuldayım, telefon mobil veride, dizüstü evde. Dizüstüyü açıp bir dosyayı düzenliyorum. |
| S2 | Dizüstü okul Wi-Fi'ında, ben kampüste başka bir yerdeyim. İndirme bitti mi bakıyorum. |
| S3 | Koltuktayım, dizüstü televizyona bağlı. Telefonu air mouse olarak kullanıp sesi kısıyorum. |
| S4 | Telefonda çektiğim fotoğrafı paylaşım menüsünden dizüstüne gönderiyorum. |
| S5 | Sunum yapıyorum. Makro ile slaytı ilerletiyorum. |
| S6 | Telefonumu kaybettim. Host'tan o telefonun eşleşmesini iptal ediyorum. |

## 5. Fonksiyonel gereksinimler

Öncelik: **P0** prototip, **P1** nihai sürüm, **P2** zaman kalırsa.

### 5.1 Bağlantı ve cihazlar

| ID | Ö | Gereksinim | Kabul ölçütü |
| :--- | :--- | :--- | :--- |
| FR-01 | P0 | QR ile eşleştirme | Host QR gösterir, telefon okur, cihaz 30 sn içinde listededir. Kod 120 sn geçerli ve tek kullanımlıktır. Kamera izni yoksa kod elle girilir. |
| FR-02 | P0 | Cihaz listesi | Kurulum adımları yalnızca liste boşken görünür. |
| FR-03 | P0 | Canlı durum | Host açılıp kapanınca durum en geç 10 sn içinde değişir; çevrimdışıysa son görülme yazar. |
| FR-04 | P0 | Tek dokunuşla bağlanma | Karta dokununca ilk kare NFR-01 süresinde gelir. Hata olursa nedeni ve çözümü yazar. |
| FR-05 | P1 | Biyometrik kilit | Açılışta ve arka planda 1 dk kaldıktan sonra parmak izi/yüz ya da cihaz PIN'i istenir. |
| FR-06 | P0 | Host'ta görünürlük | Oturum sürerken tray simgesi değişir; tek tıkla oturum kesilir, eşleşme iptal edilir. |
| FR-07 | P1 | Yeniden bağlanma | Wi-Fi'dan mobil veriye geçişte oturum 10 sn içinde kendiliğinden sürer. |
| FR-08 | P2 | Wake-on-LAN | Dizüstü ev ağında, kabloluysa ve destekliyorsa sunucu uyandırma paketi gönderir; değilse düğme nedenini söyler. |
| FR-09 | P1 | Uyanık tutma | Prize takılıyken host uyku ve otomatik kilidi geciktirir; ayar kapatılabilir. |

### 5.2 Görüntü

| ID | Ö | Gereksinim | Kabul ölçütü |
| :--- | :--- | :--- | :--- |
| FR-10 | P0 | Ekran yayını | Ana monitör, imleç dâhil, NFR-03 hızında görünür. |
| FR-11 | P1 | Yakınlaştırma ve kaydırma | İki parmakla 1x-4x; yazarken görünüm imleci izler. |
| FR-12 | P1 | Kalite modları | Akıcı, Dengeli, Net. İstatistik katmanı fps, gecikme ve bağlantı türünü gösterir. |
| FR-13 | P2 | Çoklu monitör | Oturum içinde monitör seçilir. Birden çok monitör varsa araçlarda "Ekran 1/2" düğmesi çıkar ve tek dokunuşla sonrakine geçer. |
| FR-14 | P2 | Sistem sesi | Host sesi telefondan duyulur, kapatılabilir. |

### 5.3 Kontrol deneyimi

| ID | Ö | Gereksinim | Kabul ölçütü |
| :--- | :--- | :--- | :--- |
| FR-20 | P1 | Floating controls (yüzen denetim) | Kenara yapışır, sürüklenir. 16:10 ekranda uzak görüntünün hiçbir pikselini kalıcı olarak kapatmaz; yan boşlukları kullanır. |
| FR-21 | P0 | Trackpad ve dokunma modu | Tek dokunma sol tık, iki parmak dokunma sağ tık, iki parmak sürükleme kaydırma, çift dokun-sürükle seçim. Aktif modun adı yazılır. |
| FR-22 | P0 | Doğrudan yazma | Klavyedeki her karakter anında gider; Türkçe karakterler (ğ, ü, ş, ı, İ, ö, ç) doğru çıkar. Uygulamanın kendi klavyesi saydamdır: yatayda görüntünün üzerinde, dikeyde ekranın altında açılır ve görüntüyü yerinden oynatmaz. Android klavyesi ve metin kutusu modu isteğe bağlıdır. |
| FR-23 | P1 | Kısayol çubuğu | Ctrl, Alt, Shift, Win yapışkan tuşlar; kullanıcı çubuğu düzenler, düzen SQLite'ta saklanır. |
| FR-24 | P1 | Dokunsal geri bildirim | Tık, sağ tık ve mod değişiminde titreşim; kapatılabilir. |
| FR-25 | P2 | Donanım klavye ve mouse | Telefona bağlı klavye/mouse olayları iletilir. |
| FR-26 | P1 | Bölgeye odaklanma | Kullanıcı ekranın bir bölümünü çizer; yalnızca o bölüm görünür. Odak kaldırılana kadar kaydırma, yakınlaştırma ve imleç bölgenin dışına çıkamaz. Klavye kısayolları bundan etkilenmez. |

### 5.4 Telefon sensörleri

| ID | Ö | Gereksinim | Kabul ölçütü |
| :--- | :--- | :--- | :--- |
| FR-30 | P1 | Air mouse | Jiroskopla imleç; basılı tutunca hareket eder, bırakınca durur. Hassasiyet ayarı vardır. |
| FR-31 | P1 | Sesle yazma | Türkçe konuşma metne çevrilir, göndermeden önce gösterilir. |

Kamera (FR-01) ve biyometri (FR-05) de bu başlığın parçasıdır.

### 5.5 PC paneli ve otomasyon

| ID | Ö | Gereksinim | Kabul ölçütü |
| :--- | :--- | :--- | :--- |
| FR-40 | P1 | Telemetri | CPU, RAM, pil ve ağ, ekran yayını açmadan 5 sn aralıkla görünür. |
| FR-41 | P1 | Medya ve ses | Oynat/duraklat, ileri, geri, ses. |
| FR-42 | P1 | Makrolar | Tuş dizisi, izin listesindeki uygulamayı açma ya da öne getirme, izin verilen tarayıcıda web adresi açma, Claude'un Code sekmesinde hazır metinle yeni oturum. Uygulamanın penceresi öne gelmeden sonraki tuşlar gönderilmez. Serbest kabuk komutu yok. |
| FR-43 | P2 | Ana ekran widget'ı | Seçili PC'nin durumu ve iki makro düğmesi. |
| FR-44 | P2 | Güç eylemleri | Uyku ve kilitle; kilitle seçilince uzaktan açılamayacağı uyarısı çıkar. |

### 5.6 Dosya ve pano

| ID | Ö | Gereksinim | Kabul ölçütü |
| :--- | :--- | :--- | :--- |
| FR-50 | P1 | Metin panosu | İki yönlü; otomatik senkron kapatılabilir. |
| FR-51 | P1 | Telefondan PC'ye dosya | Uygulama içinden ve Android paylaşım menüsünden; ilerleme bildirimi, 100 MB dosyada SHA-256 eşleşir. |
| FR-52 | P2 | PC'den telefona dosya | Yalnızca host'ta izin verilen klasörlerde gezinme ve indirme. |
| FR-53 | P2 | Görsel panosu | PNG iki yönlü. |

### 5.7 Veri

| ID | Ö | Gereksinim | Kabul ölçütü |
| :--- | :--- | :--- | :--- |
| FR-60 | P0 | Telefonda SQLite | Cihazlar, oturumlar, ayarlar; sunucu kapalıyken liste açılır. |
| FR-61 | P0 | Uzak sunucu depolama | Cihaz, eşleşme, durum ve oturum kayıtları PostgreSQL'de. |
| FR-62 | P1 | Senkronizasyon | Kısayol ve makrolar sunucuya yedeklenir; yeni telefonda geri gelir. Yeni telefon bunları bir kez gösterip onay ister, hepsi tek dokunuşla eklenebilir. |
| FR-63 | P1 | Oturum geçmişi | Süre, bağlantı türü ve ortalama gecikmeyle listelenir. |

## 6. Fonksiyonel olmayan gereksinimler

Sayılar hedeftir; T-004 ve T-005 ölçümlerinden sonra gerekirse bu tabloda güncellenir.

| ID | Hedef | Ölçüm |
| :--- | :--- | :--- |
| NFR-01 | Dokunuştan ilk kareye medyan 5 sn (aynı ağ), 8 sn (farklı ağ) | Uygulama içi zaman damgası, 10 deneme |
| NFR-02 | Girdiden görüntüye 150 ms (aynı ağ), 250 ms (farklı ağ, direct) | Ekranda kronometre, yavaş çekim video |
| NFR-03 | Aynı ağda 1080p, en az 30 fps | WebRTC istatistikleri |
| NFR-04 | Denetimler açıkken görünen uzak alan en az %70 (bu telefonda kuramsal üst sınır %72) | CRD analiziyle aynı piksel yöntemi |
| NFR-05 | İnternete açık port sıfır | Tailscale Serve durumu ve dış port taraması |
| NFR-06 | 30 dk oturumda çökme yok | Dayanıklılık testi |
| NFR-07 | Dokunma hedefi en az 48 dp, TalkBack etiketleri, TR ve EN arayüz | Erişilebilirlik taraması |
| NFR-08 | Aylık maliyet 0 TL | Kullanılan planların listesi |

## 7. Mimari

```mermaid
flowchart TB
  subgraph TN["Tailscale özel ağı (tailnet)"]
    M["Telefon: apps/mobile<br/>Flutter Android + SQLite"]
    H["Dizüstü: apps/host<br/>Flutter Windows, tray"]
    subgraph NAS["Ev sunucusu: TrueNAS SCALE, Docker Compose"]
      TS["tailscale sidecar<br/>Serve: HTTPS / WSS"]
      S["apps/server<br/>Dart: kayıt, durum, signaling"]
      P[("PostgreSQL")]
      TS --> S --> P
    end
  end
  M <-->|"WSS: eşleştirme, durum, SDP/ICE"| TS
  H <-->|"WSS"| TS
  M <-->|"WebRTC: video + veri kanalları, P2P"| H
```

- **Sunucu yalnızca buluşturur.** Görüntü, girdi ve dosya telefon ile dizüstü arasında doğrudan akar.
- **Yol seçimi Tailscale'de.** Önce doğrudan bağlantı, olmazsa peer relay (kurulursa), en son DERP.
  Üçü de WireGuard ile uçtan uca şifreli ([kaynak](https://tailscale.com/docs/reference/connection-types)).
- **Herkes gezebilir.** Telefon ve dizüstü ev ağından çıkabilir; sabit olan yalnızca sunucudur.

### 7.1 Bileşenler

| Yol | Sorumluluk |
| :--- | :--- |
| `apps/mobile` | Android istemci: arayüz, jestler, sensörler, SQLite |
| `apps/host` | Windows host: ekran yakalama, girdi enjeksiyonu, tray, telemetri, dosya |
| `apps/server` | Dart (shelf): cihaz kaydı, durum, signaling, senkron, Wake-on-LAN |
| `packages/protocol` | Üç uygulamanın ortak mesaj tipleri, sürüm, imza ve doğrulama. Flutter'a bağımlı değildir. |
| `packages/rtc` | Mobil ve host'un ortak WebRTC oturum sarmalayıcısı |
| `infra/` | Docker Compose, Tailscale Serve ayarı, yedekleme |

### 7.2 WebRTC veri kanalları

| Kanal | Teslim | İçerik |
| :--- | :--- | :--- |
| `pointer` | Sırasız, tekrar yok | Mouse hareketi, air mouse |
| `control` | Sıralı, güvenilir | Tık, tuş, pano, mod, makro |
| `file` | Sıralı, güvenilir, akış denetimli | Dosya parçaları |
| `stats` | Sırasız, tekrar yok | Telemetri |

### 7.3 Signaling zarfı

```json
{
  "v": 1,
  "type": "session.offer",
  "id": "uuid",
  "from": "cihaz-id",
  "to": "cihaz-id",
  "ts": 1795500000,
  "payload": {},
  "sig": "ed25519 imzası, base64"
}
```

Bilinmeyen `v` reddedilir; bilinmeyen `type` yok sayılıp kaydedilir.

### 7.4 Veri modeli

| SQLite (telefon) | PostgreSQL (sunucu) |
| :--- | :--- |
| `hosts`, `session_logs`, `shortcut_layouts`, `macros`, `transfers`, `settings`, `sync_queue`, `restored_items`, `sync_versions` | `devices`, `pairings`, `presence`, `session_logs`, `sync_items` |

Özel anahtarlar SQLite'ta değil, Android Keystore destekli güvenli depodadır.

## 8. Güvenlik modeli

Bu uygulama bir bilgisayarın tam denetimini verir; güvenlik özellik değil ön koşuldur.

| Tehdit | Önlem |
| :--- | :--- |
| İnternetten saldırı | Sunucu yalnızca tailnet'e açık (Tailscale Serve). Funnel ve port yönlendirme yok. |
| Tailnet'teki başka cihaz | Her istek eşleşmiş cihazın Ed25519 anahtarıyla imzalı. |
| Ele geçirilmiş sunucu araya girer | SDP ve içindeki DTLS parmak izi uçtan uca imzalı; karşı tarafın açık anahtarı QR ile yüz yüze alınır. |
| Ele geçirilmiş sunucu yedekteki makroları ya da kısayolları değiştirir, siler, yenisini ekler veya eski bir sürümü geri getirir | Telefon her kaydı cihaz anahtarıyla imzalar; imza bilgisayarı, türü, kimliği, zamanı, silinme durumunu ve içeriği kapsar. Yalnızca kendi imzası olan ve bildiği son sürümden eski olmayan kayıt doğrudan uygulanır. Diğerleri "yedekten geldi" diye ayrı durur; kullanıcı adımlarını görüp onaylamadan çalışmaz, telefondaki kaydı değiştirmez ve silmez. |
| Eşleştirme kodunun çalınması | 120 sn ömür, tek kullanım, host'ta onay penceresi. |
| Çalınan telefon | Biyometrik kilit, host'tan ve sunucudan tek tıkla iptal. Kilitliyken tuş ve pano gönderilmez; widget'tan istenen makro kilit açılana kadar bekler. Kilit süresi saat değiştirilerek uzatılamaz. |
| Bağlı telefonun kendi yetkisini artırması | Oturum sürerken host'ta eşleştirme başlatılamaz ve onaylanamaz; izinler (uygulamalar, klasörler, pano) değiştirilemez. Bağlı telefon host penceresindeki düğmelere de basabildiği için önce oturum bitirilir. |
| Gizli izleme | Oturum süresince host'ta görünür gösterge; kapatılamaz. |
| Dosya yoluyla yazma | Hedef klasör sabit, dosya adı temizlenir, `..` ve mutlak yol reddedilir, var olan dosyanın üstüne yazılmaz. |
| Makro kötüye kullanımı | Yalnızca host'ta tanımlı izin listesi. Program yolu ve parametre telefondan gelmez. Tek istisna web adresidir: yalnızca host'ta "Site açabilir" işaretli uygulamaya, yalnızca http ve https olarak ve denetlendikten sonra verilir. Claude bağlantısını host kurar; telefon yalnızca metni verir. |
| Sırların sızması | Anahtar, `.env` ve tailnet adı depoya girmez; loglara tuş ve pano içeriği yazılmaz. |

## 9. Teknoloji

Sürümler 24 Kasım 2026'da pub.dev ve Flutter sürüm listesinden okundu; T-003'te sabitlenir.

| Katman | Seçim |
| :--- | :--- |
| SDK | Flutter 3.50.1, Dart 3.14.0 |
| Gerçek zamanlı | flutter_webrtc 1.6.3 (Windows ekran yakalama desteği var; 1.5.0'dan beri sistem sesi de var) |
| Durum, gezinme | flutter_riverpod 3.5.0, go_router 18.2.1 |
| Yerel veri | drift 2.36.0 (SQLite), flutter_secure_storage 11.2.0 |
| Cihaz | mobile_scanner 7.5.1, local_auth 3.0.4, sensors_plus 7.1.1, speech_to_text 7.5.0; paylaşım menüsü, dosya okuma ve yazma, aktarım bildirimi ve widget Kotlin ile |
| Host | win32 6.4.0 (`SendInput`), qr 3.0.2; tepsi simgesi, oturum çubuğu ve pano C++ runner içinde |
| Sunucu | shelf 1.4.3, shelf_web_socket 3.0.0, PostgreSQL 17, Docker Compose |
| Kripto | cryptography 2.9.0 (Ed25519) |
| Ağ | Tailscale Personal planı: altı kullanıcıya kadar ücretsiz, ticari olmayan kullanım ([kaynak](https://tailscale.com/pricing)) |

## 10. Kararlar

| ID | Karar | Neden | Sonuç / bedel | Veren |
| :--- | :--- | :--- | :--- | :--- |
| K-01 | Host, Flutter Windows ile yazılır | Tek dil, ortak protokol ve WebRTC kodu | Kullanıcı yetkisiyle çalışır: kilit ekranı ve UAC yönetilemez, yükseltilmiş pencerelere girdi gönderilemez | Kullanıcı |
| K-02 | Sunucu, evde 7/24 açık TrueNAS SCALE'de Docker Compose ile çalışır | Ücretsiz, var olan donanım, kendi verim | Ev interneti kesilirse yeni oturum açılamaz | Kullanıcı |
| K-03 | Dış erişim Tailscale ile; Serve kullanılır, Funnel kullanılmaz | Port açmadan farklı ağlar arası erişim, ücretsiz | Telefonda Tailscale açık olmalı; Android'de aynı anda başka VPN kullanılamaz | Kullanıcı |
| K-04 | Medya WebRTC ile P2P; ICE adayları tailnet ve yerel ağ adresleriyle sınırlı | Düşük gecikme, sunucuya yük yok | R-01 riski | Varsayılan |
| K-05 | Kimlik, cihaz anahtarı ve QR ile; Google girişi yok | Tek kullanıcı, sunucuya güven gerektirmez | Telefon kaybında yeniden eşleştirme | Varsayılan |
| K-06 | Dart pub workspace monorepo | Protokol değişikliği tek PR'da üç uygulamaya yansır | CI süresi artar | Varsayılan |
| K-07 | Telefonda SQLite (drift), sunucuda PostgreSQL | Ders maddesi 6'nın ikisini de karşılar | İki şema bakımı | Varsayılan |
| K-08 | Android istemci, Windows host; başka platform yok | Elimdeki cihazlar, tek kişilik ekip | iOS kullanıcıları dışarıda | Varsayılan |
| K-09 | Öncelik dört alanda: kontrol, sensör, dosya, PC paneli | Dersin konularını geniş kapsar | Her alandan önce P1'ler biter, P2'ler kesilebilir | Kullanıcı |
| K-10 | Ders dokümanları Türkçe; kod, commit ve `AGENTS.md` İngilizce | Sınıf ve hoca Türkçe okur, araçlar İngilizce çalışır | İki dil | Varsayılan |

## 11. Riskler

| ID | Risk | Olasılık / etki | Önlem |
| :--- | :--- | :--- | :--- |
| R-01 | Android'de WebRTC, Tailscale arayüzü için ICE adayı toplamayabilir. Aradığımız kaynaklarda bu kurulum için kesin yanıt yok. | Orta / yüksek | **İlk iş T-004 spike.** Olmazsa sırayla: TrueNAS'ta tailnet'e açık coturn, ardından signaling üzerinden relay. |
| R-02 | Windows'ta video kodlama CPU'yu zorlayabilir. flutter_webrtc değişiklik kaydında Windows donanım kodlaması için bir madde bulamadık. | Orta / orta | T-005 ölçümü; çözünürlük ve fps sınırı, kalite modları. |
| R-03 | Tek kişiyle kapsam fazla | Yüksek / yüksek | P0 dikey dilim önce; P2'ler kesilebilir. |
| R-04 | Dizüstü uykuya geçer ya da kilitlenir | Yüksek / orta | FR-09 uyanık tutma, çevrimdışı nedenini gösterme. |
| R-05 | Okul ağı doğrudan UDP'ye izin vermez | Orta / orta | Tailscale DERP'e düşer; sunumdan önce okulda denenir, yedek ekran kaydı hazırlanır. |
| R-06 | Ev interneti kesilir | Düşük / yüksek | Demo için yerel sunucu profili (aynı compose, dizüstünde). |

## 12. Test yaklaşımı

- **Ana dikiş: `packages/protocol`.** Mesajların kodlanması, imza doğrulaması ve sürüm reddi birim testiyle.
- **Sunucu:** gerçek PostgreSQL konteyneriyle entegrasyon testi; iki sahte cihaz eşleşir ve teklif/yanıt değişir.
- **Mobil ve host:** platform çağrıları (kamera, sensör, `SendInput`) arayüz arkasında; sahteleriyle widget testi.
- **Uçtan uca:** gerçek telefon ve dizüstü, elle kontrol listesi (aynı Wi-Fi, mobil veri, farklı ağlar).
- **Güvenlik:** süresi geçmiş kod, yanlış imza, tekrar oynatılan mesaj ve `..` içeren dosya adı için reddedilme testleri.

## 13. Ders gereksinimlerine uyum

| # | Gereksinim | Karşılığı | Durum |
| :--- | :--- | :--- | :--- |
| 1 | Başlık, kapsam, iş planı dokümanı | Bu PRD ve [roadmap](roadmap.md) | Hazır |
| 2 | Yürütücü ve organizasyon şeması | [Roadmap bölüm 2](roadmap.md#2-organizasyon-şeması) | Hazır |
| 3 | GitHub, private ise hocaya görüntüleme izni | Repo 24 Aralık 2026'dan beri herkese açık; davet gerekmiyor | Hazır |
| 4 | Haftalık ilerleme raporu | `docs/raporlar/`, her hafta | 1. haftada başlar |
| 5 | Halkla ilişkiler | Her faz sonunda bir YouTube/blog paylaşımı | Planlı |
| 6 | SQLite ve/veya uzak depolama | İkisi de (FR-60, FR-61) | Planlı |
| 7 | Vize prototipi ve final sunumu | Faz 1 ve Faz 6 | Planlı; prototip vize haftasından sonra, 3. haftada |
| 8 | Proje raporu | Faz 6; tüm dokümanlar depoda birikir | Planlı |
| 9 | Mağaza yayını (opsiyonel) | Zaman kalırsa Play Store kapalı test | P2 |

**Uyarı (duyurudan):** Bu listedeki konular bitirme projesi olarak sunulursa reddediliyor. Bu
konu bitirme projesinde kullanılmamalı.

### Kullanılan mobil programlama konuları

Durum yönetimi ve gezinme, özel jestler, izinler, kamera, biyometri, jiroskop, mikrofon,
titreşim, SQLite, güvenli depolama, REST ve WebSocket, WebRTC, arka plan ve bildirim, paylaşım
intent'i, ana ekran widget'ı, çoklu dil, erişilebilirlik, yatay/dikey düzen, birim ve widget testi.

## 14. Açık sorular

1. Son dersin kesin haftası (roadmap 5. haftayı varsayıyor).
2. Dizüstünde kablolu ağ ve Wake-on-LAN desteği var mı? (FR-08 için)
3. Sınıf ağında Tailscale doğrudan mı, relay üzerinden mi bağlanıyor? (R-05, sunumdan önce denenmeli)
