#!/usr/bin/env bash
# Equivalent Linux de run.bat : ecoute RabbitMQ et gere les QR codes des patients.
# Usage : ./run.sh [--regenerate] [fichier_env]
#   --regenerate : regenere tous les QR codes existants (sinon : seulement si l'adresse a change)
# Le worker tourne dans un environnement virtuel (.venv) : aucun paquet systeme n'est modifie.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

OPTIONS=()
ENV_FILE=".env"
for argument in "$@"; do
    case "$argument" in
        --*) OPTIONS+=("$argument") ;;
        *)   ENV_FILE="$argument" ;;
    esac
done

echo "========================================"
echo "  ECOUTE RABBITMQ - QR CODES PATIENTS"
echo "========================================"

if [[ ! -f "$SCRIPT_DIR/generate_qrcodes.py" ]]; then
    echo "[ERREUR] Fichier introuvable : $SCRIPT_DIR/generate_qrcodes.py"
    exit 1
fi
if [[ ! -f "$SCRIPT_DIR/$ENV_FILE" && ! -f "$ENV_FILE" ]]; then
    echo "[ERREUR] Fichier de configuration introuvable : $ENV_FILE"
    echo "Usage : ./run.sh [--regenerate] [fichier_env]"
    exit 1
fi

if [[ -n "${PYTHON_BIN:-}" ]]; then
    # Interpreteur impose par l'utilisateur : on ne cree pas d'environnement virtuel.
    PYTHON="$PYTHON_BIN"
    [[ -x "$PYTHON" ]] || { echo "[ERREUR] PYTHON_BIN introuvable ou non executable : $PYTHON"; exit 1; }
else
    if ! command -v python3 >/dev/null 2>&1; then
        echo "[ERREUR] python3 introuvable : sudo apt install python3 python3-venv"
        exit 1
    fi
    if [[ ! -x "$SCRIPT_DIR/.venv/bin/python" ]]; then
        echo "[INFO] Creation de l'environnement virtuel .venv ..."
        if ! python3 -m venv "$SCRIPT_DIR/.venv"; then
            rm -rf "$SCRIPT_DIR/.venv"
            echo "[ERREUR] Impossible de creer .venv : sudo apt install python3-venv"
            exit 1
        fi
    fi
    PYTHON="$SCRIPT_DIR/.venv/bin/python"
fi

echo "[INFO] Python : $PYTHON"
echo "[INFO] Config : $ENV_FILE"

if ! "$PYTHON" -c "import pika, qrcode, PIL, dotenv" >/dev/null 2>&1; then
    echo "[INFO] Installation des dependances (requirements.txt) ..."
    "$PYTHON" -m pip install --quiet -r "$SCRIPT_DIR/requirements.txt"
fi

STATUS=0
"$PYTHON" -u "$SCRIPT_DIR/generate_qrcodes.py" "$ENV_FILE" ${OPTIONS[@]+"${OPTIONS[@]}"} || STATUS=$?

echo
echo "========================================"
echo "  FIN DU TRAITEMENT"
echo "========================================"
exit "$STATUS"
