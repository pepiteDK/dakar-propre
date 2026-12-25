-- =====================================================================
-- Dakar Propre – 02_donnees_test.sql
-- Données de départ (communes + comptes) et données de TEST.
-- À exécuter après 01_schema.sql, sur la base dakar_propre.
--
-- Comptes créés :
--   ADMIN   : 770000000 / Admin@2026   (à changer avant toute vraie mise en ligne)
--   CITOYEN : 771234567 / Test@1234    (Awa Diop)
--   CITOYEN : 781112233 / Test@1234    (Ousmane Ba)
-- Les mots de passe sont stockés en hash BCrypt, comme le fera Spring Security.
-- =====================================================================

BEGIN;

-- ---------------------------------------------------------------------
-- Les 19 communes de la ville de Dakar
-- ---------------------------------------------------------------------
INSERT INTO communes (nom) VALUES
    ('Plateau'),
    ('Médina'),
    ('Gueule Tapée-Fass-Colobane'),
    ('Fann-Point E-Amitié'),
    ('Gorée'),
    ('Grand Dakar'),
    ('Biscuiterie'),
    ('HLM'),
    ('Hann Bel-Air'),
    ('Dieuppeul-Derklé'),
    ('Sicap Liberté'),
    ('Mermoz-Sacré-Cœur'),
    ('Ouakam'),
    ('Ngor'),
    ('Yoff'),
    ('Grand Yoff'),
    ('Patte d''Oie'),
    ('Parcelles Assainies'),
    ('Cambérène');

-- ---------------------------------------------------------------------
-- Comptes
-- ---------------------------------------------------------------------
INSERT INTO utilisateurs (prenom, nom, telephone, email, mot_de_passe, role, commune_id) VALUES
    ('Admin', 'Mairie', '770000000', 'admin@dakarpropre.sn',
     '$2a$10$uX3mVc7ZeCoipiDe/32pT.t9psgV8xfM7n/P/rqTP7oYSUOFnma6i', 'ADMIN',
     (SELECT id FROM communes WHERE nom = 'Plateau')),
    ('Awa', 'Diop', '771234567', 'awa.diop@test.sn',
     '$2a$10$SebX8Xy1ZfatX.L9pSvk/OYhXDfJjj7ornav9tnwMHZW.klQcDYTC', 'CITOYEN',
     (SELECT id FROM communes WHERE nom = 'Grand Yoff')),
    ('Ousmane', 'Ba', '781112233', NULL,
     '$2a$10$SebX8Xy1ZfatX.L9pSvk/OYhXDfJjj7ornav9tnwMHZW.klQcDYTC', 'CITOYEN',
     (SELECT id FROM communes WHERE nom = 'Gueule Tapée-Fass-Colobane'));

-- ---------------------------------------------------------------------
-- Signalements de test (un par statut, positions GPS et manuelle)
-- ---------------------------------------------------------------------
INSERT INTO signalements
    (citoyen_id, description, type_dechet, latitude, longitude, precision_m, source_position, adresse, commune_id, statut, created_at)
VALUES
    ((SELECT id FROM utilisateurs WHERE telephone = '771234567'),
     'Tas d''ordures et de sachets au coin de la rue, depuis une semaine.',
     'MENAGERS', 14.746100, -17.455800, 8, 'GPS', 'Rue GY-142, près du marché',
     (SELECT id FROM communes WHERE nom = 'Grand Yoff'), 'EN_COURS', NOW() - INTERVAL '3 hours'),

    ((SELECT id FROM utilisateurs WHERE telephone = '771234567'),
     'Dépôt sauvage devant l''arrêt de bus.',
     'PLASTIQUES', 14.665300, -17.434100, NULL, 'MANUELLE', 'Marché Kermel',
     (SELECT id FROM communes WHERE nom = 'Plateau'), 'NETTOYE', NOW() - INTERVAL '9 days'),

    ((SELECT id FROM utilisateurs WHERE telephone = '781112233'),
     'Déchets et gravats déversés dans le canal, mauvaises odeurs.',
     'GRAVATS', 14.687200, -17.450100, 12, 'GPS', 'Canal de la Gueule Tapée',
     (SELECT id FROM communes WHERE nom = 'Gueule Tapée-Fass-Colobane'), 'SIGNALE', NOW() - INTERVAL '5 days');

-- Une photo par signalement (fichiers fictifs, le backend fournira les vrais)
INSERT INTO photos (signalement_id, url)
SELECT id, '/uploads/test/' || reference || '.jpg' FROM signalements;

-- ---------------------------------------------------------------------
-- Historique : création, puis changements faits par l'admin
-- ---------------------------------------------------------------------
INSERT INTO historique_statuts (signalement_id, ancien_statut, nouveau_statut, modifie_par, commentaire, created_at)
SELECT s.id, NULL, 'SIGNALE', s.citoyen_id, NULL, s.created_at
FROM signalements s;

INSERT INTO historique_statuts (signalement_id, ancien_statut, nouveau_statut, modifie_par, commentaire, created_at)
SELECT s.id, 'SIGNALE', 'EN_COURS',
       (SELECT id FROM utilisateurs WHERE role = 'ADMIN' LIMIT 1),
       'Une équipe passera avant 17 h.', s.created_at + INTERVAL '2 hours'
FROM signalements s WHERE s.statut IN ('EN_COURS', 'NETTOYE');

INSERT INTO historique_statuts (signalement_id, ancien_statut, nouveau_statut, modifie_par, commentaire, created_at)
SELECT s.id, 'EN_COURS', 'NETTOYE',
       (SELECT id FROM utilisateurs WHERE role = 'ADMIN' LIMIT 1),
       'Nettoyé, merci pour votre signalement !', s.created_at + INTERVAL '1 day'
FROM signalements s WHERE s.statut = 'NETTOYE';

-- ---------------------------------------------------------------------
-- Points : 10 points pour chaque signalement nettoyé
-- ---------------------------------------------------------------------
INSERT INTO transactions_points (citoyen_id, signalement_id, points)
SELECT citoyen_id, id, 10 FROM signalements WHERE statut = 'NETTOYE';

UPDATE utilisateurs u
SET points = COALESCE((SELECT SUM(t.points) FROM transactions_points t WHERE t.citoyen_id = u.id), 0);

-- ---------------------------------------------------------------------
-- Notifications envoyées au citoyen à chaque changement de statut
-- ---------------------------------------------------------------------
INSERT INTO notifications (destinataire_id, signalement_id, titre, message, lu)
SELECT s.citoyen_id, s.id,
       CASE h.nouveau_statut
            WHEN 'SIGNALE'  THEN 'Signalement reçu'
            WHEN 'EN_COURS' THEN 'Signalement pris en charge'
            ELSE                 'Nettoyé ! +10 points'
       END,
       s.reference || ' – ' || COALESCE(h.commentaire, 'La mairie a bien reçu votre signalement.'),
       h.nouveau_statut <> 'EN_COURS'
FROM historique_statuts h
JOIN signalements s ON s.id = h.signalement_id;

COMMIT;

-- Vérification rapide
SELECT s.reference, u.prenom, s.statut, s.source_position, c.nom AS commune
FROM signalements s
JOIN utilisateurs u ON u.id = s.citoyen_id
LEFT JOIN communes c ON c.id = s.commune_id
ORDER BY s.id;
