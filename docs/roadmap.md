# Roadmap ve iş planı

Takvim ders haftalarıyla yazılmıştır (H6 = 1. tur sunumların başladığı hafta). **Vize H8 ve
finallerden önceki son ders H14 varsayımdır;** kesinleşince yalnızca bu dosya güncellenir.

Gereksinim numaraları (FR, NFR, R, K) için bkz. [PRD](prd.md).

## 1. Genel görünüm

| Faz | Hafta | Hedef | Çıkış ölçütü |
| :--- | :--- | :--- | :--- |
| 0 Hazırlık | H6 | Doküman, iskelet, iki teknik spike | R-01 ve R-02 için ölçülmüş karar |
| 1 Dikey dilim | H7-H8 | **Vize prototipi** | Farklı ağdan görüntü, tık ve yazma çalışır |
| 2 Kontrol deneyimi | H9-H10 | CRD'den görünür şekilde iyi kontrol | NFR-04 ölçümü %70 ve üstü |
| 3 Dosya ve pano | H11 | Telefon-PC paylaşımı | 100 MB dosya, SHA-256 eşleşir |
| 4 Sensör ve panel | H12 | Air mouse, ses, telemetri, makro | S3 ve S5 senaryoları canlı gösterilir |
| 5 Sertleştirme | H13 | Güvenlik, ölçüm, dayanıklılık | NFR tablosu ölçülerle dolu |
| 6 Teslim | H14 ve final | Nihai sunum, video, rapor | Ders maddeleri 7 ve 8 tamam |

```mermaid
flowchart LR
  F0["Faz 0<br/>H6"] --> F1["Faz 1<br/>H7-H8<br/>Vize"] --> F2["Faz 2<br/>H9-H10"] --> F3["Faz 3<br/>H11"] --> F4["Faz 4<br/>H12"] --> F5["Faz 5<br/>H13"] --> F6["Faz 6<br/>H14, final"]
```

**Kesme sırası.** Gecikme olursa önce P2'ler, sonra FR-63, FR-41, FR-31, FR-62 ertelenir. Faz 1
kesilmez.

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

### Faz 0: Hazırlık (H6)

| ID | Görev | Bağlı | Bitti sayılır | Durum |
| :--- | :--- | :--- | :--- | :--- |
| T-001 | Repo, CRD analizi, PRD, roadmap, ajan kuralları | - | Dosyalar `main` dalında | bitti |
| T-002 | 1. tur sunumu | T-001 | 5 dakikada prova edildi | inceleme |
| T-003 | Flutter SDK kurulumu, pub workspace iskeleti, CI (format, analyze, test) | T-001 | Üç uygulama açılır, CI yeşil, `AGENTS.md` komutları dolu | yapılacak |
| T-004 | Spike R-01: Android ve Windows arasında Tailscale üzerinden WebRTC veri kanalı | T-003 | Dört ağ koşulunda sonuç tablosu ve karar | yapılacak |
| T-005 | Spike R-02: Windows ekran yakalama, `SendInput`, CPU/fps/gecikme ölçümü | T-003 | Ölçüm tablosu, NFR güncellemesi | yapılacak |

T-004 koşulları: aynı Wi-Fi, telefon mobil veride, dizüstü okul ağında, Tailscale yalnızca relay.

### Faz 1: Dikey dilim (H7-H8, vize)

| ID | Görev | FR | Bağlı | Bitti sayılır | Durum |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T-010 | `packages/protocol` v1: zarf, imza, sürüm | - | T-003 | Reddetme testleri dâhil yeşil | yapılacak |
| T-011 | Sunucu: şema, cihaz kaydı, durum, signaling | FR-03, FR-61 | T-010 | İki sahte cihaz testte eşleşir | yapılacak |
| T-012 | Compose ve Tailscale sidecar, TrueNAS'a kurulum, yedek | FR-61 | T-011 | Telefondan `/health` yanıtı, dış porttan yanıt yok | yapılacak |
| T-013 | Host: tray, QR, onay penceresi, iptal | FR-01, FR-06 | T-010, T-011 | Süresi geçen kod reddedilir | yapılacak |
| T-014 | Mobil: QR okuma, cihaz listesi, SQLite | FR-01, FR-02, FR-60 | T-010, T-011 | Sunucu kapalıyken liste açılır | yapılacak |
| T-015 | `packages/rtc` ve ekran yayını | FR-04, FR-10 | T-004, T-005, T-013, T-014 | Farklı ağdan ilk kare | yapılacak |
| T-016 | Trackpad, dokunma modu, doğrudan yazma | FR-21, FR-22 | T-015 | Türkçe karakter testi geçer | yapılacak |
| T-017 | Vize demosu, yedek ekran kaydı, 1. tanıtım paylaşımı | - | T-016 | Okul ağında prova | yapılacak |

### Faz 2: Kontrol deneyimi (H9-H10)

| ID | Görev | FR | Bağlı | Bitti sayılır | Durum |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T-020 | Yüzen denetim ve titreşim | FR-20, FR-24 | T-016 | NFR-04 ölçüldü | yapılacak |
| T-021 | Düzenlenebilir kısayol çubuğu | FR-23 | T-016 | Düzen yeniden açılışta korunur | yapılacak |
| T-022 | Yakınlaştırma, kalite modları, istatistik katmanı | FR-11, FR-12 | T-015 | Mod değişimi oturumu kesmez | yapılacak |
| T-023 | Yeniden bağlanma ve uyanık tutma | FR-07, FR-09 | T-015 | Wi-Fi kapatılınca 10 sn içinde sürer | yapılacak |
| T-024 | Biyometrik kilit | FR-05 | T-014 | Arka plan dönüşünde istenir | yapılacak |
| T-025 | 2. tur sunumu ve 2. tanıtım paylaşımı (yaklaşık H9) | - | - | Yapıldı | yapılacak |

### Faz 3: Dosya ve pano (H11)

| ID | Görev | FR | Bağlı | Bitti sayılır | Durum |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T-030 | İki yönlü metin panosu | FR-50 | T-015 | Döngüye girmez, kapatılabilir | yapılacak |
| T-031 | Dosya gönderme, bütünlük ve yol güvenliği | FR-51 | T-015 | SHA-256 eşleşir, `..` reddedilir | yapılacak |
| T-032 | Android paylaşım menüsü ve ilerleme bildirimi | FR-51 | T-031 | Galeriden paylaşım çalışır | yapılacak |

### Faz 4: Sensör ve PC paneli (H12)

| ID | Görev | FR | Bağlı | Bitti sayılır | Durum |
| :--- | :--- | :--- | :--- | :--- | :--- |
| T-040 | Air mouse | FR-30 | T-016 | Bırakınca imleç durur | yapılacak |
| T-041 | Sesle yazma | FR-31 | T-016 | Göndermeden önce metin görünür | yapılacak |
| T-042 | Telemetri ve medya kontrolü | FR-40, FR-41 | T-011, T-015 | Yayın açmadan veri gelir | yapılacak |
| T-043 | Makrolar, sunucu senkronu, oturum geçmişi | FR-42, FR-62, FR-63 | T-011, T-021 | İzin listesi dışı eylem reddedilir | yapılacak |
| T-044 | 3. tur sunumu ve 3. tanıtım paylaşımı (yaklaşık H12) | - | - | Yapıldı | yapılacak |

### Faz 5: Sertleştirme (H13)

| ID | Görev | Bağlı | Bitti sayılır | Durum |
| :--- | :--- | :--- | :--- | :--- |
| T-050 | Güvenlik gözden geçirmesi (PRD bölüm 8'in her satırı) | Faz 4 | Her satır için test veya kanıt | yapılacak |
| T-051 | NFR ölçümleri ve 30 dk dayanıklılık | Faz 4 | NFR tablosunda ölçülen değerler | yapılacak |
| T-052 | Erişilebilirlik ve TR/EN metinler | Faz 4 | NFR-07 | yapılacak |
| T-053 | P2 adayları: widget, çoklu monitör, ses, Wake-on-LAN | T-051 | Yalnızca zaman kalırsa | yapılacak |

### Faz 6: Teslim (H14 ve final)

| ID | Görev | Bağlı | Bitti sayılır | Durum |
| :--- | :--- | :--- | :--- | :--- |
| T-060 | Nihai sunum ve canlı demo | Faz 5 | Son derste sunuldu | yapılacak |
| T-061 | Final videosu | T-060 | Gönderildi | yapılacak |
| T-062 | Proje raporu, tüm dosyalar dâhil | T-060 | Gönderildi | yapılacak |
| T-063 | Opsiyonel: Play Store kapalı test | T-051 | Yayında | yapılacak |

## 4. Haftalık ritim

- Her hafta `docs/raporlar/HNN.md`: planlanan, biten (T numaraları), ölçüm veya ekran görüntüsü,
  sorunlar, harcanan saat, tanıtım bağlantısı, gelecek hafta.
- Sunum sırası geldiğinde rapor slayta dönüştürülür.
- Faz sonunda roadmap durumu ve PRD'deki NFR ölçümleri güncellenir.
