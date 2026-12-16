-- ============================================================
-- Otel Rezervasyon Sistemi - DDL (MariaDB / MySQL)
-- BLM3001 Veritabanı Yönetim Sistemleri - Proje
-- ============================================================
DROP DATABASE IF EXISTS otel_rezervasyon;
CREATE DATABASE otel_rezervasyon CHARACTER SET utf8mb4 COLLATE utf8mb4_turkish_ci;
USE otel_rezervasyon;

-- 1) Müşteriler
CREATE TABLE musteriler (
    musteri_id   INT          NOT NULL AUTO_INCREMENT,
    isim         VARCHAR(50)  NOT NULL,
    soyisim      VARCHAR(50)  NOT NULL,
    Tc_kimlik    BIGINT       NOT NULL,
    email        VARCHAR(100) NULL,
    telefon_no   VARCHAR(15)  NULL,
    ulke         VARCHAR(50)  NULL,
    il           VARCHAR(50)  NULL,
    ilce         VARCHAR(50)  NULL,
    mahalle      VARCHAR(50)  NULL,
    kayit_tarihi DATE         NULL DEFAULT (CURRENT_DATE),
    CONSTRAINT PK_musteriler PRIMARY KEY (musteri_id),
    CONSTRAINT UQ_musteriler_Tc UNIQUE (Tc_kimlik)
) ENGINE=InnoDB;

-- 2) Oda türleri
CREATE TABLE odatipi (
    OdaTipiID    INT         NOT NULL AUTO_INCREMENT,
    OdatipiAdi   VARCHAR(50) NOT NULL,
    OdatipiFiyat BIGINT      NOT NULL,
    CONSTRAINT PK_odatipi PRIMARY KEY (OdaTipiID),
    CONSTRAINT CK_odatipi_fiyat CHECK (OdatipiFiyat > 0)
) ENGINE=InnoDB;

-- 3) Odalar
CREATE TABLE odalar (
    oda_id        INT         NOT NULL AUTO_INCREMENT,
    Oda_numarasi  VARCHAR(10) NOT NULL,
    odaTipiID     INT         NOT NULL,
    odaKapasitesi INT         NOT NULL,
    odaDurum      TINYINT(1)  NULL DEFAULT 0,
    CONSTRAINT PK_odalar PRIMARY KEY (oda_id),
    CONSTRAINT FK_odalar_odatipi FOREIGN KEY (odaTipiID) REFERENCES odatipi (OdaTipiID),
    CONSTRAINT CK_odalar_kapasite CHECK (odaKapasitesi > 0)
) ENGINE=InnoDB;

-- 4) Hizmetler
CREATE TABLE hizmetler (
    hizmetID     INT          NOT NULL AUTO_INCREMENT,
    HizmetAdi    VARCHAR(100) NOT NULL,
    HizmetFiyati INT          NOT NULL,
    CONSTRAINT PK_hizmetler PRIMARY KEY (hizmetID),
    CONSTRAINT CK_hizmetler_fiyat CHECK (HizmetFiyati >= 0)
) ENGINE=InnoDB;

-- 5) Personel
CREATE TABLE personel (
    personelID       INT          NOT NULL AUTO_INCREMENT,
    kullanici_adi    VARCHAR(50)  NOT NULL,
    kullanici_soyadi VARCHAR(50)  NULL,
    kullanici_rolu   VARCHAR(50)  NULL,
    personel_sifre   VARCHAR(100) NOT NULL,
    CONSTRAINT PK_personel PRIMARY KEY (personelID),
    CONSTRAINT UQ_personel_kullanici UNIQUE (kullanici_adi)
) ENGINE=InnoDB;

-- 6) Genel kullanıcı hesapları
CREATE TABLE kullanicilar (
    id            INT          NOT NULL AUTO_INCREMENT,
    kullanici_adi VARCHAR(255) NOT NULL,
    sifre         VARCHAR(255) NOT NULL,
    CONSTRAINT PK_kullanicilar PRIMARY KEY (id)
) ENGINE=InnoDB;

-- 7) Rezervasyonlar
CREATE TABLE rezervasyonlar (
    RezervasyonID    INT         NOT NULL AUTO_INCREMENT,
    MusteriID        INT         NOT NULL,
    OdaID            INT         NOT NULL,
    GirisTarihi      DATE        NOT NULL,
    CikisTarihi      DATE        NOT NULL,
    RezervasyonDurum VARCHAR(50) NOT NULL DEFAULT 'Aktif',
    OdemeDurumu      TINYINT     NOT NULL DEFAULT 0,
    CONSTRAINT PK_rezervasyonlar PRIMARY KEY (RezervasyonID),
    CONSTRAINT FK_rezervasyonlar_musteriler FOREIGN KEY (MusteriID) REFERENCES musteriler (musteri_id),
    CONSTRAINT FK_rezervasyonlar_odalar FOREIGN KEY (OdaID) REFERENCES odalar (oda_id),
    CONSTRAINT CK_rez_tarih CHECK (CikisTarihi > GirisTarihi),
    CONSTRAINT CK_rez_durum CHECK (RezervasyonDurum IN ('Aktif', 'İptal', 'Tamamlandı')),
    CONSTRAINT CK_rez_odeme CHECK (OdemeDurumu IN (0, 1))
) ENGINE=InnoDB;

-- 8) Rezervasyon - hizmet (N:M ara tablo)
CREATE TABLE rezervasyon_hizmetleri (
    Rezervasyon_HizmetID INT NOT NULL AUTO_INCREMENT,
    RezervasyonID        INT NOT NULL,
    HizmetID             INT NOT NULL,
    CONSTRAINT PK_rezervasyon_hizmetleri PRIMARY KEY (Rezervasyon_HizmetID),
    CONSTRAINT FK_rezhiz_rezervasyonlar FOREIGN KEY (RezervasyonID) REFERENCES rezervasyonlar (RezervasyonID) ON DELETE CASCADE,
    CONSTRAINT FK_rezhiz_hizmetler FOREIGN KEY (HizmetID) REFERENCES hizmetler (hizmetID),
    CONSTRAINT UQ_rezhiz_cift UNIQUE (RezervasyonID, HizmetID)
) ENGINE=InnoDB;

-- 9) Ödemeler
CREATE TABLE odemeler (
    OdemeID       INT         NOT NULL AUTO_INCREMENT,
    RezervasyonID INT         NOT NULL,
    tutar         INT         NOT NULL,
    odemeTarihi   DATE        NULL DEFAULT (CURRENT_DATE),
    odemeYontemi  VARCHAR(50) NULL,
    CONSTRAINT PK_odemeler PRIMARY KEY (OdemeID),
    CONSTRAINT FK_odemeler_rezervasyonlar FOREIGN KEY (RezervasyonID) REFERENCES rezervasyonlar (RezervasyonID),
    CONSTRAINT CK_odemeler_tutar CHECK (tutar > 0)
) ENGINE=InnoDB;

-- 10) Geri bildirim
CREATE TABLE feedback (
    FeedbackID     INT          NOT NULL AUTO_INCREMENT,
    MusteriID      INT          NOT NULL,
    yorum          VARCHAR(255) NULL,
    puan           INT          NULL,
    gonderi_tarihi DATE         NULL DEFAULT (CURRENT_DATE),
    CONSTRAINT PK_feedback PRIMARY KEY (FeedbackID),
    CONSTRAINT FK_feedback_musteriler FOREIGN KEY (MusteriID) REFERENCES musteriler (musteri_id),
    CONSTRAINT CK_feedback_puan CHECK (puan BETWEEN 1 AND 5)
) ENGINE=InnoDB;

-- 11) Otel (personel - oda - müşteri - hizmet ilişki kaydı)
CREATE TABLE otel (
    OtelID     INT NOT NULL AUTO_INCREMENT,
    personelID INT NOT NULL,
    OdaID      INT NOT NULL,
    MusteriID  INT NOT NULL,
    HizmetID   INT NOT NULL,
    CONSTRAINT PK_otel PRIMARY KEY (OtelID),
    CONSTRAINT FK_otel_personel FOREIGN KEY (personelID) REFERENCES personel (personelID),
    CONSTRAINT FK_otel_odalar FOREIGN KEY (OdaID) REFERENCES odalar (oda_id),
    CONSTRAINT FK_otel_musteriler FOREIGN KEY (MusteriID) REFERENCES musteriler (musteri_id),
    CONSTRAINT FK_otel_hizmetler FOREIGN KEY (HizmetID) REFERENCES hizmetler (hizmetID)
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- ALTER örnekleri
-- ------------------------------------------------------------
ALTER TABLE odalar ADD CONSTRAINT UQ_odalar_numara UNIQUE (Oda_numarasi);
ALTER TABLE hizmetler ADD COLUMN aciklama VARCHAR(200) NULL;
ALTER TABLE rezervasyonlar ADD INDEX IX_rez_oda_tarih (OdaID, GirisTarihi, CikisTarihi);
ALTER TABLE musteriler MODIFY COLUMN email VARCHAR(150) NULL;
