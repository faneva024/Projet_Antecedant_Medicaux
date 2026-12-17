#!/usr/bin/env bash
# Installe les programmes necessaires sous Debian / Ubuntu (a lancer UNE fois).
# Usage : sudo ./installer_dependances_linux.sh
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "[ERREUR] Lancez ce script avec sudo : sudo ./installer_dependances_linux.sh"
    exit 1
fi
if ! command -v apt-get >/dev/null 2>&1; then
    echo "[ERREUR] apt-get introuvable : ce script est prevu pour Debian/Ubuntu."
    exit 1
fi

echo "=== 1. Installation des paquets ==="
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y \
    openjdk-21-jdk \
    mariadb-server \
    apache2 libapache2-mod-php php-mysql \
    python3 python3-venv python3-pip \
    rabbitmq-server \
    curl

echo "=== 2. Demarrage automatique des services ==="
if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
    systemctl enable --now mariadb apache2 rabbitmq-server
else
    echo "[INFO] systemd absent : demarrez mariadb, apache2 et rabbitmq-server manuellement."
fi

echo "=== 3. Verification ==="
echo "Java    : $(javac -version 2>&1)"
echo "Python  : $(python3 --version 2>&1)"
echo "PHP     : $(php -v | head -n 1)"
echo
echo "Tomcat 10.x n'est pas installe par ce script : telechargez l'archive"
echo "(tar.gz) sur tomcat.apache.org, decompressez-la et renseignez TOMCAT_HOME"
echo "dans config_linux.env."
echo "Etape suivante : cp config_linux.env.example config_linux.env"
