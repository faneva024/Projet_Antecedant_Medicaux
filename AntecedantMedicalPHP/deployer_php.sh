#!/usr/bin/env bash
# Deploie la page PHP dans Apache (Debian/Ubuntu). A relancer apres chaque modification.
# Usage : ./deployer_php.sh        (demande sudo automatiquement)
# Le fichier .htaccess (reglages Windows/XAMPP : root sans mot de passe) n'est PAS copie :
# la configuration Linux est ecrite dans /etc/apache2/conf-available/antecedant-medical.conf
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    exec sudo -E bash "$0" "$@"
fi

PHP_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$PHP_DIR/.." && pwd)"
CONFIG_LINUX="${CONFIG_LINUX:-$PROJECT_DIR/config_linux.env}"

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
DB_NAME="${DB_NAME:-$(lire_cle "$CONFIG_LINUX" DB_NAME)}"; DB_NAME="${DB_NAME:-projet_sante}"
DB_USER="${DB_USER:-$(lire_cle "$CONFIG_LINUX" DB_USER)}"
DB_PASSWORD="${DB_PASSWORD:-$(lire_cle "$CONFIG_LINUX" DB_PASSWORD)}"
DEST="${PHP_WEB_DIR:-$(lire_cle "$CONFIG_LINUX" PHP_WEB_DIR)}"; DEST="${DEST:-/var/www/html/AntecedantMedicalPHP}"

[[ -n "$DB_USER" && -n "$DB_PASSWORD" ]] || erreur "DB_USER et DB_PASSWORD sont requis dans $CONFIG_LINUX."
[[ "$DB_PASSWORD" =~ ^[A-Za-z0-9._@%+=:-]+$ ]] || erreur "DB_PASSWORD ne doit contenir que des lettres, chiffres et . _ @ % + = : -"
[[ "$DB_NAME" =~ ^[A-Za-z0-9_]+$ && "$DB_USER" =~ ^[A-Za-z0-9_]+$ ]] || erreur "DB_NAME et DB_USER : lettres, chiffres et _ uniquement."
# Garde-fou : on ne vide jamais autre chose qu'un dossier nomme AntecedantMedicalPHP.
[[ "$DEST" == /* && "$(basename "$DEST")" == "AntecedantMedicalPHP" ]] \
    || erreur "PHP_WEB_DIR doit etre un chemin absolu se terminant par /AntecedantMedicalPHP (valeur : '$DEST')."
command -v apache2ctl >/dev/null 2>&1 || erreur "Apache absent : sudo apt install apache2 libapache2-mod-php php-mysql"
command -v a2enmod >/dev/null 2>&1 || erreur "a2enmod introuvable : ce script est prevu pour Apache sous Debian/Ubuntu."
command -v php >/dev/null 2>&1 || erreur "PHP absent : sudo apt install libapache2-mod-php php-mysql"
php -m | grep -qix "pdo_mysql" || erreur "Extension PHP pdo_mysql absente : sudo apt install php-mysql"

echo "=== 1. Copie des fichiers vers $DEST ==="
rm -rf "$DEST"
mkdir -p "$DEST"
cp -a "$PHP_DIR"/. "$DEST"/
rm -f "$DEST/.htaccess" "$DEST/deployer_php.sh"
chown -R root:root "$DEST"
chmod -R u=rwX,go=rX "$DEST"

echo "=== 2. Configuration Apache ==="
CONF="/etc/apache2/conf-available/antecedant-medical.conf"
cat > "$CONF" <<CONF_APACHE
# Genere par deployer_php.sh : ne pas modifier a la main (relancez le script).
<Directory "$DEST">
    Options -Indexes
    AllowOverride None
    Require all granted
    SetEnv DB_HOST localhost
    SetEnv DB_PORT 3306
    SetEnv DB_NAME $DB_NAME
    SetEnv DB_USER $DB_USER
    SetEnv DB_PASSWORD "$DB_PASSWORD"
    SetEnv APP_REQUIRE_HTTPS 0
</Directory>
CONF_APACHE
chmod 640 "$CONF"
a2enmod env >/dev/null
a2enconf antecedant-medical >/dev/null
apache2ctl configtest

echo "=== 3. Rechargement d'Apache ==="
if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
    systemctl enable apache2 >/dev/null 2>&1 || true
    systemctl reload apache2 || systemctl restart apache2
else
    apache2ctl graceful || apache2ctl start
fi

echo
echo "Page PHP deployee : http://localhost/$(basename "$DEST")/patient.php?id=3"
if command -v ufw >/dev/null 2>&1 && ufw status 2>/dev/null | grep -q "Status: active"; then
    echo "Pare-feu ufw actif : pour autoriser le telephone -> sudo ufw allow 80/tcp"
fi
