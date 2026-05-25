# =============================================================
# Makefile – Raccourcis de gestion GLPI Docker
# =============================================================
.PHONY: up down restart logs status shell-glpi shell-db backup restore clean

## Démarrer tous les services
up:
	docker compose up -d

## Arrêter tous les services
down:
	docker compose down

## Redémarrer
restart: down up

## Afficher les logs en temps réel (Ctrl+C pour quitter)
logs:
	docker compose logs -f --tail=100

## État des conteneurs
status:
	docker compose ps

## Shell dans le conteneur GLPI
shell-glpi:
	docker compose exec glpi bash

## Shell MySQL dans MariaDB
shell-db:
	docker compose exec mariadb mariadb -u $${MARIADB_USER:-glpi_user} -p$${MARIADB_PASSWORD} $${MARIADB_DATABASE:-glpi}

## Sauvegarde complète (BDD + fichiers)
backup:
	@mkdir -p backups
	@DATE=$$(date +%Y%m%d_%H%M%S); \
	docker compose exec mariadb mariadb-dump \
	  -u root -p$$(grep MARIADB_ROOT_PASSWORD .env | cut -d= -f2) \
	  $$(grep MARIADB_DATABASE .env | cut -d= -f2) \
	  > backups/glpi_db_$$DATE.sql && \
	echo "[OK] BDD sauvegardée : backups/glpi_db_$$DATE.sql"
	@DATE=$$(date +%Y%m%d_%H%M%S); \
	docker run --rm \
	  -v glpi_server_glpi_files:/data \
	  -v $$(pwd)/backups:/backup \
	  alpine tar czf /backup/glpi_files_$$DATE.tar.gz -C /data . && \
	echo "[OK] Fichiers sauvegardés : backups/glpi_files_$$DATE.tar.gz"

## Supprime les conteneurs ET les volumes (⚠ perte de données)
clean:
	@echo "⚠ Cette commande supprime TOUTES les données GLPI."
	@read -p "Confirmez (oui/NON) : " c; [ "$$c" = "oui" ] && \
	  docker compose down -v || echo "Annulé."
