-- =====================================================================
-- Dakar Propre – 04_statut_rejete.sql
-- Ajoute le statut REJETE (faux signalement écarté par l'administrateur).
-- À exécuter UNE fois sur la base dakar_propre (tes données sont conservées).
-- =====================================================================

BEGIN;

-- Signalements
ALTER TABLE signalements DROP CONSTRAINT IF EXISTS signalements_statut_check;
ALTER TABLE signalements ADD CONSTRAINT signalements_statut_check
    CHECK (statut IN ('SIGNALE', 'EN_COURS', 'NETTOYE', 'REJETE'));

-- Historique
ALTER TABLE historique_statuts DROP CONSTRAINT IF EXISTS historique_statuts_ancien_statut_check;
ALTER TABLE historique_statuts ADD CONSTRAINT historique_statuts_ancien_statut_check
    CHECK (ancien_statut IN ('SIGNALE', 'EN_COURS', 'NETTOYE', 'REJETE'));

ALTER TABLE historique_statuts DROP CONSTRAINT IF EXISTS historique_statuts_nouveau_statut_check;
ALTER TABLE historique_statuts ADD CONSTRAINT historique_statuts_nouveau_statut_check
    CHECK (nouveau_statut IN ('SIGNALE', 'EN_COURS', 'NETTOYE', 'REJETE'));

COMMIT;
