# Compte rendu d'incident

- **Date/heure :** 2026-11-29 20:30 (UTC+1) — environnement de test staging.
- **Symptôme :** Après mise en service de `v1.0.1`, la version déployée présentait un comportement non conforme au comportement attendu en test.
- **Impact :** Service de test affecté sur `http://localhost:8080`, utilisateurs de test exposés à la version fautive.
- **Cause probable :** Changement applicatif introduit dans la release `v1.0.1` non validé pour le comportement attendu.
- **Action corrective :** Rollback immédiat en modifiant `IMAGE_TAG=v1.0.0` dans `.env.deploy`, puis `docker compose -f compose.staging.yaml up -d` sans reconstruction d'image ; contrôle de santé validé par `scripts/wait-healthy.sh`.
