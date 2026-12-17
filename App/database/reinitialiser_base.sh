#!/usr/bin/env bash
# Equivalent Linux de reinitialiser_base.bat : recree la base projet_sante (base.sql),
# cree l'utilisateur MySQL de l'application et supprime les anciens QR codes.
# Usage : ./reinitialiser_base.sh        (sudo est utilise pour acceder a MySQL)
set -euo pipefail

DB_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$DB_DIR/../.." && pwd)"
CONFIG_LINUX="${CONFIG_LINUX:-$PROJECT_DIR/config_linux.env}"
AUTONOME_ENV="$PROJECT_DIR/Autonome/.env"
SQL_FILE="$DB_DIR/base.sql"

lire_cle() {
    local ligne
    ligne="$(grep -E "^[[:space:]]*$2[[:space:]]*=" "$1" 2>/dev/null | tail -n 1 || true)"
    ligne="${ligne#*=}"; ligne="${ligne%$'\r'}"
    ligne="${ligne#"${ligne%%[![:space:]]*}"}"; ligne="${ligne%"${ligne##*[![:space:]]}"}"
    ligne="${ligne%\"}"; ligne="${ligne#\"}"; ligne="${ligne%\'}"; ligne="${ligne#\'}"
    printf '%s' "$ligne"
}
erreur() { echo "ERREUR: $*" >&2; exit 1; }

[[ -f "$CONFIG_LINUX" ]] || erreur "Configuration introuvable : $CONFIG_LINUX (cp config_linux.env.example config_linux.env)"
[[ -f "$SQL_FILE" ]] || erreur "Fichier introuvable : $SQL_FILE"

DB_NAME="${DB_NAME:-$(lire_cle "$CONFIG_LINUX" DB_NAME)}"; DB_NAME="${DB_NAME:-projet_sante}"
DB_USER="${DB_USER:-$(lire_cle "$CONFIG_LINUX" DB_USER)}"
DB_PASSWORD="${DB_PASSWORD:-$(lire_cle "$CONFIG_LINUX" DB_PASSWORD)}"
CDN_ROOT=""; [[ -f "$AUTONOME_ENV" ]] && CDN_ROOT="$(lire_cle "$AUTONOME_ENV" CDN_ROOT)"

[[ -n "$DB_USER" && -n "$DB_PASSWORD" ]] || erreur "DB_USER et DB_PASSWORD sont requis dans $CONFIG_LINUX."
[[ "$DB_PASSWORD" =~ ^[A-Za-z0-9._@%+=:-]+$ ]] || erreur "DB_PASSWORD ne doit contenir que des lettres, chiffres et . _ @ % + = : -"
[[ "$DB_USER" =~ ^[A-Za-z0-9_]+$ ]] || erreur "DB_USER : lettres, chiffres et _ uniquement."
[[ "$DB_NAME" == "projet_sante" ]] || erreur "base.sql cree la base 'projet_sante' : DB_NAME doit valoir projet_sante."
command -v mysql >/dev/null 2>&1 || erreur "mysql introuvable (sudo apt install mariadb-server)."

# Administration : root du systeme (socket unix) ; sudo si besoin. MYSQL_ADMIN_CMD pour forcer.
if [[ -n "${MYSQL_ADMIN_CMD:-}" ]]; then
    read -r -a MYSQL_ADMIN <<< "$MYSQL_ADMIN_CMD"
elif [[ $EUID -eq 0 ]]; then
    MYSQL_ADMIN=(mysql)
else
    MYSQL_ADMIN=(sudo mysql)
fi

echo "============================================================"
echo " REINITIALISATION COMPLETE de la base $DB_NAME"
echo " Toutes les donnees actuelles seront SUPPRIMEES, puis"
echo " remplacees par les donnees de test (2 medecins, 5 patients)."
if [[ -n "$CDN_ROOT" ]]; then
    echo " Les anciens QR codes de \"$CDN_ROOT\" seront aussi supprimes."
fi
echo "============================================================"
read -r -p "Tapez OUI (en majuscules) pour continuer : " CONFIRM
[[ "$CONFIRM" == "OUI" ]] || { echo "Annule. Rien n'a ete modifie."; exit 1; }

echo
echo "=== 1. Recreation de la base ==="
"${MYSQL_ADMIN[@]}" --default-character-set=utf8mb4 < "$SQL_FILE" \
    || erreur "la reinitialisation de la base a echoue."

echo "=== 2. Utilisateur MySQL de l'application ($DB_USER) ==="
# Droits limites au strict necessaire (pas de modification de structure).
"${MYSQL_ADMIN[@]}" --default-character-set=utf8mb4 <<SQL
CREATE USER IF NOT EXISTS '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASSWORD';
CREATE USER IF NOT EXISTS '$DB_USER'@'127.0.0.1' IDENTIFIED BY '$DB_PASSWORD';
ALTER USER '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASSWORD';
ALTER USER '$DB_USER'@'127.0.0.1' IDENTIFIED BY '$DB_PASSWORD';
GRANT SELECT, INSERT, UPDATE, DELETE ON $DB_NAME.* TO '$DB_USER'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON $DB_NAME.* TO '$DB_USER'@'127.0.0.1';
FLUSH PRIVILEGES;
SQL

echo "=== 3. Nettoyage des anciens QR codes ==="
if [[ -n "$CDN_ROOT" && "$CDN_ROOT" == /* && -d "$CDN_ROOT" ]]; then
    # On ne supprime que les sous-dossiers dont le nom est un numero de patient.
    find "$CDN_ROOT" -mindepth 1 -maxdepth 1 -type d -regex '.*/[0-9]+' -exec rm -rf {} +
    echo "Anciens QR codes supprimes."
else
    echo "Dossier des QR codes absent ou non configure : rien a nettoyer."
fi

echo
echo "Base reinitialisee."
echo "Pour que les QR codes soient regeneres, verifiez que Tomcat et le worker"
echo "(Autonome/run.sh) sont lances. Si Tomcat tournait avant, redemarrez-le"
echo "(./compile.sh) ou deconnectez-vous (anciennes sessions)."
