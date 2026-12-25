-- =====================================================================
-- Dakar Propre – 03_reinitialisation_mot_de_passe.sql
-- Ajoute la table des codes « mot de passe oublié ».
-- À exécuter UNE fois sur la base dakar_propre (tes données sont conservées).
-- =====================================================================

CREATE TABLE IF NOT EXISTS codes_reinitialisation (
    id              BIGSERIAL    PRIMARY KEY,
    utilisateur_id  BIGINT       NOT NULL REFERENCES utilisateurs(id) ON DELETE CASCADE,
    code_hash       VARCHAR(255) NOT NULL,          -- le code à 6 chiffres, haché en BCrypt (jamais en clair)
    jeton           VARCHAR(64)  UNIQUE,            -- remis après un code correct, sert à choisir le nouveau mot de passe
    tentatives      INT          NOT NULL DEFAULT 0 CHECK (tentatives >= 0),
    expire_le       TIMESTAMP    NOT NULL,
    utilise         BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMP    NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_codes_reinit_utilisateur ON codes_reinitialisation(utilisateur_id, created_at);
