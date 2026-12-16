-- Uygulamadaki "Sorgular" sayfası bu dosyadaki blokları okuyup canlı çalıştırır.
-- Her blok: "-- @sorgu <no> | <başlık>" satırıyla başlar, ardından "-- Amaç:" satırı gelir.
USE otel_rezervasyon;

-- @sorgu 1 | Müşteri bazında rezervasyon sayısı ve toplam konaklama bedeli
-- Amaç: İptal edilmemiş rezervasyonlar için müşterilerin oda bedelini (gece x oda türü fiyatı) toplamak; toplamı 3000 TL'yi aşanları listelemek.
SELECT CONCAT(m.isim, ' ', m.soyisim) AS musteri,
       COUNT(r.RezervasyonID) AS rezervasyon_sayisi,
       SUM(DATEDIFF(r.CikisTarihi, r.GirisTarihi) * t.OdatipiFiyat) AS konaklama_bedeli
FROM musteriler m
JOIN rezervasyonlar r ON r.MusteriID = m.musteri_id
JOIN odalar o ON o.oda_id = r.OdaID
JOIN odatipi t ON t.OdaTipiID = o.odaTipiID
WHERE r.RezervasyonDurum <> 'İptal'
GROUP BY m.musteri_id, m.isim, m.soyisim
HAVING SUM(DATEDIFF(r.CikisTarihi, r.GirisTarihi) * t.OdatipiFiyat) > 3000
ORDER BY konaklama_bedeli DESC;

-- @sorgu 2 | Oda türüne göre doluluk ve gelir
-- Amaç: Her oda türü için rezervasyon sayısını, toplam konaklanan geceyi ve geliri bulmak; en az bir rezervasyonu olan türleri göstermek.
SELECT t.OdatipiAdi AS oda_turu,
       COUNT(DISTINCT o.oda_id) AS rezerve_edilen_oda,
       COUNT(r.RezervasyonID) AS rezervasyon_sayisi,
       SUM(DATEDIFF(r.CikisTarihi, r.GirisTarihi)) AS toplam_gece,
       SUM(DATEDIFF(r.CikisTarihi, r.GirisTarihi) * t.OdatipiFiyat) AS gelir
FROM odatipi t
JOIN odalar o ON o.odaTipiID = t.OdaTipiID
JOIN rezervasyonlar r ON r.OdaID = o.oda_id
WHERE r.RezervasyonDurum <> 'İptal'
GROUP BY t.OdaTipiID, t.OdatipiAdi
HAVING COUNT(r.RezervasyonID) >= 1
ORDER BY gelir DESC;

-- @sorgu 3 | Ek hizmetlerin kullanım sayısı ve cirosu
-- Amaç: İptal edilmemiş rezervasyonlarda hangi hizmetin kaç kez seçildiğini ve getirdiği geliri göstermek; en az 2 kez seçilen hizmetleri listelemek.
SELECT h.HizmetAdi,
       COUNT(*) AS kullanim_sayisi,
       SUM(h.HizmetFiyati) AS toplam_gelir,
       MIN(r.GirisTarihi) AS ilk_kullanim,
       MAX(r.GirisTarihi) AS son_kullanim
FROM hizmetler h
JOIN rezervasyon_hizmetleri rh ON rh.HizmetID = h.hizmetID
JOIN rezervasyonlar r ON r.RezervasyonID = rh.RezervasyonID
WHERE r.RezervasyonDurum <> 'İptal'
GROUP BY h.hizmetID, h.HizmetAdi
HAVING COUNT(*) >= 2
ORDER BY toplam_gelir DESC;

-- @sorgu 4 | İl bazında müşteri sayısı ve tahsilat
-- Amaç: Müşterileri bulundukları ile göre gruplayıp rezervasyon ödemelerinin toplamını, ortalamasını ve en yüksek ödemesini hesaplamak; toplamı 5000 TL'yi aşan illeri göstermek.
SELECT m.il,
       COUNT(DISTINCT m.musteri_id) AS musteri_sayisi,
       COUNT(od.OdemeID) AS odeme_adedi,
       SUM(od.tutar) AS toplam_tahsilat,
       ROUND(AVG(od.tutar), 2) AS ortalama_odeme,
       MAX(od.tutar) AS en_yuksek_odeme
FROM musteriler m
JOIN rezervasyonlar r ON r.MusteriID = m.musteri_id
JOIN odemeler od ON od.RezervasyonID = r.RezervasyonID
GROUP BY m.il
HAVING SUM(od.tutar) > 5000
ORDER BY toplam_tahsilat DESC;

-- @sorgu 5 | Borcu kalan aktif rezervasyonlar
-- Amaç: Her aktif rezervasyonun toplam tutarını (oda + hizmetler) ve ödenen miktarı hesaplayıp ödemesi tamamlanmamış olanların kalan borcunu bulmak.
SELECT r.RezervasyonID,
       CONCAT(m.isim, ' ', m.soyisim) AS musteri,
       o.Oda_numarasi,
       DATEDIFF(r.CikisTarihi, r.GirisTarihi) * t.OdatipiFiyat
         + COALESCE((SELECT SUM(h.HizmetFiyati)
                     FROM rezervasyon_hizmetleri rh
                     JOIN hizmetler h ON h.hizmetID = rh.HizmetID
                     WHERE rh.RezervasyonID = r.RezervasyonID), 0) AS toplam_tutar,
       COALESCE(SUM(od.tutar), 0) AS odenen,
       DATEDIFF(r.CikisTarihi, r.GirisTarihi) * t.OdatipiFiyat
         + COALESCE((SELECT SUM(h.HizmetFiyati)
                     FROM rezervasyon_hizmetleri rh
                     JOIN hizmetler h ON h.hizmetID = rh.HizmetID
                     WHERE rh.RezervasyonID = r.RezervasyonID), 0)
         - COALESCE(SUM(od.tutar), 0) AS kalan_borc
FROM rezervasyonlar r
JOIN musteriler m ON m.musteri_id = r.MusteriID
JOIN odalar o ON o.oda_id = r.OdaID
JOIN odatipi t ON t.OdaTipiID = o.odaTipiID
LEFT JOIN odemeler od ON od.RezervasyonID = r.RezervasyonID
WHERE r.RezervasyonDurum = 'Aktif'
GROUP BY r.RezervasyonID, m.isim, m.soyisim, o.Oda_numarasi, r.GirisTarihi, r.CikisTarihi, t.OdatipiFiyat
HAVING kalan_borc > 0
ORDER BY kalan_borc DESC;
