# Abdy Remote Desktop

Android telefondan Windows dizüstünü, cihazlar farklı ağlardayken bile yönetmek için kişisel uzak
masaüstü. Mobile Programming dersi projesi (2026-2027 Güz).

| Parça | Teknoloji |
| :--- | :--- |
| Telefon istemcisi | Flutter (Android), SQLite |
| PC host'u | Flutter (Windows), WebRTC |
| Sunucu | Dart, PostgreSQL, Docker Compose (TrueNAS SCALE) |
| Ağ | Tailscale, internete açık port yok |

| ![Ana ekran](docs/images/mobile/ana-ekran-acik.png) | ![Dikey oturum](docs/images/mobile/oturum-dikey-klavye.png) | ![PC paneli](docs/images/mobile/panel-koyu.png) |
| :---: | :---: | :---: |
| Durum ve makrolar | Trackpad ve doğrudan yazma | PC paneli |

![Yatay oturum: denetimler görüntünün yanında](docs/images/mobile/oturum-yatay.png)

## Neler yapıyor?

- **Ekran ve denetim:** 1080p 30 fps görüntü, trackpad ve dokunma modu, Türkçe karakterlerle doğrudan
  yazma, düzenlenebilir kısayol çubuğu. Denetimler uzak görüntünün hiçbir pikselini kapatmaz; saydam
  klavye görüntüyü itmez. Ekranın bir bölümüne odaklanılabilir, monitör değiştirilebilir.
- **Telefon yetenekleri:** jiroskopla air mouse, sesle yazma, QR ile eşleştirme, uygulama kilidi, widget.
- **PC paneli:** işlemci, bellek, pil, disk ve ağ; medya denetimi, uyku ve kilitleme.
- **Makrolar:** tek dokunuşla tuş dizisi, uygulama, tarayıcıda site ya da Claude'da hazır metinle oturum.
- **Dosya ve pano:** Android paylaşım menüsünden PC'ye, PC'den telefona, iki yönlü metin panosu.
- **Güvenlik:** uçtan uca şifreli ve imzalı; sunucuya güvenilmez, internete açık port yoktur.

**Durum:** Üç parça da çalışıyor; gerçek dizüstü, ev sunucusu ve gerçek bir Android telefonla denendi.
Ölçümler Android emülatörüyle yapıldı. Görevler [roadmap](docs/roadmap.md), sayılar
[ölçümler](docs/olcumler.md) dosyasında.

## Kurulum

1. Sunucuyu kur: [infra/README.md](infra/README.md).
2. Dizüstünde ve telefonda Tailscale'i aynı hesapla aç.
3. Windows uygulamasını çalıştır, Ayarlar'da sunucu adresini yaz, **Telefon eşleştir**'e tıkla.
4. Telefondaki uygulamayla QR kodu tara ve dizüstünde onayla.

Derleme ve test komutları [AGENTS.md](AGENTS.md) dosyasındadır.

## Dokümanlar

- [Chrome Remote Desktop analizi](docs/crd-analizi.md)
- [PRD: kapsam, gereksinimler, mimari, kararlar](docs/prd.md)
- [Roadmap: iş planı ve organizasyon şeması](docs/roadmap.md)
- [Ölçümler](docs/olcumler.md)
- [AGENTS.md](AGENTS.md): yapay zekâ kodlama ajanları için kurallar
