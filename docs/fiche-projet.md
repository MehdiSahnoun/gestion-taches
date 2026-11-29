# Fiche projet — Gestion de tâches (DevOps L3 DSI)

## 1. Architecture
- **Application** : PHP 8.2 + Apache, CRUD de gestion de tâches. Code source à la racine du dépôt (non évalué).
- **Base de données** : MySQL 8.4, service `db`, accessible uniquement sur le réseau Docker interne (port 3306 non publié).
- **Conteneurisation** : `Dockerfile` basé sur `php:8.2-apache`, extensions `mysqli/pdo/pdo_mysql`, Apache sur port 8080, exécution en utilisateur non root `appuser`, `HEALTHCHECK` sur `/health.php`.
- **Orchestration locale** : `docker-compose.yml` (app + db), volume persistant `db_data`, démarrage de `app` conditionné à `service_healthy` de `db`.
- **CI GitHub Actions** : workflow `CI` déclenché sur `pull_request` vers `main` ; job `Test` exécute `scripts/check-project.sh` et publie `test-report` (`if: always()`), job `Build image` construit l'image avec `needs: test`.
- **Livraison** : workflow `Release` déclenché sur tag `vX.Y.Z`, build et push de l'image vers GHCR `ghcr.io/mehdisahnoun/gestion-taches:<tag>` avec `GITHUB_TOKEN` (`packages: write`). Image jamais reconstruite au déploiement.
- **Déploiement test** : `compose.staging.yaml` + `.env.deploy` (`IMAGE_TAG`), contrôle de santé via `scripts/wait-healthy.sh`.

## 2. Version mise en service
- **Version déployée** : `v1.0.1` (puis rollback démontré vers `v1.0.0`).
- **Image stable après rollback** : `ghcr.io/mehdisahnoun/gestion-taches:v1.0.0`.
- **Commande de mise en service** : `set -a && source .env.deploy && set +a && docker compose -f compose.staging.yaml pull && docker compose -f compose.staging.yaml up -d && bash scripts/wait-healthy.sh http://localhost:8080/health.php`
- **Contrôle** : endpoint `/health.php` renvoie HTTP 200 `OK` ; `docker compose -f compose.staging.yaml ps` confirme `db` healthy et `app` healthy.

## 3. Déroulé du rollback
1. **Détection** : après déploiement de `v1.0.1`, comportement non conforme constaté en environnement de test.
2. **Décision** : retour immédiat à la dernière version stable connue (`v1.0.0`), sans reconstruction d'image.
3. **Action** : modification de `IMAGE_TAG=v1.0.0` dans `.env.deploy`, puis `docker compose -f compose.staging.yaml up -d`.
4. **Validation** : `scripts/wait-healthy.sh` OK, `docker compose -f compose.staging.yaml images` confirme `ghcr.io/mehdisahnoun/gestion-taches:v1.0.0`.
5. **Traçabilité** : incident consigné dans `docs/incident.md` ; le tag `v1.0.1` reste publié pour analyse, aucun tag immuable n'est réécrit.
