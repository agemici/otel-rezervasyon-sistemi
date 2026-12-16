// SQL dosyalarını sırayla çalıştırarak veri tabanını kurar:  npm run kur
// (DB_HOST, DB_PORT, DB_USER, DB_PASS ortam değişkenleri db.js ile aynıdır)
const fs = require('fs');
const path = require('path');
const mysql = require('mysql2/promise');

const dosyalar = ['01_ddl.sql', '02_dml.sql', '04_view_procedure.sql'];

// "DELIMITER $$ ... DELIMITER ;" bloklarını destekleyen basit ayrıştırıcı
function ifadeler(metin) {
  const sonuc = [];
  let ayirici = ';';
  let tampon = '';
  for (const satir of metin.split(/\r?\n/)) {
    const t = satir.trim();
    if (/^DELIMITER\s+/i.test(t)) { ayirici = t.split(/\s+/)[1]; continue; }
    if (t.startsWith('--') || t === '') continue;
    tampon += satir + '\n';
    if (t.endsWith(ayirici)) {
      sonuc.push(tampon.trim().slice(0, -ayirici.length).trim());
      tampon = '';
    }
  }
  if (tampon.trim()) sonuc.push(tampon.trim());
  return sonuc.filter(Boolean);
}

(async () => {
  const baglanti = await mysql.createConnection({
    host: process.env.DB_HOST || '127.0.0.1',
    port: Number(process.env.DB_PORT || 3306),
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASS || '',
    charset: 'utf8mb4'
  });
  for (const d of dosyalar) {
    const metin = fs.readFileSync(path.join(__dirname, 'sql', d), 'utf8');
    const liste = ifadeler(metin);
    for (const s of liste) await baglanti.query(s);
    console.log(d + ' -> ' + liste.length + ' ifade çalıştırıldı');
  }
  await baglanti.end();
  console.log('Veri tabanı hazır: otel_rezervasyon');
})().catch(e => { console.error('HATA:', e.message); process.exit(1); });
