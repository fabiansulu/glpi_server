#!/usr/bin/env bash
# =============================================================
# setup.sh – Initialisation de l'environnement GLPI Docker
# Usage : sudo bash setup.sh
# =============================================================
set -euo pipefail

GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
info()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*"; exit 1; }

# ── 1. Vérifications préalables ──────────────────────────────
info "Vérification des prérequis..."
command -v docker  >/dev/null 2>&1 || error "Docker n'est pas installé."
command -v docker compose >/dev/null 2>&1 || \
  docker compose version >/dev/null 2>&1 || \
  error "Docker Compose (plugin v2) n'est pas installé."

# ── 2. Fichier .env ──────────────────────────────────────────
if [ ! -f .env ]; then
  warn ".env introuvable – copie de .env.example"
  cp .env.example .env
  warn "Éditez .env avant de continuer (mots de passe !)."
  exit 1
fi

# ── 3. Dossiers SSL (auto-signé pour lab) ────────────────────
SSL_DIR="nginx/ssl"
if [ ! -f "${SSL_DIR}/server.crt" ]; then
  info "Génération d'un certificat auto-signé (lab uniquement)..."
  mkdir -p "${SSL_DIR}"
  openssl req -x509 -nodes -days 3650 -newkey rsa:2048 \
    -keyout "${SSL_DIR}/server.key" \
    -out    "${SSL_DIR}/server.crt" \
    -subj "/C=FR/ST=IDF/L=Paris/O=Lab/CN=glpi.local" \
    2>/dev/null
  info "Certificat créé dans ${SSL_DIR}/"
else
  info "Certificat SSL déjà présent – aucune action."
fi

# ── 4. Permissions volumes locaux ────────────────────────────
info "Création des dossiers de données locaux..."
mkdir -p nginx/ssl nginx/conf.d mariadb/conf.d glpi/php

# ── 5. Lancement ─────────────────────────────────────────────
info "Démarrage des conteneurs..."
docker compose up -d --pull=always

info "Attente du démarrage de MariaDB (health-check)..."
RETRIES=20
until docker compose exec mariadb healthcheck.sh --connect --innodb_initialized >/dev/null 2>&1; do
  RETRIES=$((RETRIES - 1))
  [ $RETRIES -le 0 ] && error "MariaDB ne répond pas après 20 tentatives."
  sleep 5
done

info ""
info "══════════════════════════════════════════════"
info "  GLPI est accessible sur http://localhost"
info "  Login par défaut : glpi / glpi"
info "  Changez le mot de passe dès la première connexion !"
info "══════════════════════════════════════════════"
