-- ============================================================
-- View, Saklı yordamlar (Stored Procedure)
-- ============================================================
USE otel_rezervasyon;

-- VIEW: rezervasyon özeti (oda bedeli + hizmetler + ödenen + kalan)
CREATE OR REPLACE VIEW vw_rezervasyon_ozet AS
SELECT r.RezervasyonID,
       CONCAT(m.isim, ' ', m.soyisim) AS musteri,
       o.Oda_numarasi,
       t.OdatipiAdi,
       r.GirisTarihi,
       r.CikisTarihi,
       DATEDIFF(r.CikisTarihi, r.GirisTarihi) AS gece,
       DATEDIFF(r.CikisTarihi, r.GirisTarihi) * t.OdatipiFiyat AS oda_bedeli,
       COALESCE(hz.hizmet_toplam, 0) AS hizmet_toplam,
       DATEDIFF(r.CikisTarihi, r.GirisTarihi) * t.OdatipiFiyat + COALESCE(hz.hizmet_toplam, 0) AS toplam_tutar,
       COALESCE(od.odenen, 0) AS odenen,
       DATEDIFF(r.CikisTarihi, r.GirisTarihi) * t.OdatipiFiyat + COALESCE(hz.hizmet_toplam, 0) - COALESCE(od.odenen, 0) AS kalan,
       r.RezervasyonDurum,
       r.OdemeDurumu
FROM rezervasyonlar r
JOIN musteriler m ON m.musteri_id = r.MusteriID
JOIN odalar o ON o.oda_id = r.OdaID
JOIN odatipi t ON t.OdaTipiID = o.odaTipiID
LEFT JOIN (SELECT rh.RezervasyonID, SUM(h.HizmetFiyati) AS hizmet_toplam
           FROM rezervasyon_hizmetleri rh JOIN hizmetler h ON h.hizmetID = rh.HizmetID
           GROUP BY rh.RezervasyonID) hz ON hz.RezervasyonID = r.RezervasyonID
LEFT JOIN (SELECT RezervasyonID, SUM(tutar) AS odenen FROM odemeler GROUP BY RezervasyonID) od
       ON od.RezervasyonID = r.RezervasyonID;

DELIMITER $$

-- SAKLI YORDAM 1: tarih çakışmasını kontrol ederek rezervasyon oluşturur
CREATE PROCEDURE sp_rezervasyon_olustur(
    IN  p_musteri INT, IN p_oda INT, IN p_giris DATE, IN p_cikis DATE,
    OUT p_id INT)
BEGIN
    IF p_cikis <= p_giris THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Çıkış tarihi giriş tarihinden sonra olmalıdır.';
    END IF;
    IF EXISTS (SELECT 1 FROM rezervasyonlar
               WHERE OdaID = p_oda AND RezervasyonDurum = 'Aktif'
                 AND p_giris < CikisTarihi AND p_cikis > GirisTarihi) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Seçilen oda bu tarih aralığında dolu.';
    END IF;
    INSERT INTO rezervasyonlar (MusteriID, OdaID, GirisTarihi, CikisTarihi)
    VALUES (p_musteri, p_oda, p_giris, p_cikis);
    SET p_id = LAST_INSERT_ID();
END$$

-- SAKLI YORDAM 2: ödeme ekler; toplam ödeme borca ulaşırsa OdemeDurumu = 1 yapar
CREATE PROCEDURE sp_odeme_ekle(
    IN p_rezervasyon INT, IN p_tutar INT, IN p_yontem VARCHAR(50))
BEGIN
    DECLARE v_toplam INT DEFAULT 0;
    DECLARE v_odenen INT DEFAULT 0;
    IF NOT EXISTS (SELECT 1 FROM rezervasyonlar WHERE RezervasyonID = p_rezervasyon) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Rezervasyon bulunamadı.';
    END IF;
    SELECT toplam_tutar, odenen INTO v_toplam, v_odenen
    FROM vw_rezervasyon_ozet WHERE RezervasyonID = p_rezervasyon;
    IF p_tutar <= 0 OR v_odenen + p_tutar > v_toplam THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ödeme tutarı geçersiz veya kalan borcu aşıyor.';
    END IF;
    INSERT INTO odemeler (RezervasyonID, tutar, odemeYontemi) VALUES (p_rezervasyon, p_tutar, p_yontem);
    SET v_odenen = v_odenen + p_tutar;
    UPDATE rezervasyonlar SET OdemeDurumu = IF(v_odenen >= v_toplam, 1, 0)
    WHERE RezervasyonID = p_rezervasyon;
END$$

DELIMITER ;
