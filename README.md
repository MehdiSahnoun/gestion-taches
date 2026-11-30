# Gestion de tâches

Application CRUD PHP/MySQL (gestion d'utilisateurs).

## Architecture

- `app` : PHP 8.2 + Apache, écoute sur le port 8080
- `db` : MySQL 8.4, non exposé sur l'hôte, volume persistant `db_data`

## Démarrage

```bash
docker compose up -d --build
```

Application disponible sur : http://localhost:8080

## Vérification

```bash
bash scripts/check-project.sh
curl -fsS http://localhost:8080/health.php
docker compose ps
```

## Arrêt

```bash
docker compose down
```

## Mise en service (staging)

```bash
cp .env.deploy.example .env.deploy
# Ajuster IMAGE_TAG dans .env.deploy si besoin
set -a && source .env.deploy && set +a
docker compose -f compose.staging.yaml pull
docker compose -f compose.staging.yaml up -d
bash scripts/wait-healthy.sh http://localhost:8080/health.php
```

## Rollback

```bash
# Changer IMAGE_TAG dans .env.deploy (ex: v1.0.0), puis :
set -a && source .env.deploy && set +a
docker compose -f compose.staging.yaml up -d
bash scripts/wait-healthy.sh http://localhost:8080/health.php
```
