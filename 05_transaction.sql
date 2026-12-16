-- ============================================================
-- TRANSACTION örneği: rezervasyon + hizmet + ilk ödeme tek işlem olarak
-- ============================================================
USE otel_rezervasyon;

-- Başarılı senaryo: üç adım birlikte COMMIT edilir
START TRANSACTION;
  CALL sp_rezervasyon_olustur(5, 2, '2026-12-27', '2026-12-29', @yeni_id);
  INSERT INTO rezervasyon_hizmetleri (RezervasyonID, HizmetID) VALUES (@yeni_id, 1);
  CALL sp_odeme_ekle(@yeni_id, 1000, 'Kart');
COMMIT;

-- Başarısız senaryo: oda dolu olduğu için yordam hata verir; yapılan işlemler geri alınır
START TRANSACTION;
  INSERT INTO feedback (MusteriID, yorum, puan) VALUES (5, 'Geri alınacak kayıt', 5);
  CALL sp_rezervasyon_olustur(5, 1, '2026-12-01', '2026-12-02', @yeni_id);  -- HATA: oda dolu
ROLLBACK;
