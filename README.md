# GLPI sur Docker – Guide de déploiement

## Architecture

```
┌─────────────────────────────────────────────────────┐
│  Ubuntu Server (VMware) – Win 11 hôte               │
│                                                     │
│  ┌─────────┐    ┌──────────┐    ┌──────────────┐   │
│  │  Nginx  │───▶│   GLPI   │───▶│   MariaDB    │   │
│  │ :80/443 │    │ (Apache) │    │  :3306       │   │
│  └─────────┘    └──────────┘    └──────────────┘   │
│       │                                             │
│  réseau bridge glpi_net (172.20.0.0/24)             │
└─────────────────────────────────────────────────────┘
```

## Prérequis (Ubuntu Server)

```bash
# Installer Docker + plugin Compose
sudo apt update && sudo apt install -y ca-certificates curl gnupg
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
  | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
echo "deb [arch=$(dpkg --print-architecture) \
  signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo $VERSION_CODENAME) stable" \
  | sudo tee /etc/apt/sources.list.d/docker.list
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io \
  docker-buildx-plugin docker-compose-plugin
sudo usermod -aG docker $USER   # se déconnecter/reconnecter
```

## Démarrage rapide

```bash
# 1. Cloner / copier le projet
cd /opt && sudo git clone <repo> glpi_server && cd glpi_server

# 2. Personnaliser les mots de passe (OBLIGATOIRE)
cp .env.example .env   # si fourni, sinon éditer .env directement
nano .env

# 3. Lancer le setup
sudo bash setup.sh

# 4. Accéder à GLPI
# http://<IP-VM>   (port 80)
```

## Premier démarrage GLPI (wizard web)

| Étape | Valeur |
|-------|--------|
| Type de BDD | MySQL / MariaDB |
| Serveur SQL | `mariadb` |
| Port | `3306` |
| Base de données | valeur de `MARIADB_DATABASE` dans `.env` |
| Utilisateur | valeur de `MARIADB_USER` |
| Mot de passe | valeur de `MARIADB_PASSWORD` |

> Après l'assistant : **supprimer le fichier d'installation** :
> ```bash
> docker compose exec glpi rm /var/www/html/glpi/install/install.php
> ```

## Comptes par défaut

| Login | Mot de passe | Rôle |
|-------|-------------|------|
| `glpi` | `glpi` | Super-Admin |
| `tech` | `tech` | Technicien |
| `normal` | `normal` | Utilisateur |
| `post-only` | `postonly` | Saisie tickets |

**Changez tous ces mots de passe immédiatement !**

## Commandes utiles

```bash
make up          # démarrer
make down        # arrêter
make logs        # logs temps réel
make status      # état des conteneurs
make shell-glpi  # terminal dans GLPI
make shell-db    # client MySQL
make backup      # sauvegarde BDD + fichiers
```

## Plugins recommandés

| Plugin | Usage |
|--------|-------|
| **FusionInventory** | Inventaire automatique agents réseau |
| **OCS Inventory NG** | Import depuis OCS |
| **Behaviors** | Automatisations tickets |
| **Data Injection** | Import CSV matériel/utilisateurs |
| **Fields** | Champs personnalisés |

Télécharger dans `glpi/plugins/` puis activer via *Configuration → Plugins*.

## Sauvegardes

```bash
make backup   # crée backups/glpi_db_YYYYMMDD_HHMMSS.sql
              #       + backups/glpi_files_YYYYMMDD_HHMMSS.tar.gz
```

Automatiser avec cron :
```cron
0 2 * * * cd /opt/glpi_server && make backup >> /var/log/glpi_backup.log 2>&1
```

## Accès depuis Windows 11 hôte (VMware NAT)

1. Récupérer l'IP de la VM : `ip a` → ex. `192.168.x.y`
2. Dans le navigateur Windows : `http://192.168.x.y`
3. (optionnel) Ajouter dans `C:\Windows\System32\drivers\etc\hosts` :
   ```
   192.168.x.y  glpi.local
   ```
