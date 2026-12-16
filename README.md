# Otel Rezervasyon Sistemi

BLM3001 Veritabanı Yönetim Sistemleri dersi proje çalışması — Ahmet Gemici (170423041)

Müşteri, oda, rezervasyon, ek hizmet, ödeme ve geri bildirim kayıtlarını MariaDB/MySQL veri tabanında yöneten web uygulaması.
Veri erişimi tamamen SQL sorgularıyla (mysql2) yapılır; ORM kullanılmaz.

## Klasörler

| Yol | İçerik |
|---|---|
| `sql/01_ddl.sql` | Veri tabanı ve 11 tablonun CREATE / ALTER komutları |
| `sql/02_dml.sql` | Örnek veriler, UPDATE ve DELETE örnekleri |
| `sql/03_sorgular.sql` | JOIN + GROUP BY + HAVING içeren 5 rapor sorgusu |
| `sql/04_view_procedure.sql` | `vw_rezervasyon_ozet` view'ı, `sp_rezervasyon_olustur` ve `sp_odeme_ekle` saklı yordamları |
| `sql/05_transaction.sql` | COMMIT / ROLLBACK örnekleri |
| `server.js`, `db.js`, `kur.js` | Express sunucusu, veri tabanı bağlantısı, kurulum betiği |
| `public/` | Web arayüzü (HTML, CSS, JavaScript) |
| `docs/` | ER diyagramı ve final raporu |
| `ekran/` | Ekran görüntüleri |

## Kurulum

Gereksinimler: Node.js 18+ ve çalışan bir MariaDB / MySQL sunucusu.

```
npm install
npm run kur      # veri tabanını oluşturur ve örnek verileri yükler (mevcut otel_rezervasyon silinir)
npm start        # http://localhost:3000
```

Bağlantı ayarları ortam değişkenleriyle verilir (varsayılanlar parantez içinde):
`DB_HOST` (127.0.0.1), `DB_PORT` (3306), `DB_USER` (root), `DB_PASS` (boş), `DB_NAME` (otel_rezervasyon), `PORT` (3000).

Örnek: `set DB_PASS=sifreniz` ardından `npm run kur` ve `npm start`.

## Demo giriş

Kullanıcı adı `ayse` (Resepsiyon) veya `mert` (Yönetici), şifre `otel123`.
Şifreler veri tabanında SHA-256 özeti olarak saklanır. Bu hesaplar yalnızca demo içindir.
