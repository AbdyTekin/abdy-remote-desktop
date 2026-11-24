# Chrome Remote Desktop analizi

Son kontrol: 24 Kasım 2026. Her iddianın kanıt türü belirtilir:

- **[G]** Kendi ekran görüntülerimizden gözlem veya ölçüm
- **[R]** Resmî Google / Chromium kaynağı
- **[B]** Basın haberi
- **[D]** Chromium dosya listesinden çıkarım; kodda doğrulanmadı

Kaynak listesi en altta.

## 1. Özet

Chrome Remote Desktop (CRD) altyapı olarak güçlü, mobil deneyim olarak zayıf. Host tarafı
WebRTC tabanlı ve süreç izolasyonu iyi tasarlanmış. Mobil taraf ise 2023'ten beri web
uygulamasını saran bir kabuk (TWA) ve telefonun yeteneklerini kullanmıyor. Google Play
puanı Türkiye'de **3,15 / 5**, ABD'de 2,87, Almanya'da 3,27 (puan bölgeye göre değişir; 10M+ indirme,
son güncelleme 26 Şubat 2026) [R4].

Projemizin çıkış noktası bu boşluk: **bağlantı fikrini koru, mobil deneyimi native olarak
yeniden tasarla.**

## 2. Ürün nasıl çalışıyor?

### 2.1 Kullanım modları

| Mod | Ne yapar | Kanıt |
| :--- | :--- | :--- |
| Remote Access (Me2Me) | Kendi bilgisayarına PIN ile bağlanma. Host arka plan servisi olarak çalışır; oturum kapansa veya bilgisayar yeniden başlasa da ayakta kalır. | [R1] [R2] |
| Remote Support (It2Me) | Tek kullanımlık kodla geçici destek. Paylaşan kişi 30 dakikada bir onay verir. | [R1] [R2] |
| Set up via SSH | Grafik arayüzü olmayan makineyi komut satırından ekleme. Mobil menüde de görünür. | [G] [B1] |

### 2.2 Mimari

```mermaid
flowchart LR
  subgraph Telefon
    A["CRD uygulaması<br/>(TWA: web uygulaması kabuğu)"]
  end
  subgraph Google
    S["Signaling ve kimlik<br/>remotedesktop-pa.googleapis.com"]
    T["STUN / relay"]
  end
  subgraph PC["Windows host"]
    D["remoting_host.exe<br/>daemon, SYSTEM"]
    N["remoting_network.exe<br/>signaling ve kimlik doğrulama, LOCAL_SERVICE"]
    K["remoting_desktop.exe<br/>ekran, ses, girdi, dosya"]
  end
  A <--> S
  N <--> S
  A <-->|"WebRTC (şifreli)"| N
  A -.-> T
  D --- N
  D --- K
```

- Host ile istemci arasındaki taşıma katmanı **WebRTC**. [R2]
- Windows host'u ayrıcalık seviyesine göre **birden fazla sürece** bölünmüş: daemon (SYSTEM),
  ağ süreci (LOCAL_SERVICE, düşük bütünlük), masaüstü süreci (SYSTEM, `uiAccess`). Curtain mode
  için ayrı süreç var. Daha yeni kurulumlarda WebRTC yığını ayrıca AppContainer'a alınıyor. [R2]
- SYSTEM yetkisi sayesinde CRD **kilit ekranını ve UAC penceresini** yönetebiliyor. Normal
  kullanıcı yetkisiyle çalışan bir uygulama bunu yapamaz [R5]. (CRD kısmı mimariden çıkarım [R2].)
- Kimlik doğrulama kodunda SPAKE2 ve cihaz eşleştirme (pairing) sınıfları var. [D]
- İletişim portları: giden UDP, TCP 443, TCP/UDP 3478 (STUN). Oturumlar "fully encrypted". [R1]
- **Üçüncü taraf istemciler için yayımlanmış bir API bulamadık.** Web istemcisinin kodu da
  Chromium deposunda değil [R2]. Bu yüzden kendi host'umuzu yazıyoruz (PRD K-01).

### 2.3 Host yetenekleri

| Yetenek | Kanıt |
| :--- | :--- |
| Ekran, ses yakalama ve girdi enjeksiyonu | [R2] |
| Dosya aktarımı | [R2] [B1] |
| Pano senkronizasyonu, dokunmatik enjeksiyon | [D] |
| Curtain mode (yerel ekranı gizleme; Windows'ta Pro ve üstü) | [R3] |
| Uzak URL açma, WebAuthn, güvenlik anahtarı iletme, terminal | [D] |
| Yalnızca yerel ağ politikası (`RemoteAccessHostFirewallTraversal`) | [R3] |

## 3. Mobil arayüz incelemesi

Cihaz: Android telefon (2000×899), uzak bilgisayar 16:10 dizüstü. Görseller
[images/crd/](images/crd/) klasöründe; üçüncü görselde e-posta adresi maskelendi.

### 3.1 Cihaz listesi ve menü

| ![Cihaz listesi](images/crd/crd-01-cihaz-listesi.jpg) | ![Menü](images/crd/crd-02-menu.jpg) |
| :---: | :---: |
| Cihaz listesi | Yan menü |

| # | Gözlem [G] | Etki | Karşılığımız |
| :--- | :--- | :--- | :--- |
| U1 | Cihaz zaten ekliyken kurulum adımları ekranın yarısından fazlasını kaplıyor. | Asıl içerik (cihaz) küçük bir kartta kalıyor. | Kurulum yalnızca liste boşken gösterilir (FR-02). |
| U2 | Cihaz kartı yalnızca ad ve "Online" gösteriyor. | Pil, yük, son görülme, ağ türü bilinmiyor. | Canlı durum kartı (FR-03, FR-40). |
| U3 | Silme simgesi karta dokunma alanının hemen içinde. | Yanlışlıkla silmeye açık. | Silme, menüde ve onaylı. |
| U4 | Menüde üç mod eşit ağırlıkta; telefondan SSH kurulumu nadir bir ihtiyaç. | Gürültü. | Menü yok; tek ana ekran. |
| U5 | Uygulama kilidi görünmüyor. | Açık telefon, cihaz listesini gösterir. | Biyometrik kilit (FR-05). |

### 3.2 Oturum ekranı

![Oturum](images/crd/crd-03-oturum.jpg)

![Klavye açıkken](images/crd/crd-04-klavye.jpg)

Piksel ölçümü, araç çubuğu açıkken [G]:

| Durum | Uzak ekranın görünen kısmı (telefon ekranına oran) | Uzak görüntünün araç çubuğu altında kalan kısmı |
| :--- | ---: | ---: |
| Oturum (görsel 3) | 1438 × 687 px = **%55** | 212 / 899 px = **%24** |
| Metin kutusu açık (görsel 4) | 1226 × 568 px = **%39** | 198 / 766 px = **%26** |

Üst sınır notu: 16:10 bir ekran bu telefonda kırpılmadan en fazla ekranın %72'sini
kaplayabilir. Yani görsel 3'teki kaybın tamamı CRD'den kaynaklanmıyor; %72'den %55'e inen
kısım araç çubuğunun payı. Araç çubuğu daraltılabiliyor ve tam ekran düğmesi var; ölçüm açık
hâli içindir.

| # | Gözlem [G] | Etki | Karşılığımız |
| :--- | :--- | :--- | :--- |
| U6 | Araç çubuğu uzak görüntünün **üstüne** biniyor; masaüstünün üst kısmı kesiliyor. | Pencere başlıkları, sekmeler, kapatma düğmeleri tam orada. | Kenara yapışan, sürüklenebilir yüzen denetim (FR-20). |
| U7 | Metin "Send text" kutusuna yazılıp gönderiliyor. Basın da 2023'te aynı akışı not etmiş; gerekçe otomatik tamamlama [B1]. | Canlı yazım, kısayol ve oyun/terminal kullanımı zor. | Doğrudan yazma varsayılan, kutu isteğe bağlı (FR-22). |
| U8 | Görünen tuşlar yalnızca geri silme ve Enter. Ctrl, Alt, Win, Esc, Tab bu ekranda yok. | Kısayollar için menüye inmek gerekir. | Özelleştirilebilir kısayol çubuğu (FR-23). |
| U9 | Trackpad / dokunma modu tek simgeyle değişiyor; hangi modda olunduğu yazıyla belirtilmiyor. | Yeni kullanıcı için belirsiz. | Mod adı ve jest rehberi (FR-21). |
| U10 | Boşta kalan yan alanlar gri ve işlevsiz. | Ekranın %28'i kullanılmıyor. | Kısayol ve jest alanı olarak kullanılır (FR-20). |
| U11 | Paylaşım bildirimi uzak ekranın altında, görev çubuğunun üstünde duruyor. | Görev çubuğuna yakın alanı kapatıyor. | Host'ta tray simgesi ve kısa bildirim (FR-06). |

### 3.3 Platform tarihi

- **Mayıs 2023:** Android'deki native uygulama web uygulamasına (TWA) çevrildi. Dosya aktarımı ve
  Remote Support kazanıldı; testte dokunma kontrollerinin hiç çalışmadığı raporlandı. [B1] [B2]
- **Eylül 2025:** iOS uygulamasının kullanımdan kaldırıldığı haberleştirildi; kullanıcılar web
  sürümüne yönlendirildi. [B3]
- **Yorum:** Google mobil istemciye native yatırım yapmıyor. Sensör, biyometri, paylaşım menüsü ve
  widget gibi özellikler TWA yaklaşımında ya yok ya sınırlı.

## 4. Güçlü yönler (koruyacaklarımız)

1. WebRTC ile uyarlanabilir görüntü ve uçtan uca şifreli taşıma.
2. Sıfır ağ ayarı: port yönlendirme gerekmiyor.
3. Tek dokunuşla bağlanma ve sade cihaz listesi.
4. Host'ta her an görünür "paylaşılıyor" bilgisi ve tek tıkla durdurma.
5. Ücretsiz olması.

## 5. Boşluk analizi

| Alan | CRD (mobil) | Abdy Remote Desktop hedefi |
| :--- | :--- | :--- |
| İstemci | TWA (web kabuğu) | Native Flutter |
| Altyapı | Google hesabı ve Google sunucuları | Kendi sunucum (TrueNAS) ve Tailscale |
| Görünen uzak alan | Araç çubuğu açıkken %55 | Denetimler açıkken en az %70 |
| Yazma | Metin kutusu ve gönder | Doğrudan yazma, donanım klavyesi, sesle yazma |
| Kısayollar | Bu ekranda yalnızca sil ve Enter | Kullanıcının düzenlediği kısayol çubuğu ve makrolar |
| Sensörler | Yok [G] | Air mouse (jiroskop), QR eşleştirme, biyometri |
| Paylaşım | Oturum içi dosya aktarımı | Android paylaşım menüsünden PC'ye gönderme |
| PC bilgisi | "Online" | CPU, RAM, pil, ağ, medya kontrolü |
| Kilit ekranı ve UAC | Var | **Yok**, bilinçli kapsam dışı (PRD K-01) |
| Linux / macOS host | Var | **Yok**, yalnızca Windows |

Son iki satır CRD'nin bizden üstün kaldığı yerler; sunumda sorulursa açıkça söylenmeli.

## 6. Kaynaklar

- [R1] [Access another computer with Chrome Remote Desktop](https://support.google.com/chrome/answer/1649523?hl=en)
- [R2] [Chromium remoting architecture](https://chromium.googlesource.com/chromium/src/+/refs/heads/main/remoting/docs/architecture.md)
- [R3] [Control use of Chrome Remote Desktop](https://support.google.com/chrome/a/answer/2799701?hl=en)
- [R4] [Google Play sayfası](https://play.google.com/store/apps/details?id=com.google.chromeremotedesktop&hl=en&gl=TR) (TR, US ve DE bölgeleri 24 Kasım 2026'da okundu)
- [R5] [SendInput ve UIPI](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-sendinput), [UIAccess güvenliği](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-securityoverview)
- [D] [remoting/protocol](https://chromium.googlesource.com/chromium/src/+/refs/heads/main/remoting/protocol/), [remoting/host](https://chromium.googlesource.com/chromium/src/+/refs/heads/main/remoting/host/), [remoting/proto](https://chromium.googlesource.com/chromium/src/+/refs/heads/main/remoting/proto/)
- [B1] [9to5Google, 25 Mayıs 2023](https://9to5google.com/2023/05/25/chrome-remote-desktop-buggy-web-app/)
- [B2] [TechRadar, 26 Mayıs 2023](https://techradar.com/news/google-has-made-some-big-changes-to-its-chrome-remote-desktop-for-android-app-and-you-might-not-be-happy)
- [B3] [PiunikaWeb, 6 Eylül 2025](https://piunikaweb.com/2025/09/06/chrome-remote-desktop-ios-app-discontinued/)
