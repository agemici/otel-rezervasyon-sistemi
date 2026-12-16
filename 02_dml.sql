-- ============================================================
-- Otel Rezervasyon Sistemi - Örnek veri (INSERT / UPDATE / DELETE)
-- Veriler tamamen temsilidir; gerçek kişilere ait değildir.
-- ============================================================
USE otel_rezervasyon;

INSERT INTO musteriler (isim, soyisim, Tc_kimlik, email, telefon_no, ulke, il, ilce, mahalle, kayit_tarihi) VALUES
 ('Deniz', 'Yılmaz', 90000000001, 'deniz@example.com', '00000000001', 'Türkiye', 'İstanbul', 'Kadıköy', 'Caferağa', '2026-11-01'),
 ('Ece',   'Kaya',   90000000002, 'ece@example.com',   '00000000002', 'Türkiye', 'Ankara',   'Çankaya', 'Kızılay',  '2026-11-02'),
 ('Can',   'Demir',  90000000003, 'can@example.com',   '00000000003', 'Türkiye', 'İstanbul', 'Kadıköy', 'Moda',     '2026-11-03'),
 ('Selin', 'Aydın',  90000000004, 'selin@example.com', '00000000004', 'Türkiye', 'İzmir',    'Konak',   'Alsancak', '2026-11-05'),
 ('Burak', 'Çelik',  90000000005, 'burak@example.com', '00000000005', 'Türkiye', 'Ankara',   'Çankaya', 'Bahçelievler', '2026-11-08'),
 ('Mina',  'Öz',     90000000006, 'mina@example.com',  '00000000006', 'Türkiye', 'İstanbul', 'Beşiktaş', 'Levent',  '2026-11-10');

INSERT INTO odatipi (OdatipiAdi, OdatipiFiyat) VALUES ('Standart', 1400), ('Aile', 2000), ('Suit', 3000);

INSERT INTO odalar (Oda_numarasi, odaTipiID, odaKapasitesi, odaDurum) VALUES
 ('101', 1, 2, 0), ('102', 1, 2, 0), ('201', 2, 4, 0), ('103', 1, 2, 0), ('202', 2, 4, 0), ('301', 3, 3, 0);

INSERT INTO hizmetler (HizmetAdi, HizmetFiyati) VALUES ('Kahvaltı', 250), ('Transfer', 600), ('Spa', 900), ('Akşam Yemeği', 450);

INSERT INTO personel (kullanici_adi, kullanici_soyadi, kullanici_rolu, personel_sifre) VALUES
 ('ayse', 'Acar', 'Resepsiyon', SHA2('otel123', 256)),
 ('mert', 'Eren', 'Yönetici',   SHA2('otel123', 256));

INSERT INTO kullanicilar (kullanici_adi, sifre) VALUES ('demo_yonetici', SHA2('demo123', 256)), ('demo_resepsiyon', SHA2('demo123', 256));

INSERT INTO rezervasyonlar (MusteriID, OdaID, GirisTarihi, CikisTarihi, RezervasyonDurum, OdemeDurumu) VALUES
 (1, 1, '2026-12-01', '2026-12-03', 'Aktif',      1),
 (1, 2, '2026-12-05', '2026-12-06', 'Aktif',      0),
 (2, 3, '2026-12-01', '2026-12-04', 'Aktif',      0),
 (3, 1, '2026-12-07', '2026-12-08', 'İptal',      0),
 (4, 3, '2026-12-10', '2026-12-13', 'Aktif',      1),
 (5, 6, '2026-12-15', '2026-12-17', 'Aktif',      0),
 (6, 4, '2026-12-02', '2026-12-05', 'Aktif',      1),
 (2, 2, '2026-12-20', '2026-12-22', 'Aktif',      0),
 (4, 1, '2026-12-12', '2026-12-14', 'Aktif',      0),
 (1, 5, '2026-11-20', '2026-11-22', 'Tamamlandı', 1);

INSERT INTO rezervasyon_hizmetleri (RezervasyonID, HizmetID) VALUES
 (1, 1), (1, 2), (2, 1), (3, 3), (5, 4), (5, 1), (6, 3), (7, 1), (9, 2), (10, 1);

INSERT INTO odemeler (RezervasyonID, tutar, odemeTarihi, odemeYontemi) VALUES
 (1, 2000, '2026-11-20', 'Kart'),
 (1, 1650, '2026-11-21', 'Havale / EFT'),
 (3, 3000, '2026-11-22', 'Nakit'),
 (5, 6700, '2026-12-01', 'Kart'),
 (7, 4450, '2026-11-28', 'Kart'),
 (10, 2000, '2026-11-15', 'Kart'),
 (10, 2250, '2026-11-22', 'Nakit'),
 (6, 2000, '2026-12-02', 'Havale / EFT'),
 (2, 500, '2026-12-03', 'Nakit');

INSERT INTO feedback (MusteriID, yorum, puan, gonderi_tarihi) VALUES
 (1, 'Karşılama özenliydi.', 5, '2026-11-23'),
 (1, 'İletişim hızlıydı.', 4, '2026-11-24'),
 (2, 'Bilgilendirme yeterliydi.', 4, '2026-11-25'),
 (6, 'Oda temizdi, konum çok iyi.', 5, '2026-11-26'),
 (4, 'Kahvaltı çeşitleri az.', 3, '2026-11-27');

INSERT INTO otel (personelID, OdaID, MusteriID, HizmetID) VALUES (1, 1, 1, 1), (1, 2, 1, 2), (2, 3, 2, 3);

-- ------------------------------------------------------------
-- UPDATE / DELETE örnekleri (WHERE koşullu)
-- ------------------------------------------------------------
-- 1) Standart oda fiyatı zam: 1400 -> 1500 (örnek veri tutarlı kalsın diye geri alınır)
UPDATE odatipi SET OdatipiFiyat = 1500 WHERE OdaTipiID = 1;
UPDATE odatipi SET OdatipiFiyat = 1400 WHERE OdaTipiID = 1;

-- 2) Müşteri telefon numarası güncelleme
UPDATE musteriler SET telefon_no = '05550000001' WHERE musteri_id = 1;

-- 3) Rezervasyon iptali
INSERT INTO rezervasyonlar (MusteriID, OdaID, GirisTarihi, CikisTarihi, RezervasyonDurum, OdemeDurumu)
VALUES (3, 6, '2026-12-25', '2026-12-26', 'Aktif', 0);
UPDATE rezervasyonlar SET RezervasyonDurum = 'İptal' WHERE RezervasyonID = 11;

-- 4) İptal edilmiş, ödemesi ve hizmeti olmayan rezervasyonu sil
DELETE FROM rezervasyonlar WHERE RezervasyonID = 11 AND RezervasyonDurum = 'İptal';

-- 5) Hatalı girilen geri bildirimi sil
INSERT INTO feedback (MusteriID, yorum, puan) VALUES (5, 'Deneme kaydı', 1);
DELETE FROM feedback WHERE yorum = 'Deneme kaydı' AND MusteriID = 5;

-- Sonraki otomatik numaralar düzgün devam etsin
ALTER TABLE rezervasyonlar AUTO_INCREMENT = 11;
ALTER TABLE feedback AUTO_INCREMENT = 6;
