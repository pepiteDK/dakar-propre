# Dakar Propre

Application citoyenne de signalement des dépôts d'ordures sauvages à Dakar.
Le citoyen photographie un dépôt, sa position GPS est enregistrée, l'administration
traite le signalement (Signalé → En cours → Nettoyé / Rejeté) et le citoyen gagne des points.

## Contenu du dépôt

| Dossier | Rôle |
|---|---|
| `dakar_propre/` | Application mobile Flutter (Android) |
| `dakar-propre-api/dakar-propre-api/` | API REST Spring Boot 3 (Java 17, JWT, JPA) |
| `sql/` | Scripts PostgreSQL : schéma, données de test, évolutions |

## Lancer en local

1. PostgreSQL : créer la base `dakar_propre`, puis exécuter `sql/01_schema.sql` et `sql/02_donnees_test.sql`.
2. API : copier `secrets.properties.exemple` en `secrets.properties` (à côté de `pom.xml`), le remplir, puis lancer l'application.
3. Appli : `flutter pub get` puis `flutter run`.

Projet d'examen de développement mobile.
