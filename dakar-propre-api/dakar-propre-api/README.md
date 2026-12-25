# Dakar Propre – API (Spring Boot)

Backend de l'application Dakar Propre. **Partie 1 : citoyen.** La partie administrateur viendra ensuite.

Java 17 · Spring Boot 3.5 · Spring Security + JWT · Spring Data JPA · PostgreSQL

## Lancer le projet

1. La base `dakar_propre` doit exister avec `01_schema.sql` et `02_donnees_test.sql` exécutés.
2. Ouvre `src/main/resources/application.properties` et mets ton mot de passe PostgreSQL
   dans `spring.datasource.password`.
3. Ouvre le dossier dans **IntelliJ IDEA** (File › Open › choisir le dossier `dakar-propre-api`).
   IntelliJ télécharge les dépendances Maven tout seul (barre de progression en bas).
4. Lance `DakarPropreApplication` (▶ vert à côté de `main`).
   Dans la console : `Tomcat started on port 8080`.
5. Teste avec `api-tests.http` (▶ à côté de chaque requête) ou Postman.

En ligne de commande, si Maven est installé : `mvn spring-boot:run`

## Adresse à utiliser depuis Flutter

| Où tourne l'appli        | URL de base                              |
|--------------------------|------------------------------------------|
| Émulateur Android Studio | `http://10.0.2.2:8080`                    |
| Téléphone réel (même Wi-Fi que le PC) | `http://<IP du PC>:8080` (ex. `http://192.168.1.20:8080`, voir `ipconfig`) |

Sur un téléphone réel, autorise Java dans le pare-feu Windows si la connexion échoue.

## Comptes de test

| Rôle    | Téléphone | Mot de passe |
|---------|-----------|--------------|
| ADMIN   | 770000000 | Admin@2026   |
| CITOYEN | 771234567 | Test@1234    |
| CITOYEN | 781112233 | Test@1234    |

## Routes – partie citoyen

Toutes les routes sauf « Public » demandent l'en-tête `Authorization: Bearer <jeton>`.

| Méthode | Route | Accès | Rôle |
|---|---|---|---|
| POST | `/api/auth/inscription` | Public | Crée un compte **CITOYEN** et renvoie le jeton |
| POST | `/api/auth/connexion` | Public | `{ token, utilisateur: { …, role } }` |
| GET | `/api/communes` | Public | Liste des 19 communes |
| POST | `/api/signalements` | CITOYEN | Nouveau signalement (multipart : champs + `photos`) |
| GET | `/api/signalements/mes?statut=` | CITOYEN | Mes signalements (filtre facultatif) |
| GET | `/api/signalements/mes/statistiques` | CITOYEN | Compteurs de l'accueil |
| GET | `/api/signalements/{id}` | CITOYEN | Détail + historique (seulement les siens) |
| GET | `/api/notifications` | Connecté | Liste + nombre de non lues |
| GET | `/api/notifications/non-lues` | Connecté | Nombre de non lues |
| PATCH | `/api/notifications/{id}/lue` | Connecté | Marquer une notification lue |
| PATCH | `/api/notifications/tout-lire` | Connecté | Tout marquer lu |
| GET | `/api/profil` | Connecté | Profil, niveau, rang, compteurs |
| GET | `/api/profil/classement` | Connecté | Top 10 de la commune |
| PUT | `/api/profil/fcm-token` | Connecté | Jeton Firebase du téléphone |
| GET | `/uploads/signalements/{fichier}` | Public | Photos |

## Routes – partie administrateur

Toutes réservées au rôle **ADMIN** (`/api/admin/**`). Tests : `api-tests-admin.http`.

| Méthode | Route | Rôle |
|---|---|---|
| GET | `/api/admin/tableau-de-bord` | Compteurs par statut, nettoyés ce mois, délai moyen, communes, prioritaires |
| GET | `/api/admin/signalements?statut=&communeId=&recherche=&page=&taille=` | Liste filtrée et paginée |
| GET | `/api/admin/signalements/carte?inclureNettoyes=false` | Points pour la carte |
| GET | `/api/admin/signalements/{id}` | Détail + citoyen |
| PATCH | `/api/admin/signalements/{id}/statut` | Changer le statut (historique, notification, points) |
| GET | `/api/admin/citoyens?recherche=` | Liste des citoyens |
| PATCH | `/api/admin/utilisateurs/{id}/actif` | Désactiver / réactiver un compte |
| POST | `/api/admin/administrateurs` | Créer un autre compte admin |

Transitions de statut autorisées :
SIGNALE → EN_COURS, NETTOYE ou REJETE · EN_COURS → NETTOYE, REJETE ou SIGNALE · NETTOYE et REJETE → aucune (états finaux). Un rejet exige un motif, envoyé au citoyen.
Les points (10 par défaut, `app.points.par-signalement`) sont donnés au passage à NETTOYE, une seule fois.

## Format des erreurs

```json
{ "status": 400, "message": "Certains champs sont invalides.",
  "erreurs": { "latitude": "La latitude est obligatoire" }, "date": "…" }
```

## Organisation du code

```
sn.dakarpropre
├── model/        entités JPA (une par table) + énumérations
├── repository/   accès à la base (Spring Data)
├── dto/          objets envoyés / reçus par l'appli (records)
├── service/      règles métier
├── controller/   routes REST
├── security/     JWT + règles d'accès par rôle
├── exception/    erreurs en JSON
└── config/       service des photos
```
