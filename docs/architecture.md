# Architecture — Gestion de tâches

Application CRUD PHP/MySQL industrialisée avec Docker, Docker Compose, GitHub Actions et GitHub Container Registry (GHCR).

## 1. Vue d’ensemble

```mermaid
flowchart LR
    U[Utilisateur] -->|http://localhost:8080| APP[app\nPHP 8.2 + Apache]
    APP -->|DB_HOST=db\nMySQL 3306 interne| DB[(db\nMySQL 8.4)]
    DB --> VOL[(db_data\nvolume persistant)]
    CI[GitHub Actions CI] -->|build testé| IMG[(Image Docker)]
    REL[GitHub Actions Release\nsur tag vX.Y.Z] -->|push| GHCR[(GHCR\nghcr.io/mehdisahnoun/gestion-taches)]
    GHCR -->|IMAGE_TAG| STG[Compose staging]
    STG --> APP2[app déployée]
    STG --> DB2[(db staging)]
```

Le projet est composé de deux environnements principaux :

- **Développement / local** : `docker-compose.yml` construit l’image localement et lance l’application avec MySQL.
- **Test / staging** : `compose.staging.yaml` déploie une image déjà publiée sur GHCR, identifiée par `IMAGE_TAG`.

## 2. Composants

### Application `app`

- Image de base : `php:8.2-apache`.
- Extensions PHP installées : `mysqli`, `pdo`, `pdo_mysql`.
- Port Apache : `8080`.
- Utilisateur : `appuser` (non root).
- Endpoint de santé : `/health.php`, qui renvoie `OK` avec le code HTTP 200.
- Variables d’environnement principales :
  - `DB_HOST=db`
  - `DB_NAME`
  - `DB_USER`
  - `DB_PASSWORD`

Le code applicatif se trouve à la racine du dépôt : `index.php`, `config.php`, `createUser.php`, `updateRow.php`, `deleteUser.php`, `health.php`, `Style.css`.

`config.php` lit les variables d’environnement avec `getenv()` et utilise `db` comme valeur par défaut pour `DB_HOST`.

### Base de données `db`

- Image : `mysql:8.4`.
- Base initiale : `gestion`.
- Utilisateur applicatif : `app`.
- Données persistantes dans le volume Docker `db_data` en local, `db_data_staging` en staging.
- Le port MySQL n’est **pas publié sur l’hôte** : aucun `ports:` dans le service `db`.
- L’application accède à la base par le nom de service Docker Compose : `db:3306`.

Le fichier `db/init.sql` est monté dans `/docker-entrypoint-initdb.d/` pour créer automatiquement la table `users` lors du premier démarrage d’un volume vide.

### Healthchecks

- Base de données : `mysqladmin ping -h 127.0.0.1 -uroot -p"$MYSQL_ROOT_PASSWORD" --silent`.
- Application locale : définie dans le `Dockerfile` avec `curl http://localhost:8080/health.php`.
- Application staging : redéfinie dans `compose.staging.yaml` avec `curl -fsS http://localhost:8080/health.php`.

Le service `app` démarre seulement lorsque `db` est `healthy` grâce à :

```yaml
depends_on:
  db:
    condition: service_healthy
```

## 3. Réseau et exposition

- Réseau interne Docker Compose : `app` et `db` communiquent par nom de service.
- Port exposé sur l’hôte : uniquement `8080` pour l’application.
- Port non exposé : `3306` pour MySQL.

Cette séparation respecte le principe du moindre privilège : la base n’est accessible que depuis le réseau Docker interne, pas directement depuis la machine hôte ou Internet.

## 4. Conteneurisation

Le `Dockerfile` :

- utilise `FROM php:8.2-apache` avec un tag explicite,
- installe `curl` et les extensions MySQL,
- déplace Apache du port `80` vers `8080`,
- crée et utilise l’utilisateur non root `appuser`,
- déclare `EXPOSE 8080`,
- ajoute un `HEALTHCHECK`,
- lance Apache avec `apache2-foreground`.

Le fichier `.dockerignore` exclut notamment `.git/`, `.env`, `.env.deploy`, `docs/`, `scripts/` et `README.md` du contexte de build.

## 5. CI/CD

### CI — `.github/workflows/ci.yml`

Déclenchée sur les merge requests/pull requests vers `main`.

Jobs :

1. `Test`
   - exécute `scripts/check-project.sh`,
   - sauvegarde la sortie dans `reports/check-project.log`,
   - uploade le rapport avec `actions/upload-artifact@v4`,
   - utilise `if: always()` pour conserver le rapport même en cas d’échec,
   - utilise `set -o pipefail` pour ne pas masquer l’échec du script derrière `tee`.

2. `Build image`
   - dépend de `Test` avec `needs: test`,
   - construit l’image Docker uniquement si les tests passent.

### Release — `.github/workflows/release.yml`

Déclenchée sur le push d’un tag `v*.*.*`.

Actions :

- login GHCR avec `${{ secrets.GITHUB_TOKEN }}`,
- permission `packages: write`,
- normalisation du nom d’image en minuscules,
- build et push de l’image vers :

```text
ghcr.io/mehdisahnoun/gestion-taches:<tag>
```

Exemple : le tag Git `v1.0.0` produit l’image `ghcr.io/mehdisahnoun/gestion-taches:v1.0.0`.

## 6. Mise en service et rollback

### Mise en service

Le fichier `compose.staging.yaml` ne contient pas de section `build:`. Il utilise uniquement :

```yaml
image: ghcr.io/mehdisahnoun/gestion-taches:${IMAGE_TAG}
```

La procédure est :

```bash
set -a && source .env.deploy && set +a
docker compose -f compose.staging.yaml pull
docker compose -f compose.staging.yaml up -d
bash scripts/wait-healthy.sh http://localhost:8080/health.php
```

### Rollback

Le rollback ne reconstruit pas l’image. Il modifie seulement `IMAGE_TAG` dans `.env.deploy`, puis relance Compose :

```bash
sed -i 's/^IMAGE_TAG=.*/IMAGE_TAG=v1.0.0/' .env.deploy
set -a && source .env.deploy && set +a
docker compose -f compose.staging.yaml up -d
bash scripts/wait-healthy.sh http://localhost:8080/health.php
```

Les tags sont immuables : on ne réécrit jamais une image déjà publiée. Une correction donne lieu à un nouveau tag, par exemple `v1.0.1`.

## 7. Choix importants

| Choix | Raison |
|---|---|
| Utilisateur non root `appuser` | Réduit l’impact d’une compromission du conteneur. |
| Apache sur `8080` | Les ports inférieurs à 1024 sont privilégiés ; `8080` permet le non-root. |
| Port DB non publié | La base reste accessible uniquement sur le réseau interne Docker. |
| `depends_on: service_healthy` | Évite que l’application démarre avant que MySQL soit réellement prêt. |
| `needs: test` en CI | Empêche la construction d’une image si les contrôles échouent. |
| `if: always()` | Garde le rapport de test même quand le pipeline est rouge. |
| Image immuable par tag | Garantit que ce qui a été testé et publié est exactement ce qui est déployé. |
| Rollback sans rebuild | Restaure rapidement une version déjà publiée et validée. |
