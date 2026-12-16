const $ = s => document.querySelector(s);
const TL = n => Number(n).toLocaleString('tr-TR', { minimumFractionDigits: 0, maximumFractionDigits: 2 }) + ' TL';
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

async function api(url, yontem = 'GET', govde) {
  const r = await fetch(url, { method: yontem, headers: { 'Content-Type': 'application/json' }, body: govde ? JSON.stringify(govde) : undefined });
  const j = await r.json().catch(() => ({}));
  if (!r.ok) throw new Error(j.hata || 'İşlem başarısız');
  return j;
}
let mesajZamani;
function bildir(metin, hata = false) {
  const m = $('#mesaj');
  m.textContent = metin; m.className = 'mesaj ' + (hata ? 'err' : 'ok'); m.hidden = false;
  clearTimeout(mesajZamani); mesajZamani = setTimeout(() => m.hidden = true, 5000);
}
function tablo(sutunlar, satirlar, sayisal = []) {
  const bas = sutunlar.map(s => `<th class="${sayisal.includes(s.ad) ? 'sayi' : ''}">${esc(s.baslik || s.ad)}</th>`).join('');
  const govde = satirlar.map(r => '<tr>' + sutunlar.map(s => {
    const v = s.goster ? s.goster(r) : esc(r[s.ad]);
    return `<td class="${sayisal.includes(s.ad) ? 'sayi' : ''}">${v}</td>`;
  }).join('') + '</tr>').join('');
  return `<table><thead><tr>${bas}</tr></thead><tbody>${govde || '<tr><td colspan="99">Kayıt yok</td></tr>'}</tbody></table>`;
}

let odalar = [], hizmetler = [], musteriler = [];

// ---------- giriş / çıkış ----------
async function baslat() {
  try {
    const ben = await api('/api/ben');
    uygulamayiAc(ben);
  } catch { $('#girisEkrani').hidden = false; $('#uygulama').hidden = true; }
}
function uygulamayiAc(k) {
  $('#girisEkrani').hidden = true; $('#uygulama').hidden = false;
  $('#kullaniciAdi').textContent = `${k.kullanici_adi} (${k.kullanici_rolu})`;
  sayfaGoster(new URLSearchParams(location.search).get('sayfa') || 'panel');
}
$('#girisForm').addEventListener('submit', async e => {
  e.preventDefault();
  try {
    const k = await api('/api/giris', 'POST', { kullanici: $('#gKullanici').value, sifre: $('#gSifre').value });
    uygulamayiAc(k);
  } catch (err) { $('#girisHata').textContent = err.message; }
});
$('#cikis').addEventListener('click', async () => { await api('/api/cikis', 'POST'); location.reload(); });

// ---------- menü ----------
const yukleyici = { panel: panelYukle, rezervasyonlar: rezervasyonlariYukle, yeniRez: yeniRezHazirla, musteriler: musterileriYukle, geriBildirim: geriBildirimYukle, sorgular: sorgulariYukle };
document.querySelectorAll('#menu button').forEach(b => b.addEventListener('click', () => sayfaGoster(b.dataset.sayfa)));
function sayfaGoster(ad) {
  document.querySelectorAll('.sayfa').forEach(s => s.hidden = s.id !== ad);
  document.querySelectorAll('#menu button').forEach(b => b.classList.toggle('aktif', b.dataset.sayfa === ad));
  yukleyici[ad]().catch(e => bildir(e.message, true));
}

// ---------- panel ----------
async function panelYukle() {
  const o = await api('/api/ozet');
  $('#kartlar').innerHTML = [
    ['Müşteri', o.musteri, ''], ['Oda', o.oda, ''], ['Aktif rezervasyon', o.aktif_rezervasyon, ''],
    ['Toplam tahsilat', TL(o.toplam_tahsilat), 'iyi'], ['Bekleyen alacak', TL(o.toplam_alacak), 'uyari'], ['Ortalama puan', o.ortalama_puan + ' / 5', '']
  ].map(([e, d, c]) => `<div class="kpi ${c}"><div class="deger">${d}</div><div class="etiket">${e}</div></div>`).join('');
  const g = await api('/api/gorunum');
  $('#gorunumTablo').innerHTML = tablo([
    { ad: 'RezervasyonID', baslik: 'No' }, { ad: 'musteri', baslik: 'Müşteri' }, { ad: 'Oda_numarasi', baslik: 'Oda' }, { ad: 'gece', baslik: 'Gece' },
    { ad: 'toplam_tutar', baslik: 'Toplam', goster: r => TL(r.toplam_tutar) }, { ad: 'odenen', baslik: 'Ödenen', goster: r => TL(r.odenen) },
    { ad: 'kalan', baslik: 'Kalan', goster: r => TL(r.kalan) }
  ], g, ['gece', 'toplam_tutar', 'odenen', 'kalan']);
}

// ---------- rezervasyonlar ----------
async function rezervasyonlariYukle() {
  const r = await api('/api/rezervasyonlar');
  const durum = d => `<span class="rozet ${d === 'Aktif' ? 'aktif' : d === 'İptal' ? 'iptal' : 'tamam'}">${esc(d)}</span>`;
  $('#rezTablo').innerHTML = tablo([
    { ad: 'RezervasyonID', baslik: 'No' }, { ad: 'musteri', baslik: 'Müşteri' }, { ad: 'Oda_numarasi', baslik: 'Oda' }, { ad: 'OdatipiAdi', baslik: 'Tür' },
    { ad: 'GirisTarihi', baslik: 'Giriş' }, { ad: 'CikisTarihi', baslik: 'Çıkış' },
    { ad: 'toplam_tutar', baslik: 'Toplam', goster: x => TL(x.toplam_tutar) },
    { ad: 'odenen', baslik: 'Ödenen', goster: x => TL(x.odenen) },
    { ad: 'RezervasyonDurum', baslik: 'Durum', goster: x => durum(x.RezervasyonDurum) },
    { ad: 'OdemeDurumu', baslik: 'Ödeme', goster: x => x.OdemeDurumu ? '<span class="rozet odendi">Ödendi</span>' : '<span class="rozet bekliyor">Bekliyor</span>' },
    { ad: 'islem', baslik: 'İşlem', goster: x => x.RezervasyonDurum === 'Aktif'
      ? `${x.OdemeDurumu ? '' : `<button class="tamam" onclick="odemeAc(${x.RezervasyonID}, ${x.kalan})">Ödeme Yap</button> `}<button class="tehlike" onclick="iptalEt(${x.RezervasyonID})">İptal Et</button>` : '' }
  ], r, ['toplam_tutar', 'odenen']);
}
async function iptalEt(id) {
  if (!confirm(`${id} numaralı rezervasyon iptal edilsin mi?`)) return;
  try { const r = await api(`/api/rezervasyonlar/${id}/iptal`, 'POST'); bildir(r.mesaj); rezervasyonlariYukle(); } catch (e) { bildir(e.message, true); }
}
function odemeAc(id, kalan) {
  $('#oRez').value = '#' + id; $('#oRez').dataset.id = id; $('#oTutar').value = kalan; $('#odemeModal').hidden = false;
}
$('#odemeKapat').addEventListener('click', () => $('#odemeModal').hidden = true);
$('#odemeForm').addEventListener('submit', async e => {
  e.preventDefault();
  try {
    const r = await api(`/api/rezervasyonlar/${$('#oRez').dataset.id}/odeme`, 'POST', { tutar: $('#oTutar').value, yontem: $('#oYontem').value });
    $('#odemeModal').hidden = true; bildir(r.mesaj); rezervasyonlariYukle();
  } catch (err) { bildir(err.message, true); }
});

// ---------- yeni rezervasyon ----------
async function yeniRezHazirla() {
  [musteriler, odalar, hizmetler] = await Promise.all([api('/api/musteriler'), api('/api/odalar'), api('/api/hizmetler')]);
  $('#rMusteri').innerHTML = '<option value="">Müşteri seçin</option>' + musteriler.map(m => `<option value="${m.musteri_id}">${esc(m.isim)} ${esc(m.soyisim)}</option>`).join('');
  $('#rOda').innerHTML = '<option value="">Oda seçin</option>' + odalar.map(o => `<option value="${o.oda_id}">${esc(o.Oda_numarasi)} - ${esc(o.OdatipiAdi)} (${o.odaKapasitesi} kişi) - ${TL(o.OdatipiFiyat)}/gece</option>`).join('');
  $('#rHizmetler').innerHTML = hizmetler.map(h => `<label><input type="checkbox" value="${h.hizmetID}"> ${esc(h.HizmetAdi)} (${TL(h.HizmetFiyati)})</label>`).join('');
  toplamHesapla();
}
function toplamHesapla() {
  const o = odalar.find(x => x.oda_id == $('#rOda').value);
  const g = new Date($('#rGiris').value), c = new Date($('#rCikis').value);
  const gece = (g && c && c > g) ? Math.round((c - g) / 86400000) : 0;
  const hz = [...document.querySelectorAll('#rHizmetler input:checked')].reduce((t, i) => t + Number(hizmetler.find(h => h.hizmetID == i.value).HizmetFiyati), 0);
  $('#rToplam').textContent = o && gece ? `${gece} gece × ${TL(o.OdatipiFiyat)} + hizmetler ${TL(hz)} = Tahmini toplam ${TL(gece * o.OdatipiFiyat + hz)}` : 'Oda ve tarihleri seçin.';
}
['#rOda', '#rGiris', '#rCikis'].forEach(s => $(s).addEventListener('change', toplamHesapla));
$('#rHizmetler').addEventListener('change', toplamHesapla);
$('#rezForm').addEventListener('submit', async e => {
  e.preventDefault();
  try {
    const r = await api('/api/rezervasyonlar', 'POST', {
      musteri: $('#rMusteri').value, oda: $('#rOda').value, giris: $('#rGiris').value, cikis: $('#rCikis').value,
      hizmetler: [...document.querySelectorAll('#rHizmetler input:checked')].map(i => i.value)
    });
    bildir(`${r.mesaj} (No: ${r.RezervasyonID})`); $('#rezForm').reset(); toplamHesapla();
  } catch (err) { bildir(err.message, true); }
});
$('#musteriEkleAc').addEventListener('click', () => $('#musteriModal').hidden = false);
$('#musteriKapat').addEventListener('click', () => $('#musteriModal').hidden = true);
$('#musteriForm').addEventListener('submit', async e => {
  e.preventDefault();
  try {
    const veri = Object.fromEntries(new FormData(e.target));
    const r = await api('/api/musteriler', 'POST', veri);
    $('#musteriModal').hidden = true; e.target.reset(); await yeniRezHazirla(); $('#rMusteri').value = r.musteri_id;
    bildir('Müşteri kaydedildi.');
  } catch (err) { bildir(err.message, true); }
});

// ---------- müşteriler ----------
async function musterileriYukle() {
  const m = await api('/api/musteriler');
  $('#musteriTablo').innerHTML = tablo([
    { ad: 'musteri_id', baslik: 'No' }, { ad: 'isim', baslik: 'İsim' }, { ad: 'soyisim', baslik: 'Soyisim' }, { ad: 'Tc_kimlik', baslik: 'TC Kimlik' },
    { ad: 'email', baslik: 'E-posta' }, { ad: 'telefon_no', baslik: 'Telefon' }, { ad: 'il', baslik: 'İl' }, { ad: 'ilce', baslik: 'İlçe' }, { ad: 'kayit_tarihi', baslik: 'Kayıt' }
  ], m);
}

// ---------- geri bildirim ----------
async function geriBildirimYukle() {
  const m = await api('/api/musteriler');
  $('#fMusteri').innerHTML = m.map(x => `<option value="${x.musteri_id}">${esc(x.isim)} ${esc(x.soyisim)}</option>`).join('');
  const f = await api('/api/feedback');
  $('#fbTablo').innerHTML = tablo([
    { ad: 'FeedbackID', baslik: '#' }, { ad: 'musteri', baslik: 'Müşteri' }, { ad: 'yorum', baslik: 'Yorum' }, { ad: 'puan', baslik: 'Puan', goster: r => '★'.repeat(r.puan) + '☆'.repeat(5 - r.puan) },
    { ad: 'gonderi_tarihi', baslik: 'Tarih' }, { ad: 'islem', baslik: 'İşlem', goster: r => `<button class="tehlike" onclick="fbSil(${r.FeedbackID})">Sil</button>` }
  ], f);
}
$('#fbForm').addEventListener('submit', async e => {
  e.preventDefault();
  try { const r = await api('/api/feedback', 'POST', { musteri: $('#fMusteri').value, yorum: $('#fYorum').value, puan: $('#fPuan').value }); bildir(r.mesaj); $('#fYorum').value = ''; geriBildirimYukle(); }
  catch (err) { bildir(err.message, true); }
});
async function fbSil(id) {
  if (!confirm('Bu yorum silinsin mi?')) return;
  try { const r = await api('/api/feedback/' + id, 'DELETE'); bildir(r.mesaj); geriBildirimYukle(); } catch (e) { bildir(e.message, true); }
}

// ---------- sorgular ----------
async function sorgulariYukle() {
  const s = await api('/api/sorgular');
  $('#sorguListe').innerHTML = s.map(q => `
    <div class="sorgu" id="sorgu${q.no}">
      <h3>Sorgu ${q.no} – ${esc(q.baslik)}</h3>
      <p class="alt"><b>Amaç:</b> ${esc(q.amac)}</p>
      <pre>${esc(q.sql)};</pre>
      <p><b>Çıktı (${q.satirlar.length} satır):</b></p>
      ${tablo(q.sutunlar.map(c => ({ ad: c })), q.satirlar)}
    </div>`).join('');
}

baslat();
