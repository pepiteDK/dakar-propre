-- =====================================================================
-- Dakar Propre – 01_schema.sql
-- Création des tables (PostgreSQL 14+)
--
-- Avant de lancer ce script, crée la base (une seule fois) :
--   CREATE DATABASE dakar_propre;
-- puis connecte-toi dessus (\c dakar_propre dans psql,
-- ou sélectionne-la dans pgAdmin) et exécute ce fichier.
--
-- Le script peut être relancé : il supprime d'abord les tables existantes.
-- =====================================================================

DROP TABLE IF EXISTS codes_reinitialisation CASCADE;
DROP TABLE IF EXISTS notifications        CASCADE;
DROP TABLE IF EXISTS transactions_points  CASCADE;
DROP TABLE IF EXISTS historique_statuts   CASCADE;
DROP TABLE IF EXISTS photos               CASCADE;
DROP TABLE IF EXISTS signalements         CASCADE;
DROP TABLE IF EXISTS utilisateurs         CASCADE;
DROP TABLE IF EXISTS communes             CASCADE;
DROP SEQUENCE IF EXISTS signalement_ref_seq;

-- ---------------------------------------------------------------------
-- COMMUNES
-- ---------------------------------------------------------------------
CREATE TABLE communes (
    id   BIGSERIAL    PRIMARY KEY,
    nom  VARCHAR(100) NOT NULL UNIQUE
);

-- ---------------------------------------------------------------------
-- UTILISATEURS (citoyens et administrateurs)
-- ---------------------------------------------------------------------
CREATE TABLE utilisateurs (
    id            BIGSERIAL    PRIMARY KEY,
    prenom        VARCHAR(80)  NOT NULL,
    nom           VARCHAR(80)  NOT NULL,
    telephone     VARCHAR(20)  NOT NULL UNIQUE,
    email         VARCHAR(150) UNIQUE,
    mot_de_passe  VARCHAR(255) NOT NULL,              -- hash BCrypt, jamais en clair
    role          VARCHAR(10)  NOT NULL DEFAULT 'CITOYEN'
                  CHECK (role IN ('CITOYEN', 'ADMIN')),
    commune_id    BIGINT       REFERENCES communes(id) ON DELETE SET NULL,
    points        INT          NOT NULL DEFAULT 0 CHECK (points >= 0),
    fcm_token     VARCHAR(255),                       -- notifications push Firebase
    actif         BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at    TIMESTAMP    NOT NULL DEFAULT NOW()
);

-- ---------------------------------------------------------------------
-- SIGNALEMENTS
-- ---------------------------------------------------------------------
CREATE SEQUENCE signalement_ref_seq START 1;

CREATE TABLE signalements (
    id               BIGSERIAL     PRIMARY KEY,
    reference        VARCHAR(20)   NOT NULL UNIQUE
                     DEFAULT 'DP-' || LPAD(nextval('signalement_ref_seq')::TEXT, 4, '0'),
    citoyen_id       BIGINT        NOT NULL REFERENCES utilisateurs(id) ON DELETE CASCADE,
    description      VARCHAR(250),
    type_dechet      VARCHAR(15)   NOT NULL
                     CHECK (type_dechet IN ('MENAGERS', 'PLASTIQUES', 'GRAVATS', 'ENCOMBRANTS', 'AUTRES')),
    latitude         DECIMAL(9,6)  NOT NULL CHECK (latitude  BETWEEN -90  AND 90),
    longitude        DECIMAL(9,6)  NOT NULL CHECK (longitude BETWEEN -180 AND 180),
    precision_m      INT           CHECK (precision_m >= 0),
    source_position  VARCHAR(10)   NOT NULL
                     CHECK (source_position IN ('GPS', 'MANUELLE')),
    adresse          VARCHAR(255),
    commune_id       BIGINT        REFERENCES communes(id) ON DELETE SET NULL,
    statut           VARCHAR(10)   NOT NULL DEFAULT 'SIGNALE'
                     CHECK (statut IN ('SIGNALE', 'EN_COURS', 'NETTOYE', 'REJETE')),
    created_at       TIMESTAMP     NOT NULL DEFAULT NOW(),
    updated_at       TIMESTAMP     NOT NULL DEFAULT NOW(),
    -- Une position saisie à la main n'a pas de précision GPS
    CONSTRAINT precision_si_gps CHECK (source_position = 'GPS' OR precision_m IS NULL)
);

CREATE INDEX idx_signalements_statut   ON signalements(statut);
CREATE INDEX idx_signalements_citoyen  ON signalements(citoyen_id);
CREATE INDEX idx_signalements_position ON signalements(latitude, longitude);

-- Met updated_at à jour automatiquement à chaque modification
CREATE OR REPLACE FUNCTION maj_updated_at() RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at := NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_signalements_updated_at
    BEFORE UPDATE ON signalements
    FOR EACH ROW EXECUTE FUNCTION maj_updated_at();

-- ---------------------------------------------------------------------
-- PHOTOS (au moins une par signalement : vérifié par le backend)
-- ---------------------------------------------------------------------
CREATE TABLE photos (
    id              BIGSERIAL    PRIMARY KEY,
    signalement_id  BIGINT       NOT NULL REFERENCES signalements(id) ON DELETE CASCADE,
    url             VARCHAR(255) NOT NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_photos_signalement ON photos(signalement_id);

-- ---------------------------------------------------------------------
-- HISTORIQUE DES STATUTS
-- ---------------------------------------------------------------------
CREATE TABLE historique_statuts (
    id              BIGSERIAL    PRIMARY KEY,
    signalement_id  BIGINT       NOT NULL REFERENCES signalements(id) ON DELETE CASCADE,
    ancien_statut   VARCHAR(10)  CHECK (ancien_statut IN ('SIGNALE', 'EN_COURS', 'NETTOYE', 'REJETE')),
    nouveau_statut  VARCHAR(10)  NOT NULL
                    CHECK (nouveau_statut IN ('SIGNALE', 'EN_COURS', 'NETTOYE', 'REJETE')),
    modifie_par     BIGINT       REFERENCES utilisateurs(id) ON DELETE SET NULL,
    commentaire     VARCHAR(255),
    created_at      TIMESTAMP    NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_historique_signalement ON historique_statuts(signalement_id);

-- ---------------------------------------------------------------------
-- TRANSACTIONS DE POINTS (au plus une par signalement)
-- ---------------------------------------------------------------------
CREATE TABLE transactions_points (
    id              BIGSERIAL  PRIMARY KEY,
    citoyen_id      BIGINT     NOT NULL REFERENCES utilisateurs(id) ON DELETE CASCADE,
    signalement_id  BIGINT     NOT NULL UNIQUE REFERENCES signalements(id) ON DELETE CASCADE,
    points          INT        NOT NULL DEFAULT 10 CHECK (points > 0),
    created_at      TIMESTAMP  NOT NULL DEFAULT NOW()
);

-- ---------------------------------------------------------------------
-- NOTIFICATIONS
-- ---------------------------------------------------------------------
CREATE TABLE notifications (
    id               BIGSERIAL    PRIMARY KEY,
    destinataire_id  BIGINT       NOT NULL REFERENCES utilisateurs(id) ON DELETE CASCADE,
    signalement_id   BIGINT       REFERENCES signalements(id) ON DELETE CASCADE,
    titre            VARCHAR(100) NOT NULL,
    message          VARCHAR(255) NOT NULL,
    lu               BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at       TIMESTAMP    NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_notifications_destinataire ON notifications(destinataire_id, lu);

-- ---------------------------------------------------------------------
-- CODES « MOT DE PASSE OUBLIÉ » (code à 6 chiffres envoyé par SMS)
-- ---------------------------------------------------------------------
CREATE TABLE codes_reinitialisation (
    id              BIGSERIAL    PRIMARY KEY,
    utilisateur_id  BIGINT       NOT NULL REFERENCES utilisateurs(id) ON DELETE CASCADE,
    code_hash       VARCHAR(255) NOT NULL,          -- haché en BCrypt, jamais en clair
    jeton           VARCHAR(64)  UNIQUE,            -- remis après un code correct
    tentatives      INT          NOT NULL DEFAULT 0 CHECK (tentatives >= 0),
    expire_le       TIMESTAMP    NOT NULL,
    utilise         BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMP    NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_codes_reinit_utilisateur ON codes_reinitialisation(utilisateur_id, created_at);
