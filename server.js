const express = require('express');
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const { pool, ayar } = require('./db');

const app = express();
app.use(express.json());
app.use(express.static(path.join(__dirname, 'public')));

// ---------- basit oturum (bellekte) ----------
const oturumlar = new Map();
function oturumAl(req) {
  const c = (req.headers.cookie || '').split(';').map(s => s.trim()).find(s => s.startsWith('sid='));
  return c ? oturumlar.get(c.slice(4)) : null;
}
function giris(req, res, next) {
  const o = oturumAl(req);
  if (!o) return res.status(401).json({ hata: 'Giriş yapmanız gerekiyor.' });
  req.kullanici = o;
  next();
}
const sar = fn => (req, res) => fn(req, res).catch(e => {
  res.status(400).json({ hata: e.sqlMessage || e.message });
});

// ---------- kimlik doğrulama (personel tablosu) ----------
app.post('/api/giris', sar(async (req, res) => {
  const { kullanici, sifre } = req.body;
  const [r] = await pool.query(
    'SELECT personelID, kullanici_adi, kullanici_soyadi, kullanici_rolu FROM personel WHERE kullanici_adi = ? AND personel_sifre = SHA2(?, 256)',
    [kullanici, sifre]);
  if (!r.length) return res.status(401).json({ hata: 'Kullanıcı adı veya şifre hatalı.' });
  const sid = crypto.randomBytes(16).toString('hex');
  oturumlar.set(sid, r[0]);
  res.setHeader('Set-Cookie', `sid=${sid}; HttpOnly; Path=/; SameSite=Lax`);
  res.json(r[0]);
}));
app.post('/api/cikis', (req, res) => {
  const c = (req.headers.cookie || '').split(';').map(s => s.trim()).find(s => s.startsWith('sid='));
  if (c) oturumlar.delete(c.slice(4));
  res.setHeader('Set-Cookie', 'sid=; Max-Age=0; Path=/');
  res.json({ tamam: true });
});
app.get('/api/ben', giris, (req, res) => res.json(req.kullanici));

// ---------- panel özeti ----------
app.get('/api/ozet', giris, sar(async (req, res) => {
  const [[s]] = await pool.query(`
    SELECT (SELECT COUNT(*) FROM musteriler) AS musteri,
           (SELECT COUNT(*) FROM odalar) AS oda,
           (SELECT COUNT(*) FROM rezervasyonlar WHERE RezervasyonDurum = 'Aktif') AS aktif_rezervasyon,
           (SELECT COALESCE(SUM(tutar), 0) FROM odemeler) AS toplam_tahsilat,
           (SELECT COALESCE(SUM(kalan), 0) FROM vw_rezervasyon_ozet WHERE RezervasyonDurum = 'Aktif') AS toplam_alacak,
           (SELECT ROUND(AVG(puan), 2) FROM feedback) AS ortalama_puan`);
  res.json(s);
}));

// ---------- müşteriler ----------
app.get('/api/musteriler', giris, sar(async (req, res) => {
  const [r] = await pool.query(
    'SELECT musteri_id, isim, soyisim, Tc_kimlik, email, telefon_no, il, ilce, kayit_tarihi FROM musteriler ORDER BY musteri_id');
  res.json(r);
}));
app.post('/api/musteriler', giris, sar(async (req, res) => {
  const m = req.body;
  const [r] = await pool.query(
    `INSERT INTO musteriler (isim, soyisim, Tc_kimlik, email, telefon_no, ulke, il, ilce, mahalle)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [m.isim, m.soyisim, m.Tc_kimlik, m.email || null, m.telefon_no || null, m.ulke || 'Türkiye', m.il || null, m.ilce || null, m.mahalle || null]);
  res.json({ musteri_id: r.insertId });
}));

// ---------- odalar ----------
app.get('/api/odalar', giris, sar(async (req, res) => {
  const [r] = await pool.query(
    `SELECT o.oda_id, o.Oda_numarasi, t.OdatipiAdi, t.OdatipiFiyat, o.odaKapasitesi
     FROM odalar o JOIN odatipi t ON t.OdaTipiID = o.odaTipiID ORDER BY o.Oda_numarasi`);
  res.json(r);
}));
app.get('/api/hizmetler', giris, sar(async (req, res) => {
  const [r] = await pool.query('SELECT hizmetID, HizmetAdi, HizmetFiyati FROM hizmetler ORDER BY hizmetID');
  res.json(r);
}));

// ---------- rezervasyonlar ----------
app.get('/api/rezervasyonlar', giris, sar(async (req, res) => {
  const [r] = await pool.query('SELECT * FROM vw_rezervasyon_ozet ORDER BY RezervasyonID DESC');
  res.json(r);
}));

// Transaction: rezervasyon + seçilen hizmetler birlikte kaydedilir, hata olursa geri alınır
app.post('/api/rezervasyonlar', giris, async (req, res) => {
  const { musteri, oda, giris: g, cikis, hizmetler = [] } = req.body;
  const bag = await pool.getConnection();
  try {
    await bag.beginTransaction();
    await bag.query('CALL sp_rezervasyon_olustur(?, ?, ?, ?, @yeni)', [musteri, oda, g, cikis]);
    const [[{ yeni }]] = await bag.query('SELECT @yeni AS yeni');
    for (const h of hizmetler) {
      await bag.query('INSERT INTO rezervasyon_hizmetleri (RezervasyonID, HizmetID) VALUES (?, ?)', [yeni, h]);
    }
    await bag.commit();
    res.json({ RezervasyonID: yeni, mesaj: 'Rezervasyon başarıyla oluşturuldu.' });
  } catch (e) {
    await bag.rollback();
    res.status(400).json({ hata: e.sqlMessage || e.message });
  } finally {
    bag.release();
  }
});

app.post('/api/rezervasyonlar/:id/iptal', giris, sar(async (req, res) => {
  const [r] = await pool.query(
    "UPDATE rezervasyonlar SET RezervasyonDurum = 'İptal' WHERE RezervasyonID = ? AND RezervasyonDurum = 'Aktif'", [req.params.id]);
  if (!r.affectedRows) throw new Error('Yalnızca aktif rezervasyonlar iptal edilebilir.');
  res.json({ mesaj: 'Rezervasyon iptal edildi.' });
}));

app.post('/api/rezervasyonlar/:id/odeme', giris, sar(async (req, res) => {
  await pool.query('CALL sp_odeme_ekle(?, ?, ?)', [req.params.id, Number(req.body.tutar), req.body.yontem]);
  res.json({ mesaj: 'Ödeme alındı ve rezervasyon durumu güncellendi.' });
}));

// ---------- geri bildirim ----------
app.get('/api/feedback', giris, sar(async (req, res) => {
  const [r] = await pool.query(
    `SELECT f.FeedbackID, CONCAT(m.isim, ' ', m.soyisim) AS musteri, f.yorum, f.puan, f.gonderi_tarihi
     FROM feedback f JOIN musteriler m ON m.musteri_id = f.MusteriID ORDER BY f.FeedbackID DESC`);
  res.json(r);
}));
app.post('/api/feedback', giris, sar(async (req, res) => {
  await pool.query('INSERT INTO feedback (MusteriID, yorum, puan) VALUES (?, ?, ?)',
    [req.body.musteri, req.body.yorum, req.body.puan]);
  res.json({ mesaj: 'Geri bildirim eklendi.' });
}));
app.delete('/api/feedback/:id', giris, sar(async (req, res) => {
  await pool.query('DELETE FROM feedback WHERE FeedbackID = ?', [req.params.id]);
  res.json({ mesaj: 'Geri bildirim silindi.' });
}));

// ---------- 03_sorgular.sql dosyasındaki sorguları canlı çalıştır ----------
function sorguListesi() {
  const metin = fs.readFileSync(path.join(__dirname, 'sql', '03_sorgular.sql'), 'utf8');
  return metin.split(/^-- @sorgu /m).slice(1).map(blok => {
    const satirlar = blok.split(/\r?\n/);
    const [no, baslik] = satirlar[0].split('|').map(s => s.trim());
    const amac = (satirlar.find(s => s.startsWith('-- Amaç:')) || '').replace('-- Amaç:', '').trim();
    const sql = satirlar.slice(1).filter(s => !s.startsWith('--')).join('\n').trim().replace(/;$/, '');
    return { no: Number(no), baslik, amac, sql };
  });
}
app.get('/api/sorgular', giris, sar(async (req, res) => {
  const sonuc = [];
  for (const s of sorguListesi()) {
    const [satirlar, alanlar] = await pool.query(s.sql);
    sonuc.push({ ...s, sutunlar: alanlar.map(a => a.name), satirlar });
  }
  res.json(sonuc);
}));

app.get('/api/gorunum', giris, sar(async (req, res) => {
  const [r] = await pool.query('SELECT RezervasyonID, musteri, Oda_numarasi, gece, toplam_tutar, odenen, kalan FROM vw_rezervasyon_ozet ORDER BY RezervasyonID');
  res.json(r);
}));

const PORT = Number(process.env.PORT || 3000);
app.listen(PORT, () => {
  console.log(`Otel Rezervasyon Sistemi: http://localhost:${PORT}  (veri tabanı ${ayar.host}:${ayar.port}/${ayar.database})`);
});
