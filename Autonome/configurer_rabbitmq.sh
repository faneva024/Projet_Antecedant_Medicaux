#!/usr/bin/env bash
# Equivalent Linux de start_rabbitmq.bat SANS Docker : configure le RabbitMQ installe
# par apt (sudo apt install rabbitmq-server) avec les valeurs de Autonome/.env.
# A lancer une fois (puis a chaque changement d'utilisateur/mot de passe dans .env).
# Usage : ./configurer_rabbitmq.sh [fichier_env]
#
# IMPORTANT : l'application Java publie les evenements QR par l'API HTTP de RabbitMQ
# (port 15672). Le plugin rabbitmq_management est donc OBLIGATOIRE, pas seulement le serveur.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"
ENV_FILE="${1:-.env}"

lire_cle() {
    local ligne
    ligne="$(grep -E "^[[:space:]]*$2[[:space:]]*=" "$1" 2>/dev/null | tail -n 1 || true)"
    ligne="${ligne#*=}"; ligne="${ligne%$'\r'}"
    ligne="${ligne#"${ligne%%[![:space:]]*}"}"; ligne="${ligne%"${ligne##*[![:space:]]}"}"
    ligne="${ligne%\"}"; ligne="${ligne#\"}"; ligne="${ligne%\'}"; ligne="${ligne#\'}"
    printf '%s' "$ligne"
}
erreur() { echo "[ERREUR] $*" >&2; exit 1; }

[[ -f "$ENV_FILE" ]] || erreur "Fichier de configuration introuvable : $SCRIPT_DIR/$ENV_FILE"
RABBIT_USER="$(lire_cle "$ENV_FILE" RABBITMQ_USER)"
RABBIT_PASSWORD="$(lire_cle "$ENV_FILE" RABBITMQ_PASSWORD)"
RABBIT_VHOST="$(lire_cle "$ENV_FILE" RABBITMQ_VHOST)"; RABBIT_VHOST="${RABBIT_VHOST:-/}"
API_URL="$(lire_cle "$ENV_FILE" RABBITMQ_API_URL)"; API_URL="${API_URL:-http://localhost:15672}"

[[ -n "$RABBIT_USER" && -n "$RABBIT_PASSWORD" ]] || erreur "RABBITMQ_USER et RABBITMQ_PASSWORD sont requis dans $ENV_FILE."
[[ "$RABBIT_PASSWORD" != "replace-with-a-strong-password" ]] \
    || erreur "RABBITMQ_PASSWORD est encore la valeur exemple. Remplacez-la dans $ENV_FILE."
[[ "$RABBIT_USER" != "guest" ]] || erreur "L'utilisateur 'guest' n'est accessible que depuis localhost : choisissez un autre RABBITMQ_USER."
command -v rabbitmqctl >/dev/null 2>&1 || erreur "RabbitMQ n'est pas installe : sudo apt install rabbitmq-server"

SUDO=""; [[ $EUID -eq 0 ]] || SUDO="sudo"

echo "=== 1. Plugin de gestion (API HTTP utilisee par l'application Java) ==="
$SUDO rabbitmq-plugins enable rabbitmq_management >/dev/null

echo "=== 2. Demarrage du service ==="
if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
    $SUDO systemctl enable --now rabbitmq-server
else
    echo "[INFO] systemd absent : le service doit deja etre demarre (rabbitmq-server -detached)."
fi
$SUDO timeout 120 rabbitmqctl await_startup >/dev/null || erreur "RabbitMQ n'a pas demarre dans les 120 secondes."

echo "=== 3. Virtual host '$RABBIT_VHOST' ==="
if ! $SUDO rabbitmqctl -q list_vhosts --no-table-headers | grep -Fxq -- "$RABBIT_VHOST"; then
    $SUDO rabbitmqctl -q add_vhost "$RABBIT_VHOST"
else
    echo "Existe deja."
fi

echo "=== 4. Utilisateur '$RABBIT_USER' ==="
if $SUDO rabbitmqctl -q list_users --no-table-headers | cut -f1 | grep -Fxq -- "$RABBIT_USER"; then
    $SUDO rabbitmqctl -q change_password "$RABBIT_USER" "$RABBIT_PASSWORD"
else
    $SUDO rabbitmqctl -q add_user "$RABBIT_USER" "$RABBIT_PASSWORD"
fi
# administrator : meme niveau que l'utilisateur cree par l'image Docker rabbitmq:management.
$SUDO rabbitmqctl -q set_user_tags "$RABBIT_USER" administrator
$SUDO rabbitmqctl -q set_permissions -p "$RABBIT_VHOST" "$RABBIT_USER" ".*" ".*" ".*"

echo "=== 5. Verification de l'API HTTP ==="
if command -v curl >/dev/null 2>&1; then
    CODE="000"
    for _ in $(seq 1 30); do
        CODE="$(curl -s -o /dev/null -w '%{http_code}' -u "$RABBIT_USER:$RABBIT_PASSWORD" "${API_URL%/}/api/overview" || true)"
        [[ "$CODE" == "200" ]] && break
        sleep 1
    done
    [[ "$CODE" == "200" ]] || erreur "L'API ${API_URL} ne repond pas correctement (HTTP $CODE)."
    echo "API RabbitMQ OK (${API_URL})."
else
    echo "[INFO] curl absent : verification ignoree."
fi

echo
echo "RabbitMQ est pret. Vous pouvez lancer ./run.sh puis ../App/compile.sh"
