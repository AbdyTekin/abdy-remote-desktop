# Ev sunucusu: kurulum ve bakım

| Dosya | Ne işe yarar |
| :--- | :--- |
| `compose.yaml` | TrueNAS (veya Docker çalışan herhangi bir Linux) üzerindeki asıl kurulum |
| `compose.local.yaml` | Aynı sunucu, Tailscale'siz; geliştirme ve demo için bu bilgisayarda (R-06) |
| `compose.test.yaml` | Entegrasyon testlerinin geçici veritabanı |
| `.env.example` | Ayarların listesi |

`compose.yaml` dört konteyner çalıştırır:

| Konteyner | Görevi | Ağ |
| :--- | :--- | :--- |
| `tailscale` | Tailnet'e katılır, HTTPS 443'ü `server`'a iletir (Tailscale Serve) | İnternete çıkar, `server`'ı görür |
| `server` | `apps/server` | İnternete çıkamaz, dışarı port açmaz |
| `db` | PostgreSQL 17 | Yalnızca `server` ve `backup` görür |
| `backup` | Her gece 03:30'da yedek alır, 14 gün saklar | Yalnızca `db`'yi görür |

## 1. Tailscale hazırlığı (bir kez)

[Tailscale yönetim panelinde](https://login.tailscale.com/admin/dns), **DNS** sayfasında:

1. **MagicDNS** açık olmalı.
2. **HTTPS Certificates** altında **Enable HTTPS** seçilmeli. Bu adım sertifika için şarttır.
   Sertifikalar herkese açık bir kayda (Certificate Transparency) yazılır; yani `ard` makine adı
   ve tailnet adı görünür olur. Adres yine de yalnızca tailnet içinden açılır.

İsteğe bağlı: **Settings > Keys** altından tek kullanımlık bir auth key üretip `TS_AUTHKEY` olarak
verebilirsiniz. Vermezseniz ilk açılışta log'da bir giriş bağlantısı çıkar.

## 2. TrueNAS SCALE'e kurulum

TrueNAS 24.10 veya üstü gerekir (uygulamalar Docker Compose ile çalışır).

1. **İmaj erişimi.** İmajı `server-image` GitHub Actions iş akışı üretir. Depo private olduğu için
   paket de private başlar. İki seçenek var:
   - GitHub'da paketin sayfasında **Package settings > Change visibility > Public**. İmajda yalnızca
     derlenmiş sunucu bulunur; anahtar ya da ayar bulunmaz.
   - Ya da TrueNAS'ta **Apps > Configuration > Sign-in to a Docker registry**: adres
     `https://ghcr.io`, kullanıcı adınız ve `read:packages` yetkili bir GitHub token'ı.
2. **Yedek klasörü (önerilir).** Bir dataset açın, örneğin `/mnt/tank/ard-backups`.
3. **Apps > Discover Apps**, sağ üstteki **⋮ > Install via YAML**. Ad: `ard`.
4. `compose.yaml` içeriğini yapıştırın. Olduğu gibi çalışır. İsterseniz `${...}` ile yazılmış şu
   değerleri doğrudan değiştirin:

   | Yazan | Yerine |
   | :--- | :--- |
   | `${TS_AUTHKEY:-}` | Auth key |
   | `${ARD_BACKUP_DIR:-backups}` | `/mnt/tank/ard-backups` |

   Kalanlar varsayılan değerleriyle çalışır.
5. **Save**. Auth key vermediyseniz `tailscale` konteynerinin log'unu açın ve
   `To authenticate, visit:` satırının altındaki `https://login.tailscale.com/a/...` bağlantısından
   30 dakika içinde onaylayın (süre dolarsa konteyner yeni bir bağlantı üretir).
   Onaylanana kadar bu konteyner "unhealthy" görünür; bu beklenen durumdur.
6. Tailscale panelinde `ard` makinesinin menüsünden **Disable key expiry** seçin. Seçilmezse
   sunucu yaklaşık altı ay sonra tailnet'ten düşer.

Docker çalışan başka bir makinede `docker compose -f infra/compose.yaml up -d` yeterlidir.
Ayarları değiştirmek için `.env.example` dosyasını `infra/.env` olarak kopyalayın.

### Güncelleme

Uygulamanın sayfasında **Update** ya da **⋮ > Pull images**, sonra yeniden başlatma. Veritabanı
şeması açılışta kendiliğinden yükseltilir. Güncellemeden önce elle yedek almak için bölüm 4'e bakın.

## 3. Çalıştığını denetleme

Tailscale'i açık bir telefon ya da bilgisayardan:

```
https://ard.<tailnet>.ts.net/health
{"status":"ok","version":"1.0.0","database":"up"}
```

İlk istek, sertifika alındığı için birkaç saniye sürebilir. Bütün akışı (iki sahte cihaz, eşleştirme,
teklif/yanıt, REST) denemek için depo kökünde:

```
dart run apps/server/tool/smoke.dart https://ard.<tailnet>.ts.net
```

| Belirti | Neden |
| :--- | :--- |
| Adres bulunamıyor | Cihazda Tailscale kapalı ya da MagicDNS kapalı |
| Sertifika hatası | Panelde HTTPS Certificates açılmamış |
| 502 | `server` konteyneri çalışmıyor, log'una bakın |
| `"database":"down"`, 503 | `db` konteyneri çalışmıyor |

Uygulamalara sunucu adresi olarak `https://ard.<tailnet>.ts.net` yazılır.

## 4. Yedek ve geri yükleme

Yedekler `ard-YYYYAAGG-SSDDSS.dump` adıyla yazılır (UTC). Yedek alınamazsa eskiler silinmez ve
`backup` konteyneri 26 saat sonra "unhealthy" olur. Yedekler aynı makinede durur; disk arızasına
karşı dataset'i TrueNAS'ın kendi replikasyonuyla başka bir yere de kopyalayın.

TrueNAS'ta konteyner adları `ix-ard-` ile başlar; başka makinede `ard-` ile. Komutlar
**System > Shell** içindir ve `sudo` gerekebilir.

```sh
# Hemen yedek al (konteyner açılışta, son yedek 20 saatten eskiyse kendisi de alır)
docker exec ix-ard-backup-1 sh -c \
  'PGPASSWORD=$(cat /secrets/db_password) pg_dump --format=custom --file=/backups/ard-elle.dump'

# Yedekleri listele
docker exec ix-ard-backup-1 ls -l /backups

# Geri yükle: önce sunucuyu durdur, sonra yükle, sonra başlat
docker stop ix-ard-server-1
docker exec ix-ard-backup-1 sh -c 'PGPASSWORD=$(cat /secrets/db_password) \
  pg_restore --clean --if-exists --single-transaction -d ard /backups/ard-20261224-003000.dump'
docker start ix-ard-server-1
```

`--single-transaction` sayesinde yarım kalan bir yükleme eski veriyi bozmaz.

Veritabanı parolası ilk açılışta rastgele üretilir ve `db-secret` biriminde durur; `db-data` yalnızca
bu parolayı kabul eder, bu yüzden ikisi birlikte yaşar.

`tailscale-state` birimi makinenin tailnet kimliğini tutar ve yedeğe girmez. Kaybolursa yeniden giriş
yapmak yeter.

## 5. Yerel profil (geliştirme ve demo)

Ev interneti kesilirse aynı sunucu dizüstünde çalışır (R-06):

```
docker compose -f infra/compose.local.yaml up -d --wait
curl http://127.0.0.1:8080/health
docker compose -f infra/compose.local.yaml down
```

| Değişken | Varsayılan | Anlamı |
| :--- | :--- | :--- |
| `ARD_SERVER_IMAGE` | GHCR'daki imaj | Yerelde derlenen imaj için `ard-server:dev` |
| `ARD_LOCAL_PORT` | `8080` | Bu bilgisayardaki port |
| `ARD_LOCAL_BIND` | `127.0.0.1` | Portun dinlediği adres |

Adresler: bu bilgisayarda `http://127.0.0.1:8080`, Android emülatöründe `http://10.0.2.2:8080`.

Gerçek telefon için portu yerel ağa açmayın. Dizüstünde Tailscale Serve kullanın:
`tailscale serve --bg 8080`, adres `https://<dizüstü>.<tailnet>.ts.net`. İşiniz bitince
`tailscale serve reset`. Bu profilin veritabanı ayrıdır, cihazların yeniden eşleştirilmesi gerekir.

İmajı yerelde derlemek: `docker build -f apps/server/Dockerfile -t ard-server:dev .`

## 6. İnternete kapalı olduğunu doğrulama (NFR-05)

Beşi de sağlanmalıdır:

1. **Yayınlanan port yok.** `docker ps --filter name=ard --format '{{.Names}} {{.Ports}}'`
   çıktısında `0.0.0.0:` ya da `->` geçmez.
2. **Funnel kapalı.** `docker exec ix-ard-tailscale-1 tailscale serve status` adresin yanında
   `(tailnet only)` yazar. `(Funnel on)` yazmamalıdır.
3. **Tailnet dışından açılmıyor.** Telefonda Tailscale'i ve Wi-Fi'ı kapatıp
   `https://ard.<tailnet>.ts.net/health` adresini açın: bağlanmamalıdır.
4. **Yönlendirme yok.** Modem arayüzünde bu sunucu için port yönlendirme ya da UPnP kaydı bulunmaz.
5. **Dış tarama temiz.** Mobil veriye bağlı bir bilgisayardan (Tailscale kapalı) evin dış IP adresini
   tarayın: `nmap -Pn -p 443,5432,8080 <ev IP adresi>`. Hiçbiri `open` olmamalıdır.

## 7. Wake-on-LAN neden kapalı (FR-08)

Uyandırma paketi yerel ağa yayın (broadcast) olarak gider. Docker'ın köprü ağlarından çıkan yayınlar
yerel ağa ulaşmaz; `server` zaten internete ve yerel ağa kapalı bir ağdadır. Bu yüzden `WAKE_BROADCAST`
boştur ve uygulama düğme yerine nedenini gösterir (`wake_disabled`). Sunucu, Docker dışında ya da
`network_mode: host` ile çalıştırılırsa `WAKE_BROADCAST=192.168.1.255` gibi bir değerle özellik açılır;
ancak host ağı 8080 portunu yerel ağa da açacağından bu kurulumda önerilmez.
