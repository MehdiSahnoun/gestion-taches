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

## Exécutions de pipeline

- Pipeline réussi (CI verte) : https://github.com/MehdiSahnoun/gestion-taches/actions/runs/46310928495
- Pipeline en échec (CI rouge de démonstration) : https://github.com/MehdiSahnoun/gestion-taches/actions/runs/46312558387
- Release v1.0.0 : https://github.com/MehdiSahnoun/gestion-taches/actions/runs/46311046619
- Release v1.0.1 : https://github.com/MehdiSahnoun/gestion-taches/actions/runs/46312385344

## Livrables

- Fiche projet (architecture, version mise en service, rollback) : `docs/fiche-projet.md`
- Guide de soutenance (DOCX) : `docs/guide-soutenance.docx`
