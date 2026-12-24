<div class="kapak" markdown="0">
<img src="../../packages/ui/assets/logo.png" alt="">
<div class="ders">MOBILE PROGRAMMING · 2026-2027 GÜZ · PROJE RAPORU</div>
<h1>Abdy Remote Desktop</h1>
<div class="alt">Android telefondan Windows dizüstünü, cihazlar farklı ağlardayken bile yönetmek için kişisel uzak masaüstü</div>
<dl>
<dt>Proje ekibi</dt><dd>Abdullah Tekin (tek kişilik ekip, yürütücü)</dd>
<dt>Öğrenci no</dt><dd>@@OGRENCI_NO@@</dd>
<dt>Proje konusu</dt><dd>Remote Control Cihazı</dd>
<dt>GitHub</dt><dd><a href="https://github.com/AbdyTekin/abdy-remote-desktop">github.com/AbdyTekin/abdy-remote-desktop</a></dd>
<dt>Tanıtım videosu</dt><dd>@@TANITIM_VIDEO@@</dd>
<dt>Anlatım videosu</dt><dd>@@ANLATIM_VIDEO@@</dd>
<dt>Tarih</dt><dd>@@TARIH@@</dd>
</dl>
</div>

<h2 markdown="0">İçindekiler</h2>

[TOC]

## 1. Projenin amacı

Chrome Remote Desktop'ı (CRD) her gün kullanıyorum ve telefonda dört noktada takılıyorum. Bu proje,
CRD'nin bağlantı fikrini koruyup mobil deneyimi telefonun kendi yetenekleriyle yeniden tasarlar.

| CRD'deki sorun | Projedeki karşılığı |
| :--- | :--- |
| Araç çubuğu açıkken uzak masaüstüne ekranın yalnızca %55'i kalıyor, metin kutusu açıkken %39'u | Denetimler görüntünün yanındaki boş alanda; ölçülen görünür alan %72 |
| Yazmak için metni kutuya girip göndermek gerekiyor; Ctrl, Alt, Win o ekranda yok | Her harf anında gider; düzenlenebilir kısayol çubuğu |
| Sensörler, biyometri, paylaşım menüsü ve bildirimler kullanılmıyor | Air mouse, sesle yazma, QR ile eşleştirme, uygulama kilidi, "PC'ye gönder" |
| Bilgisayar hakkında "Online" dışında bilgi yok | İşlemci, bellek, pil, disk ve ağ; medya denetimi ve makrolar |
{: .serbest }

CRD ölçümleri kendi ekran görüntülerimdeki piksel sayımına dayanır; yöntem ve kaynaklar depodaki
`docs/crd-analizi.md` dosyasındadır.

### Hedefler

1. Farklı ağlardaki telefon ve dizüstü arasında ücretsiz, port açmadan bağlantı.
2. Görüntüyü kapatmayan, tek elle kullanılabilen kontrol deneyimi.
3. Telefon sensörlerini gerçekten işe yarar hâlde kullanmak.
4. Dosya ve panoyu iki cihaz arasında kolayca taşımak.
5. Bilgisayarı ekranına bağlanmadan izlemek ve tek dokunuşla iş yaptırmak.

### Kapsam dışı

Kilit ekranı ve UAC penceresini yönetmek, iOS istemci, macOS ve Linux host, başkasına uzaktan destek,
serbest komut çalıştırma ve oyun seviyesinde gecikme bu sürümün kapsamı dışındadır. İlk ikisini CRD
yapabiliyor; bu bilinçli bir tercihtir.

## 2. Proje ekibi ve organizasyon şeması

Ekip tek kişidir; bütün rollerin sorumlusu Abdullah Tekin'dir.

<svg viewBox="0 0 680 250" width="100%" role="img" aria-label="Organizasyon şeması" markdown="0">
<g fill="none" stroke="#43524e" stroke-width="1.5"><path d="M340 62V104M68 146V104H612V146M204 104V146M340 104V146M476 104V146"/></g>
<rect x="210" y="6" width="260" height="58" rx="8" fill="#0f5e52"/><text x="340" y="31" text-anchor="middle" fill="#f3f5f0" font-size="15" font-weight="600">Abdullah Tekin</text><text x="340" y="50" text-anchor="middle" fill="#d5e6e1" font-size="12">Proje yürütücüsü</text>
<g fill="#e3e9e1"><rect x="8" y="146" width="120" height="76" rx="8"/><rect x="144" y="146" width="120" height="76" rx="8"/><rect x="280" y="146" width="120" height="76" rx="8"/><rect x="416" y="146" width="120" height="76" rx="8"/><rect x="552" y="146" width="120" height="76" rx="8"/></g>
<g text-anchor="middle" fill="#16211f" font-size="12.5" font-weight="600"><text x="68" y="172">Mobil istemci</text><text x="204" y="172">Windows host</text><text x="340" y="172">Sunucu, altyapı</text><text x="476" y="172">Test, güvenlik</text><text x="612" y="172">Sunum, tanıtım</text></g>
<g text-anchor="middle" fill="#43524e" font-size="10.5"><text x="68" y="192">Flutter Android</text><text x="68" y="207">SQLite, sensörler</text><text x="204" y="192">Flutter Windows</text><text x="204" y="207">yakalama, girdi</text><text x="340" y="192">Dart, PostgreSQL</text><text x="340" y="207">TrueNAS, Tailscale</text><text x="476" y="192">otomatik testler</text><text x="476" y="207">ölçüm, inceleme</text><text x="612" y="192">slaytlar, video</text><text x="612" y="207">rapor</text></g>
</svg>

<div class="not" markdown="1">
**Yapay zekâ kullanımı.** Kodun büyük bölümü yapay zekâ kodlama ajanlarıyla (Claude Code) yazıldı.
Gereksinimler, kararlar, mimari ve kabul ölçütleri depodaki PRD'de; ajanların uyduğu kurallar
`AGENTS.md` dosyasındadır. Her değişiklik ayrı bir pull request'tir, otomatik testlerden geçer ve yazan
ajandan farklı bir ajan tarafından incelenmiştir. İnceleme bulguları bölüm 8'dedir.
</div>

## 3. Fonksiyonel gereksinimler

Öncelik: **P0** prototip, **P1** nihai sürüm, **P2** zaman kalırsa. Gerçekleşme durumu bölüm 3.8'dedir.

### 3.1 Bağlantı ve cihazlar

{{tablo prd.md#5.1}}

### 3.2 Görüntü

{{tablo prd.md#5.2}}

### 3.3 Kontrol deneyimi

{{tablo prd.md#5.3}}

### 3.4 Telefon sensörleri

{{tablo prd.md#5.4}}

### 3.5 PC paneli ve otomasyon

{{tablo prd.md#5.5}}

### 3.6 Dosya ve pano

{{tablo prd.md#5.6}}

### 3.7 Veri

{{tablo prd.md#5.7}}

### 3.8 Gerçekleşme durumu

Durumlar: **Denendi**, gerçek Windows bilgisayar, sunucu ve Android 16 emülatörüyle birlikte çalıştırıldı.
**Telefonda**, bunlara ek olarak öğrencinin kendi
telefonunda ve ev sunucusuyla kullanıldı, sorun görülmedi. **Yazıldı**, otomatik testleri geçiyor ama gerçek
donanımda sınanmadı. **Yok**, bu sürümde bulunmuyor.

| Durum | Gereksinimler |
| :--- | :--- |
| Telefonda | FR-01 (QR ile), FR-10, FR-21, FR-22, FR-30, FR-31, FR-51 |
| Denendi | FR-02, FR-03, FR-04, FR-05 (PIN ile), FR-06, FR-07, FR-12, FR-20, FR-23, FR-40, FR-42, FR-43, FR-52, FR-60, FR-61, FR-62, FR-63 |
| Yazıldı | FR-09, FR-11, FR-13 (tek monitör vardı), FR-14, FR-24, FR-25, FR-26, FR-41, FR-44, FR-50 |
| Kısmen | FR-08: sunucu uyandırma paketini gönderebiliyor, ancak kurulumdaki Docker ağı yayın paketlerini ev ağına geçirmediği için özellik kapalı ve düğme nedenini söylüyor |
| Yok | FR-53 (görsel panosu, P2) |
{: .serbest }

## 4. Fonksiyonel olmayan gereksinimler {.devam}

| ID | Hedef | Ölçülen | Sonuç |
| :--- | :--- | :--- | :--- |
| NFR-01 | Dokunuştan ilk kareye medyan 5 sn (aynı ağ), 8 sn (farklı ağ) | Altı bağlantıda 0,7-1,6 sn, medyan 0,8 sn (emülatör, aynı bilgisayar) | Aynı ağda tuttu; farklı ağda (mobil veri) çalıştı ama süresi ölçülmedi |
| NFR-02 | Girdiden görüntüye 150 ms (aynı ağ), 250 ms (farklı ağ) | Uçtan uca ölçülmedi. Kodlama 5 ms, ağ gidiş dönüşü 1 ms; imleç telefonda çizildiği için hareketi beklemez | Ölçülmedi |
| NFR-03 | Aynı ağda 1080p, en az 30 fps | 1080p 30 fps, 1440p 20 fps, 720p 56 fps | Tuttu |
| NFR-04 | Denetimler açıkken görünen uzak alan en az %70 | %72,0 (16:10 ekranda kuramsal üst sınır) | Tuttu |
| NFR-05 | İnternete açık port sıfır | Sunucuda dışarı açılan port, Windows uygulamasında dinleyen TCP portu yok; Compose dosyasını otomatik test denetliyor | Tuttu |
| NFR-06 | 30 dk oturumda çökme yok | 30 dakikalık kesintisiz oturum denenmedi; en uzun test oturumu 8 dakika, çökme yok | Ölçülmedi |
| NFR-07 | Dokunma hedefi en az 48 dp, TalkBack etiketleri, TR ve EN | Otomatik testlerle denetleniyor; TalkBack ile elle kullanılmadı | Kısmen |
| NFR-08 | Aylık maliyet 0 TL | Tailscale Personal, GitHub ve kendi sunucum | Tuttu |

Yöntemler ve bütün sayılar depodaki `docs/olcumler.md` dosyasındadır.

## 5. Mimari

<svg viewBox="0 0 680 330" width="100%" role="img" aria-label="Mimari: telefon ve dizüstü ev sunucusu üzerinden buluşur, veriler doğrudan akar" markdown="0">
<defs><marker id="o" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0 0 10 5 0 10z" fill="#43524e"/></marker><marker id="k" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="5" markerHeight="5" orient="auto-start-reverse"><path d="M0 0 10 5 0 10z" fill="#c8401b"/></marker></defs>
<rect x="1" y="1" width="678" height="328" rx="10" fill="none" stroke="#b9c5bd" stroke-dasharray="5 4"/><text x="16" y="22" font-size="11.5" fill="#43524e">Tailscale özel ağı (WireGuard). İnternete açık port yok.</text>
<g fill="none" stroke="#43524e" stroke-width="1.6" marker-start="url(#o)" marker-end="url(#o)"><path d="M100 208V100H226"/><path d="M580 208V100H454"/></g>
<path d="M196 256H484" stroke="#c8401b" stroke-width="3.5" marker-start="url(#k)" marker-end="url(#k)"/>
<rect x="230" y="40" width="220" height="120" rx="10" fill="#e3e9e1"/><text x="340" y="66" text-anchor="middle" font-size="15" font-weight="600">Ev sunucusu</text><g text-anchor="middle" font-size="11.5" fill="#43524e"><text x="340" y="86">TrueNAS SCALE, Docker Compose</text><text x="340" y="106">apps/server: Dart</text><text x="340" y="122">kayıt, durum, signaling, senkron</text><text x="340" y="142">PostgreSQL 17, gece yedeği</text></g>
<rect x="10" y="210" width="182" height="100" rx="10" fill="#0f5e52"/><text x="101" y="238" text-anchor="middle" font-size="15" font-weight="600" fill="#f3f5f0">Telefon</text><g text-anchor="middle" font-size="11.5" fill="#d5e6e1"><text x="101" y="258">apps/mobile: Flutter Android</text><text x="101" y="276">SQLite, Android Keystore</text><text x="101" y="294">sensörler, bildirim, widget</text></g>
<rect x="488" y="210" width="182" height="100" rx="10" fill="#0f5e52"/><text x="579" y="238" text-anchor="middle" font-size="15" font-weight="600" fill="#f3f5f0">Dizüstü</text><g text-anchor="middle" font-size="11.5" fill="#d5e6e1"><text x="579" y="258">apps/host: Flutter Windows</text><text x="579" y="276">ekran yakalama, SendInput</text><text x="579" y="294">tepsi simgesi, oturum çubuğu</text></g>
<g font-size="11.5" fill="#43524e"><text x="110" y="92">WSS, HTTPS</text><text x="570" y="92" text-anchor="end">WSS</text></g>
<text x="340" y="244" text-anchor="middle" font-size="13" font-weight="600" fill="#c8401b">WebRTC, doğrudan</text><text x="340" y="276" text-anchor="middle" font-size="11.5" fill="#43524e">görüntü, ses, girdi, pano, dosya</text>
</svg>

- **Sunucu yalnızca buluşturur.** Kim çevrimiçi, eşleştirme ve bağlantı bilgisini iletir. Görüntü, girdi
  ve dosyalar telefon ile dizüstü arasında uçtan uca şifreli akar, sunucudan geçmez.
- **Sunucuya güvenilmez.** Her mesaj, gönderen cihazın Ed25519 anahtarıyla imzalıdır. Sunucu ele geçse bile
  araya giremez; yalnızca hizmeti durdurabilir.
- **İmleç telefonda çizilir.** Görüntüye katılmadığı için imleç hareketi görüntü gecikmesinden etkilenmez.

### 5.1 Modüller

| Yol | Sorumluluk |
| :--- | :--- |
| `packages/protocol` | Üç uygulamanın ortak mesajları, imza, eşleştirme, dosya adı güvenliği |
| `packages/rtc` | Sunucu bağlantısı ve WebRTC oturumu; telefon ve dizüstü ortak kullanır |
| `packages/ui` | Ortak tema, yazı tipleri, logo |
| `apps/mobile` | Android istemci: arayüz, hareketler, sensörler, SQLite, Kotlin köprüleri |
| `apps/host` | Windows uygulaması: yakalama, girdi, dosya, telemetri, C++ tepsi ve oturum çubuğu |
| `apps/server` | Cihaz kaydı, durum, signaling, senkronizasyon, oturum geçmişi |
| `infra/` | Docker Compose, Tailscale Serve, yedekleme |

### 5.2 Veri kanalları ve veri modeli

| Kanal | Teslim | İçerik |
| :--- | :--- | :--- |
| `pointer` | Sırasız, tekrar yok | İmleç konumu; geciken paket atılır |
| `control` | Sıralı, güvenilir | Tık, tuş, pano, makro, kalite |
| `file` | Sıralı, güvenilir, akış denetimli | Dosya parçaları, SHA-256 |
| `stats` | Sırasız, tekrar yok | Telemetri, gerçek imleç konumu |

Telefonda SQLite: `hosts`, `session_logs`, `shortcut_layouts`, `macros`, `transfers`, `settings`,
`sync_queue`. Sunucuda PostgreSQL: `devices`, `pairings`, `presence`, `session_logs`, `sync_items`.
Özel anahtar veritabanında değil, Android Keystore destekli güvenli depodadır.

### 5.3 Güvenlik modeli

{{tablo prd.md#8. Güvenlik modeli}}
{: .serbest }

### 5.4 Temel kararlar

{{tablo prd.md#10. Kararlar}}

## 6. Uygulama ekranları

Görüntüler uydurma verilerle, gerçek uygulamadan alındı.

<div class="sira" markdown="0">
<figure><img class="cerceve" src="../images/mobile/ana-ekran-acik.png"><figcaption>Ana ekran: durum kartı ve makrolar</figcaption></figure>
<figure><img class="cerceve" src="../images/mobile/pc-onayi.png"><figcaption>Eşleştirme: kod iki ekranda karşılaştırılır</figcaption></figure>
<figure><img class="cerceve" src="../images/mobile/panel-koyu.png"><figcaption>PC paneli, koyu tema</figcaption></figure>
<figure><img class="cerceve" src="../images/mobile/air-mouse.png"><figcaption>Air mouse</figcaption></figure>
</div>

<figure markdown="0"><img class="cerceve" src="../images/mobile/oturum-yatay.png"><figcaption>Yatay oturum: denetimler boş yan alanda, uzak görüntünün hiçbir pikselini kapatmıyor</figcaption></figure>

<div class="sira" markdown="0">
<figure><img class="cerceve" src="../images/mobile/oturum-yatay-klavye.png"><figcaption>Saydam klavye görüntünün üzerinde, görüntü yerinden oynamıyor</figcaption></figure>
<figure><img class="cerceve" src="../images/mobile/oturum-odak.png"><figcaption>Bölgeye odaklanma: yalnızca seçilen bölüm görünür</figcaption></figure>
</div>

<div class="sira" markdown="0">
<figure><img class="cerceve" src="../images/mobile/oturum-dikey-klavye.png"><figcaption>Dikey oturum, doğrudan yazma</figcaption></figure>
<figure><img class="cerceve" src="../images/mobile/dikte.png"><figcaption>Sesle yazma: metin göndermeden önce görünür</figcaption></figure>
<figure><img class="cerceve" src="../images/mobile/paylas.png"><figcaption>Android paylaşım menüsünden PC'ye</figcaption></figure>
<figure><img class="cerceve" src="../images/mobile/makro-claude.png"><figcaption>Tek dokunuşla Claude oturumu makrosu</figcaption></figure>
</div>

<div class="sira" markdown="0">
<figure><img class="cerceve" src="../images/host/pairing-code-tr-light.png"><figcaption>Windows: QR ve elle yazılabilen kod</figcaption></figure>
<figure><img class="cerceve" src="../images/host/session-tr-light.png"><figcaption>Windows: süren oturum tek tıkla biter</figcaption></figure>
</div>

## 7. İş planı ve görev tanımları

Haftalar plana göredir: 1. hafta, birinci sunumun yapıldığı 25 Kasım 2026 haftasıdır.

{{tablo roadmap.md#1. Genel görünüm}}

### 7.1 Görev tanımları

**Faz 0: Hazırlık**

{{tablo roadmap.md#Faz 0}}

**Faz 1: Dikey dilim**

{{tablo roadmap.md#Faz 1}}

**Faz 2: Kontrol deneyimi**

{{tablo roadmap.md#Faz 2}}

**Faz 3: Dosya ve pano**

{{tablo roadmap.md#Faz 3}}

**Faz 4: Sensör ve PC paneli**

{{tablo roadmap.md#Faz 4}}

**Faz 5: Sertleştirme**

{{tablo roadmap.md#Faz 5}}

**Faz 6: Teslim**

{{tablo roadmap.md#Faz 6}}

### 7.2 İş takip çizelgesi

Planlanan hafta ile gerçekleşen tarih, depodaki commit ve pull request kayıtlarından alındı. Uygulama kodu
plandaki gibi haftalara yayılmadı; 24 Aralık 2026'da yoğun bir çalışmayla yazıldı. Sebebi, kod yazımının
yapay zekâ ajanlarına bırakılmasıyla fazların paralel yürütülebilmesidir.

| İş | Planlanan | Gerçekleşen | Kayıt |
| :--- | :--- | :--- | :--- |
| CRD analizi, PRD, roadmap (T-001) | 1. hafta | 24 Kasım 2026 | İlk commit |
| Birinci sunum (T-002) | 1. hafta | 25 Kasım 2026 | Sunum |
| İskelet, protokol, ortak WebRTC paketi (T-003, T-010) | 1-2. hafta | 24 Aralık 2026 | PR 1 |
| Ekran yakalama ölçümü, ortak tema (T-005) | 1. hafta | 24 Aralık 2026 | PR 2 |
| Sunucu ve veritabanı (T-011) | 2. hafta | 24 Aralık 2026 | PR 3 |
| TrueNAS kurulumu, yedek (T-012) | 2. hafta | 24 Aralık 2026 | PR 4 |
| Windows uygulaması (T-013, T-015, T-016, T-022, T-023, T-030, T-031, T-042, T-043) | 2-5. hafta | 24 Aralık 2026 | PR 5 |
| Bağımsız inceleme ve düzeltmeler (T-050) | 5. hafta | 24 Aralık 2026 | PR 6, PR 7 |
| Android uygulaması (T-014, T-020, T-021, T-024, T-032, T-040, T-041, T-052, T-053) | 2-5. hafta | 24 Aralık 2026 | PR 7 |
| Uçtan uca test ve ölçüm (T-051) | 5. hafta | 24 Aralık 2026 | PR 8 |
| Son cihaz denetimleri, ekran görüntüleri (T-061) | 5. hafta | 24 Aralık 2026 | PR 9 |
| Rapor, sunum, videolar (T-060, T-061, T-062) | 5. hafta ve final | 24 Aralık 2026 | PR 10 |
| Telefon denemesi ve istekleri (T-054) | 5. hafta | 24 Aralık 2026 | PR 11 |
{: .serbest }

## 8. Test ve doğrulama

### 8.1 Otomatik testler

| Bölüm | Test sayısı | Kapsam |
| :--- | ---: | :--- |
| `packages/protocol` | 56 | Mesajlar, imza, tekrar koruması, eşleştirme, dosya adı |
| `packages/rtc` | 24 | Sunucu bağlantısı, kopma, adres filtresi |
| `apps/server` | 87 | Gerçek PostgreSQL ile eşleştirme, iletim, senkron, yetki |
| `apps/host` | 157 | Oturum, girdi, dosya, makro, izinler, arayüz |
| `apps/mobile` | 261 | Hareketler, yazma, kilit, senkron, dosya, arayüz |
| **Toplam** | **585** | Her pull request'te GitHub Actions üzerinde çalışır |

### 8.2 Uçtan uca test

Gerçek sunucu, gerçek Windows bilgisayar ve Android 16 emülatöründeki sürüm derlemesi birlikte çalıştırıldı.

| Adım | Sonuç |
| :--- | :--- |
| Kodla eşleştirme | İlk denemede tamamlandı |
| İlk kare | Altı bağlantıda 0,7-1,6 sn |
| Yazma | Harfler anında geldi; ğ, ü, ş, ç doğru |
| Kalite modları | Oturum kesilmeden 720p 56 fps, 1080p 30 fps, 1440p 20 fps |
| Ağın 6 sn kesilmesi | Ağ döndükten yaklaşık 4 sn sonra aynı oturum sürdü |
| 100 MB, PC'den telefona | 33 sn, SHA-256 eşleşti |
| 100 MB, telefondan PC'ye | Yaklaşık 100 sn (arada ağ kesildi), SHA-256 eşleşti |
{: .serbest }

Ev sunucusu (TrueNAS) ayrıca Tailscale üzerinden dizüstünden denendi: giriş, eşleştirme ve bağlantı mesajları
gidip geldi, sunucu 0,3 saniyede yanıt verdi.

Uygulama son olarak öğrencinin kendi Android telefonunda denendi: QR ile eşleştirme, Türkçe yazma, iki parmakla
kaydırma, air mouse, sesle yazma ve fotoğraf gönderme çalıştı. Wi-Fi kapalıyken mobil veriyle de bağlandı. Bu denemede süre ölçülmedi; tablodaki sayılar
emülatörden gelir. Denemenin sonucunda dört istek çıktı ve bu sürüme eklendi:

| İstek | Yapılan |
| :--- | :--- |
| Android klavyesi görüntüyü yukarı itiyor | Görüntünün üzerine gelen saydam klavye (FR-22) |
| Uygulama açıp ayarlamak telefondan uzun sürüyor | Tek dokunuşla site açma ve Claude'da hazır metinle oturum (FR-42) |
| Ekranın yalnızca bir bölümüyle çalışmak | Bölgeye odaklanma (FR-26) |
| Monitör değiştirme bulunamadı | Menüden araçlara taşınan "Ekran 1/2" düğmesi (FR-13) |
{: .serbest }

### 8.3 Bağımsız inceleme

Sunucu ve Windows uygulaması ile Android uygulaması, kodu yazmayan ayrı ajanlar tarafından güvenlik modeline
karşı incelendi. Her biri 15 bulgu verdi; biri dışında hepsi düzeltildi ve testi eklendi. Açık kalan: kötü
niyetli bir sunucu, sonsuz küçük parçaya bölünmüş tek bir mesajla telefonun belleğini doldurabilir. Öne çıkanlar:

| Bulgu | Düzeltme |
| :--- | :--- |
| Bilgisayar, bağlantısı sessizce ölünce kendini çevrimiçi sanıyordu | 5 saniyede bir yoklama, uyanınca yeniden bağlanma |
| Ele geçirilmiş sunucu, senkron yoluyla makroları değiştirebiliyordu | Kayıtlar cihaz anahtarıyla imzalı; yabancı kayıt onaysız çalışmaz |
| Ana ekran widget'ı uygulama kilidini aşabiliyordu | İstekler kilit açıldıktan sonra çalışır |
| Bağlı telefon, kendi tıklamasıyla başka bir telefonu ekleyebilirdi | Oturum sürerken eşleştirme ve izinler kapalı |
| Kapanan pencerenin silik izi görüntüde kalıyordu (uçtan uca test) | Kodlayıcı VP8'den VP9'a alındı; iz alanı %2,3'ten %0,1'e indi |
{: .serbest }

## 9. Risk analizi ve B planı

| ID | Risk | Olasılık / etki | Önlem | B planı | Sonuç |
| :--- | :--- | :--- | :--- | :--- | :--- |
| R-01 | Android'de WebRTC, Tailscale ağını kullanamayabilir | Orta / yüksek | Dizüstünün Tailscale adresi de aday olarak gönderilir | TrueNAS'ta yalnızca özel ağa açık TURN; o da olmazsa sunucu üzerinden aktarım | Gerçekleşmedi: gerçek telefon, Wi-Fi'da ve mobil veride Tailscale ile bağlandı |
| R-02 | Windows'ta video kodlama CPU'yu zorlayabilir | Orta / orta | Kalite modları, çözünürlük ve kare sınırı | Donanım kodlayıcısı ya da daha düşük çözünürlük | Gerçekleşmedi: 1080p'de CPU %6,4 |
| R-03 | Tek kişiyle kapsam fazla | Yüksek / yüksek | Önce çalışan dikey dilim, sonra ek özellikler | P2'ler, ardından FR-63, FR-41, FR-31, FR-62 çıkarılır | Yalnızca FR-53 yapılmadı |
| R-04 | Dizüstü uykuya geçer ya da kilitlenir | Yüksek / orta | Prizdeyken uyanık tutma, durumu telefonda gösterme | Güç ayarlarını elle değiştirmek | Uyanık tutma eklendi; uzaktan kilit açılamıyor |
| R-05 | Okul ağı doğrudan bağlantıya izin vermez | Orta / orta | Tailscale kendi aktarıcısına düşer | Telefonun mobil verisi; yedek ekran kaydı | Okul ağında denenmedi |
| R-06 | Ev interneti kesilir | Düşük / yüksek | Gece yedeği, kendiliğinden yeniden başlama | Aynı sunucunun dizüstünde çalışan yerel profili | Yerel profil denendi |
| R-07 | Dizüstünde Tailscale ile DPI aşma aracı (GoodbyeDPI) çakışır, internet kesilir | Yüksek / yüksek | Kurulumdan önce denemek | GoodbyeDPI kapalı tutulur | Gerçekleşti: ikisi birlikte açılınca internet kesildi, GoodbyeDPI kapatılınca düzeldi |

## 10. Ders konularının karşılığı {.devam}

| Konu | Projede |
| :--- | :--- |
| Durum yönetimi, gezinme | Riverpod, go_router |
| Jestler ve özel arayüz | Trackpad ve dokunma modu, yakınlaştırma, yüzen denetim, kısayol çubuğu |
| Kamera | QR ile eşleştirme |
| Jiroskop | Air mouse |
| Mikrofon | Sesle yazma |
| Biyometri, güvenli depolama | Uygulama kilidi, cihaz anahtarı |
| Yerel veritabanı | SQLite (drift), sürümlü şema |
| Uzak sunucu | PostgreSQL; cihaz kaydı, senkronizasyon, oturum geçmişi |
| Ağ | REST, WebSocket, WebRTC |
| Arka plan, bildirim | Ön plan servisi ile dosya aktarımı, ilerleme bildirimi |
| Intent, widget | Paylaşım menüsü, ana ekran widget'ı |
| Yerelleştirme, erişilebilirlik | Türkçe ve İngilizce, TalkBack etiketleri, büyük yazı |
| Test | Birim, widget, entegrasyon ve uçtan uca test; GitHub Actions |
{: .serbest }

## 11. Bilinen sınırlar ve sonraki adımlar {.devam}

- Windows kilit ekranı ve yönetici onayı (UAC) penceresi yönetilemez; uygulama kullanıcı yetkisiyle çalışır.
- Yalnızca Android istemci ve Windows bilgisayar desteklenir.
- Telefonda ve bilgisayarda Tailscale açık olmalıdır. Ev interneti kesilirse yeni oturum açılamaz.
- Bölgeye odaklanma yalnızca görüntüyü ve imleci sınırlar; klavye kısayolları bütün bilgisayarda çalışır.
- Birden fazla monitör, donanım klavye ve faresi ile TalkBack gerçek donanımda denenmedi.
- Telefondan bilgisayara dosya hızı, paket kaybı olan ağlarda WebRTC'nin tıkanıklık denetimiyle sınırlıdır.

Sonraki adımlar: Wake-on-LAN için küçük bir ev ağı yardımcısı, görsel panosu ve Play Store kapalı testi.

## 12. Bağlantılar {.devam}

- Kaynak kod: <https://github.com/AbdyTekin/abdy-remote-desktop>
- Uygulama tanıtım videosu (YouTube): @@TANITIM_VIDEO@@
- Uygulama anlatım videosu: @@ANLATIM_VIDEO@@
- Ayrıntılı dokümanlar depoda: `docs/prd.md`, `docs/roadmap.md`, `docs/crd-analizi.md`, `docs/olcumler.md`
