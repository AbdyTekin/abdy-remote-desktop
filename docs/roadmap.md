# Roadmap ve iş planı

Haftalar bu plana göre sayılır: **1. hafta = 1. tur sunumunun haftası, yani vizelerden sonraki
ikinci hafta.** Finallerden önceki son dersin 5. haftada olduğu varsayılmıştır; kesinleşince yalnızca
bu dosya güncellenir.

Gereksinim numaraları (FR, NFR, R, K) için bkz. [PRD](prd.md).

## 1. Genel görünüm

| Faz | Hafta | Hedef | Çıkış ölçütü |
| :--- | :--- | :--- | :--- |
| 0 Hazırlık | 1 | Doküman, iskelet, iki teknik spike | R-01 ve R-02 için ölçülmüş karar |
| 1 Dikey dilim | 2-3 | **Prototip** | Farklı ağdan görüntü, tık ve yazma çalışır |
| 2 Kontrol deneyimi | 3-4 | CRD'den görünür şekilde iyi kontrol | NFR-04 ölçümü %70 ve üstü |
| 3 Dosya ve pano | 4 | Telefon-PC paylaşımı | 100 MB dosya, SHA-256 eşleşir |
| 4 Sensör ve panel | 4-5 | Air mouse, ses, telemetri, makro | S3 ve S5 senaryoları canlı gösterilir |
| 5 Sertleştirme | 5 | Güvenlik, ölçüm, dayanıklılık | NFR tablosu ölçülerle dolu |
| 6 Teslim | 5 (son ders) ve final | Nihai sunum, video, rapor | Ders maddeleri 7 ve 8 tamam |

```mermaid
flowchart LR
  F0["Faz 0<br/>1. hafta"] --> F1["Faz 1<br/>2-3. hafta<br/>Prototip"] --> F2["Faz 2<br/>3-4. hafta"] --> F3["Faz 3<br/>4. hafta"] --> F4["Faz 4<br/>4-5. hafta"] --> F5["Faz 5<br/>5. hafta"] --> F6["Faz 6<br/>Son ders, final"]
```

**Kesme sırası.** Gecikme olursa önce P2'ler, sonra FR-63, FR-41, FR-31, FR-62 ertelenir. Faz 1
kesilmez. 3. haftanın sonunda prototip çalışmıyorsa bu sıra hemen uygulanır.

## 2. Organizasyon şeması

```mermaid
flowchart TB
  Y["Proje yürütücüsü<br/>Abdullah Tekin"]
  Y --> M["Mobil istemci<br/>Abdullah Tekin"]
  Y --> H["Windows host<br/>Abdullah Tekin"]
  Y --> S["Sunucu ve altyapı<br/>Abdullah Tekin"]
  Y --> T["Test ve güvenlik<br/>Abdullah Tekin"]
  Y --> P["Halkla ilişkiler ve raporlama<br/>Abdullah Tekin"]
```

Tek kişilik ekip: bütün rollerin sorumlusu aynı kişidir. Yapay zekâ kodlama ajanları araç olarak
kullanılır, ekip üyesi değildir; her değişikliği yürütücü gözden geçirir ve birleştirir.
Performans kaydı haftalık raporda tutulur (planlanan, biten, harcanan saat).

## 3. Görevler

Durum: `yapılacak`, `sürüyor`, `inceleme`, `bitti`. Durum, işi bitiren PR içinde güncellenir.
Her görev tek oturumda bitecek büyüklüktedir; bitmiyorsa bölünür.

### Faz 0: Hazırlık (1. hafta)

| ID | Görev | Bağlı | Bitti sayılır | Durum |
| :--- | :--- | :--- | :--- | :--- |
| T-001 | Repo, CRD analizi, PRD, roadmap, ajan kuralları | - | Dosyalar `main` dalında | bitti |
| T-002 | 1. tur sunumu | T-001 | 5 dakikada prova edildi | inceleme |
| T-003 | Flutter SDK kurulumu, pub workspace iskeleti, CI (format, analyze, test) | T-001 | Üç uygulama açılır, CI yeşil, `AGENTS.md` komutları dolu | bitti |
| T-004 | Spike R-01: Android ve Windows arasında Tailscale üzerinden WebRTC veri kanalı | T-003 | Dört ağ koşulunda sonuç tablosu ve karar | sürüyor |
| T-005 | Spike R-02: Windows ekran yakalama, `SendInput`, CPU/fps/gecikme ölçümü | T-003 | Ölçüm tablosu, NFR güncellemesi | bitti |

T-004 koşulları: aynı Wi-Fi, telefon mobil veride, dizüstü okul ağında, Tailscale yalnızca relay.

### Faz 1: Dikey dilim (2-3. hafta, prototip)

| ID | Görev | FR | Bağlı | Bitti sayılır | Durum |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T-010 | `packages/protocol` v1: zarf, imza, sürüm | - | T-003 | Reddetme testleri dâhil yeşil | bitti |
| T-011 | Sunucu: şema, cihaz kaydı, durum, signaling | FR-03, FR-61 | T-010 | İki sahte cihaz testte eşleşir | bitti |
| T-012 | Compose ve Tailscale sidecar, TrueNAS'a kurulum, yedek | FR-61 | T-011 | Telefondan `/health` yanıtı, dış porttan yanıt yok | bitti |
| T-013 | Host: tray, QR, onay penceresi, iptal | FR-01, FR-06 | T-010, T-011 | Süresi geçen kod reddedilir | bitti |
| T-014 | Mobil: QR okuma, cihaz listesi, SQLite | FR-01, FR-02, FR-60 | T-010, T-011 | Sunucu kapalıyken liste açılır | bitti |
| T-015 | `packages/rtc` ve ekran yayını | FR-04, FR-10 | T-004, T-005, T-013, T-014 | Farklı ağdan ilk kare | sürüyor |
| T-016 | Trackpad, dokunma modu, doğrudan yazma | FR-21, FR-22 | T-015 | Türkçe karakter testi geçer | bitti |
| T-017 | Prototip demosu, yedek ekran kaydı, 1. tanıtım paylaşımı | - | T-016 | Okul ağında prova | yapılacak |

### Faz 2: Kontrol deneyimi (3-4. hafta)

| ID | Görev | FR | Bağlı | Bitti sayılır | Durum |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T-020 | Floating controls ve titreşim | FR-20, FR-24 | T-016 | NFR-04 ölçüldü | bitti |
| T-021 | Düzenlenebilir kısayol çubuğu | FR-23 | T-016 | Düzen yeniden açılışta korunur | bitti |
| T-022 | Yakınlaştırma, kalite modları, istatistik katmanı | FR-11, FR-12 | T-015 | Mod değişimi oturumu kesmez | bitti |
| T-023 | Yeniden bağlanma ve uyanık tutma | FR-07, FR-09 | T-015 | Wi-Fi kapatılınca 10 sn içinde sürer | sürüyor |
| T-024 | Biyometrik kilit | FR-05 | T-014 | Arka plan dönüşünde istenir | bitti |
| T-025 | 2. tur sunumu ve 2. tanıtım paylaşımı (yaklaşık 4. hafta) | - | - | Yapıldı | yapılacak |

### Faz 3: Dosya ve pano (4. hafta)

| ID | Görev | FR | Bağlı | Bitti sayılır | Durum |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T-030 | İki yönlü metin panosu | FR-50 | T-015 | Döngüye girmez, kapatılabilir | sürüyor |
| T-031 | Dosya gönderme, bütünlük ve yol güvenliği | FR-51 | T-015 | SHA-256 eşleşir, `..` reddedilir | bitti |
| T-032 | Android paylaşım menüsü ve ilerleme bildirimi | FR-51 | T-031 | Galeriden paylaşım çalışır | bitti |

### Faz 4: Sensör ve PC paneli (4-5. hafta)

| ID | Görev | FR | Bağlı | Bitti sayılır | Durum |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T-040 | Air mouse | FR-30 | T-016 | Bırakınca imleç durur | bitti |
| T-041 | Sesle yazma | FR-31 | T-016 | Göndermeden önce metin görünür | bitti |
| T-042 | Telemetri ve medya kontrolü | FR-40, FR-41 | T-011, T-015 | Yayın açmadan veri gelir | bitti |
| T-043 | Makrolar, sunucu senkronu, oturum geçmişi | FR-42, FR-62, FR-63 | T-011, T-021 | İzin listesi dışı eylem reddedilir | bitti |
| T-044 | 3. tanıtım paylaşımı (5. hafta); 3. tur sunumu yerine nihai sunum (T-060) | - | - | Yapıldı | yapılacak |

### Faz 5: Sertleştirme (5. hafta)

| ID | Görev | Bağlı | Bitti sayılır | Durum |
| :--- | :--- | :--- | :--- | :--- |
| T-050 | Güvenlik gözden geçirmesi (PRD bölüm 8'in her satırı) | Faz 4 | Her satır için test veya kanıt | bitti |
| T-051 | NFR ölçümleri ve 30 dk dayanıklılık | Faz 4 | NFR tablosunda ölçülen değerler | sürüyor |
| T-052 | Erişilebilirlik ve TR/EN metinler | Faz 4 | NFR-07 | sürüyor |
| T-053 | P2 adayları: widget, çoklu monitör, ses, Wake-on-LAN | T-051 | Yalnızca zaman kalırsa | sürüyor |
| T-054 | Telefon denemesinin istekleri: saydam klavye, bölgeye odaklanma, tek dokunuşluk site ve Claude makroları, monitör düğmesi | T-016, T-043 | FR-13, FR-22, FR-26 ve FR-42 ölçütleri | bitti |

### Faz 6: Teslim (son ders ve final)

| ID | Görev | Bağlı | Bitti sayılır | Durum |
| :--- | :--- | :--- | :--- | :--- |
| T-060 | Nihai sunum ve canlı demo | Faz 5 | Son derste sunuldu | sürüyor |
| T-061 | Final videosu | T-060 | Gönderildi | sürüyor |
| T-062 | Proje raporu, tüm dosyalar dâhil | T-060 | Gönderildi | sürüyor |
| T-063 | Opsiyonel: Play Store kapalı test | T-051 | Yayında | yapılacak |

## 4. Haftalık ritim

- Her hafta `docs/raporlar/hafta-N.md`: planlanan, biten (T numaraları), ölçüm veya ekran görüntüsü,
  sorunlar, harcanan saat, tanıtım bağlantısı, gelecek hafta.
- Sunum sırası geldiğinde rapor slayta dönüştürülür.
- Faz sonunda roadmap durumu ve PRD'deki NFR ölçümleri güncellenir.
