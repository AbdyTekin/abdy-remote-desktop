# Abdy Remote Desktop

Android telefondan Windows dizüstünü, cihazlar farklı ağlardayken bile yönetmek için kişisel uzak
masaüstü. Mobile Programming dersi projesi (2026-2027 Güz).

| Parça | Teknoloji |
| :--- | :--- |
| Telefon istemcisi | Flutter (Android), SQLite |
| PC host'u | Flutter (Windows), WebRTC |
| Sunucu | Dart, PostgreSQL, Docker Compose (TrueNAS SCALE) |
| Ağ | Tailscale, internete açık port yok |

**Durum:** Planlama tamam, kod henüz yok. Sıradaki görev T-003 (iskelet).

## Dokümanlar

- [Chrome Remote Desktop analizi](docs/crd-analizi.md)
- [PRD: kapsam, gereksinimler, mimari, kararlar](docs/prd.md)
- [Roadmap: iş planı ve organizasyon şeması](docs/roadmap.md)
- [AGENTS.md](AGENTS.md): yapay zekâ kodlama ajanları için kurallar
