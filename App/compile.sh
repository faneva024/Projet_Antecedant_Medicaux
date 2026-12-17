#!/usr/bin/env bash
# Equivalent Linux de compil.bat : compile, construit le WAR et le deploie dans Tomcat.
# Usage : ./compile.sh
# Les fichiers sources (web.xml, application.xml) ne sont JAMAIS modifies : les valeurs
# propres a Linux (dossier des QR codes, utilisateur MySQL) sont appliquees uniquement
# sur la copie dans build/, donc Windows n'est pas impacte.
set -euo pipefail

APP_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$APP_DIR"
PROJECT_DIR="$(cd .. && pwd)"
CONFIG_LINUX="${CONFIG_LINUX:-$PROJECT_DIR/config_linux.env}"
AUTONOME_ENV="$PROJECT_DIR/Autonome/.env"

# lire_cle FICHIER CLE : valeur d'une ligne CLE=valeur (guillemets et fin de ligne Windows retires)
lire_cle() {
    local ligne
    ligne="$(grep -E "^[[:space:]]*$2[[:space:]]*=" "$1" 2>/dev/null | tail -n 1 || true)"
    ligne="${ligne#*=}"
    ligne="${ligne%$'\r'}"
    ligne="${ligne#"${ligne%%[![:space:]]*}"}"
    ligne="${ligne%"${ligne##*[![:space:]]}"}"
    ligne="${ligne%\"}"; ligne="${ligne#\"}"; ligne="${ligne%\'}"; ligne="${ligne#\'}"
    printf '%s' "$ligne"
}

erreur() { echo "ERREUR: $*" >&2; exit 1; }

[[ -f "$CONFIG_LINUX" ]] || erreur "Configuration introuvable : $CONFIG_LINUX
Creez-la : cp \"$PROJECT_DIR/config_linux.env.example\" \"$CONFIG_LINUX\" puis adaptez-la."
[[ -f "$AUTONOME_ENV" ]] || erreur "Fichier introuvable : $AUTONOME_ENV (configuration RabbitMQ partagee avec le worker)."

# Les variables d'environnement ont priorite sur config_linux.env.
TOMCAT_HOME="${TOMCAT_HOME:-$(lire_cle "$CONFIG_LINUX" TOMCAT_HOME)}"
APP_PORT="${APP_PORT:-$(lire_cle "$CONFIG_LINUX" APP_PORT)}"; APP_PORT="${APP_PORT:-8080}"
DB_NAME="${DB_NAME:-$(lire_cle "$CONFIG_LINUX" DB_NAME)}"; DB_NAME="${DB_NAME:-projet_sante}"
DB_USER="${DB_USER:-$(lire_cle "$CONFIG_LINUX" DB_USER)}"
DB_PASSWORD="${DB_PASSWORD:-$(lire_cle "$CONFIG_LINUX" DB_PASSWORD)}"
CDN_ROOT="$(lire_cle "$AUTONOME_ENV" CDN_ROOT)"

[[ -n "$TOMCAT_HOME" ]] || erreur "TOMCAT_HOME n'est pas defini dans $CONFIG_LINUX."
[[ -n "$DB_USER" && -n "$DB_PASSWORD" ]] || erreur "DB_USER et DB_PASSWORD sont requis dans $CONFIG_LINUX."
[[ "$DB_PASSWORD" =~ ^[A-Za-z0-9._@%+=:-]+$ ]] || erreur "DB_PASSWORD ne doit contenir que des lettres, chiffres et . _ @ % + = : -"
[[ "$DB_NAME" =~ ^[A-Za-z0-9_]+$ && "$DB_USER" =~ ^[A-Za-z0-9_]+$ ]] || erreur "DB_NAME et DB_USER : lettres, chiffres et _ uniquement."
[[ "$CDN_ROOT" == /* ]] || erreur "CDN_ROOT dans $AUTONOME_ENV doit etre un chemin absolu Linux (ex. /home/utilisateur/cdn/patient). Valeur actuelle : '${CDN_ROOT}'"
[[ "$CDN_ROOT" != *[\<\>\&\"]* ]] || erreur "CDN_ROOT contient un caractere interdit (< > & \")."
[[ -d "$TOMCAT_HOME" ]] || erreur "TOMCAT_HOME invalide : $TOMCAT_HOME"
[[ -f "$TOMCAT_HOME/lib/servlet-api.jar" ]] || erreur "servlet-api.jar introuvable dans $TOMCAT_HOME/lib (est-ce bien un dossier Tomcat 10 ?)"
command -v python3 >/dev/null 2>&1 || erreur "python3 est requis."

APP_CONTEXT="AntecedantMedical"
WAR_NAME="$APP_CONTEXT.war"
TOMCAT_WEBAPPS="$TOMCAT_HOME/webapps"
SRC_DIR="src/main/java"
BUILD_DIR="build"
LIB_DIR="lib"
WEB_DIR="src/main/webapp"
EXCLUDED_JARS=(
    "servlet-api.jar"
    "jakarta.servlet-api-6.0.0.jar"
    "spring-aop-6.1.12.jar"
    "spring-beans-6.1.12.jar"
    "spring-context-6.1.12.jar"
    "spring-core-6.1.12.jar"
    "spring-jcl-6.1.12.jar"
    "spring-web-6.1.12.jar"
    "spring-expression-6.0.11.jar"
)

[[ -d "$SRC_DIR" && -d "$WEB_DIR" ]] || erreur "Structure projet invalide (src/main/java ou src/main/webapp absent)."

# framework.jar est compile en Java 21 : javac ET le java de Tomcat doivent etre en version 21 ou plus.
JAVA_CMD="java"; JAVAC_CMD="javac"
if [[ -n "${JAVA_HOME:-}" ]]; then JAVA_CMD="$JAVA_HOME/bin/java"; JAVAC_CMD="$JAVA_HOME/bin/javac"; fi
command -v "$JAVAC_CMD" >/dev/null 2>&1 || erreur "javac introuvable : installez un JDK 21 (sudo apt install openjdk-21-jdk)."
command -v jar >/dev/null 2>&1 || [[ -n "${JAVA_HOME:-}" && -x "$JAVA_HOME/bin/jar" ]] || erreur "La commande jar est introuvable (JDK incomplet)."
JAVAC_MAJOR="$("$JAVAC_CMD" -version 2>&1 | sed -E 's/^javac ([0-9]+).*/\1/')"
JAVA_MAJOR="$("$JAVA_CMD" -version 2>&1 | sed -n '1s/.*version "\([0-9]*\).*/\1/p')"
if [[ ! "$JAVAC_MAJOR" =~ ^[0-9]+$ || "$JAVAC_MAJOR" -lt 21 || ! "$JAVA_MAJOR" =~ ^[0-9]+$ || "$JAVA_MAJOR" -lt 21 ]]; then
    erreur "Java 21 ou plus requis (javac=$JAVAC_MAJOR, java=$JAVA_MAJOR).
framework.jar est compile en Java 21 (class version 65).
Installez un JDK 21 et/ou definissez JAVA_HOME, par exemple :
  export JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64"
fi

jar_exclu() {
    local nom="$1" exclu
    for exclu in "${EXCLUDED_JARS[@]}"; do
        [[ "$nom" == "$exclu" ]] && return 0
    done
    return 1
}

echo "=== 1. Arret de Tomcat ==="
chmod +x "$TOMCAT_HOME"/bin/*.sh 2>/dev/null || true
"$TOMCAT_HOME/bin/shutdown.sh" >/dev/null 2>&1 || true
# Attente de l'arret reel du processus (30 s maximum).
for _ in $(seq 1 30); do
    pgrep -f "Dcatalina.base=$TOMCAT_HOME( |$)" >/dev/null 2>&1 || break
    sleep 1
done
if pgrep -f "Dcatalina.base=$TOMCAT_HOME( |$)" >/dev/null 2>&1; then
    echo "AVERTISSEMENT: Tomcat tourne encore apres 30 s ; arretez-le manuellement si le deploiement echoue."
fi

echo "=== 2. Nettoyage complet ==="
rm -rf "$BUILD_DIR"
rm -f "$WAR_NAME"
rm -rf "${TOMCAT_WEBAPPS:?}/$APP_CONTEXT" "${TOMCAT_WEBAPPS:?}/FrameworkTestApp"
rm -f "$TOMCAT_WEBAPPS/$WAR_NAME"
rm -rf "$TOMCAT_HOME/work/Catalina/localhost/$APP_CONTEXT"
mkdir -p "$BUILD_DIR/WEB-INF/classes" "$BUILD_DIR/WEB-INF/lib"

echo "=== 3. Compilation des classes Java ==="
mapfile -d '' JAVA_FILES < <(find "$SRC_DIR" -type f -name "*.java" -print0)
[[ ${#JAVA_FILES[@]} -gt 0 ]] || erreur "Aucun fichier source Java trouve. Deploiement annule."

CLASSPATH="$TOMCAT_HOME/lib/servlet-api.jar"
for jar in "$LIB_DIR"/*.jar; do
    [[ -e "$jar" ]] || continue
    jar_exclu "$(basename "$jar")" || CLASSPATH="$CLASSPATH:$jar"
done
if ! "$JAVAC_CMD" --release 17 -parameters -d "$BUILD_DIR/WEB-INF/classes" -cp "$CLASSPATH" "${JAVA_FILES[@]}"; then
    erreur "La compilation Java a echoue. Deploiement annule."
fi

echo "=== 4. Copie des JAR compatibles (sans API Servlet ni anciennes versions Spring) ==="
for jar in "$LIB_DIR"/*.jar; do
    [[ -e "$jar" ]] || continue
    jar_exclu "$(basename "$jar")" || cp "$jar" "$BUILD_DIR/WEB-INF/lib/"
done

echo "=== 5. Copie des ressources Web et adaptation Linux (copie dans build/ uniquement) ==="
cp -a "$WEB_DIR"/. "$BUILD_DIR"/
CDN_ROOT="$CDN_ROOT" DB_NAME="$DB_NAME" DB_USER="$DB_USER" DB_PASSWORD="$DB_PASSWORD" \
python3 - "$BUILD_DIR/WEB-INF/web.xml" "$BUILD_DIR/WEB-INF/application.xml" <<'PY'
import os
import re
import sys

def attribut_xml(valeur):
    return valeur.replace("&", "&amp;").replace("<", "&lt;").replace('"', "&quot;")

def remplacer(chemin, motif, remplacement, nom):
    with open(chemin, encoding="utf-8", newline="") as fichier:
        contenu = fichier.read()
    nouveau, nombre = re.subn(motif, lambda m: m.group(1) + remplacement + m.group(2), contenu)
    if nombre != 1:
        sys.exit(f"ERREUR: '{nom}' introuvable dans {chemin} (trouve {nombre} fois, 1 attendu).")
    with open(chemin, "w", encoding="utf-8", newline="") as fichier:
        fichier.write(nouveau)

web_xml, application_xml = sys.argv[1], sys.argv[2]
remplacer(web_xml,
          r"(<param-name>qrCodeRoot</param-name>\s*<param-value>)[^<]*(</param-value>)",
          os.environ["CDN_ROOT"], "qrCodeRoot")
base = os.environ["DB_NAME"]
remplacer(application_xml, r'(name="url"\s+value=")[^"]*(")',
          f"jdbc:mysql://localhost:3306/{base}", "url")
remplacer(application_xml, r'(name="username"\s+value=")[^"]*(")',
          attribut_xml(os.environ["DB_USER"]), "username")
remplacer(application_xml, r'(name="password"\s+value=")[^"]*(")',
          attribut_xml(os.environ["DB_PASSWORD"]), "password")
PY
mkdir -p "$CDN_ROOT"

echo "=== 6. Creation du fichier .war ==="
JAR_CMD="jar"; [[ -n "${JAVA_HOME:-}" && -x "$JAVA_HOME/bin/jar" ]] && JAR_CMD="$JAVA_HOME/bin/jar"
( cd "$BUILD_DIR" && "$JAR_CMD" -cf "../$WAR_NAME" . )

echo "=== 7. Deploiement dans Tomcat ==="
cp "$WAR_NAME" "$TOMCAT_WEBAPPS/"

echo "=== 8. Redemarrage de Tomcat ==="
# L'application Java lit la configuration RabbitMQ partagee avec le worker.
export RABBITMQ_CONFIG_FILE="$AUTONOME_ENV"
"$TOMCAT_HOME/bin/startup.sh"

if command -v curl >/dev/null 2>&1; then
    echo -n "Attente du demarrage de l'application"
    for _ in $(seq 1 60); do
        if curl -s -o /dev/null "http://localhost:$APP_PORT/$APP_CONTEXT/login"; then
            echo " : prete."
            break
        fi
        echo -n "."
        sleep 1
    done
fi

echo
echo "Compilation et deploiement termines !"
echo "Lien : http://localhost:$APP_PORT/$APP_CONTEXT"
