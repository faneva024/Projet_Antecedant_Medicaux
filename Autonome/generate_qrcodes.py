#!/usr/bin/env python3
"""
Script autonome :
  1. Appelle l'API getAll() des patients (HTTP GET)
  2. Pour chaque patient, génère un QR code (si absent)
  3. Le stocke dans C:/cdn/patient/{id}/qrcode/{id}-qrcode.jpeg

Configuration chargée depuis un fichier .env (python-dotenv).
"""

import os
import sys
import requests
import qrcode
from pathlib import Path
from dotenv import load_dotenv


# ----------------------------------------------------------------------
# Chargement de la configuration depuis .env
# ----------------------------------------------------------------------
def load_config(env_path: str = ".env") -> dict:
    if not os.path.isfile(env_path):
        raise FileNotFoundError(f"Fichier de config introuvable : {env_path}")

    # override=True : le .env prend le pas sur les variables d'env système
    load_dotenv(dotenv_path=env_path, override=True)

    required = ["API_PATIENTS_URL", "PATIENT_WEB_URL", "CDN_ROOT"]
    missing = [k for k in required if not os.getenv(k)]
    if missing:
        raise KeyError(f"Variables manquantes dans {env_path} : {', '.join(missing)}")

    return {
        "api_url":     os.getenv("API_PATIENTS_URL"),
        "web_url_tpl": os.getenv("PATIENT_WEB_URL"),
        "cdn_root":    os.getenv("CDN_ROOT"),
        "timeout":     int(os.getenv("HTTP_TIMEOUT", "10")),
        "overwrite":   os.getenv("QR_OVERWRITE", "false").strip().lower() == "true",
    }


# ----------------------------------------------------------------------
# Appel API : getAll()
# ----------------------------------------------------------------------
def fetch_patients(api_url: str, timeout: int) -> list:
    print(f"[API] GET {api_url}")
    r = requests.get(api_url, timeout=timeout)
    r.raise_for_status()
    data = r.json()
    # Tolérance : l'API peut renvoyer directement une liste,
    # ou un objet du type { "data": [...] } / { "patients": [...] }
    if isinstance(data, dict):
        data = data.get("data") or data.get("patients") or []
    return data


# ----------------------------------------------------------------------
# Construction du chemin du QR code
# ----------------------------------------------------------------------
def build_qr_path(cdn_root: str, patient_id) -> Path:
    return Path(cdn_root) / str(patient_id) / "qrcode" / f"{patient_id}-qrcode.jpeg"


# ----------------------------------------------------------------------
# Génération d'un QR code
# ----------------------------------------------------------------------
def generate_qr(content: str, out_path: Path) -> None:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    qr = qrcode.QRCode(
        version=None,
        error_correction=qrcode.constants.ERROR_CORRECT_M,
        box_size=10,
        border=4,
    )
    qr.add_data(content)
    qr.make(fit=True)
    img = qr.make_image(fill_color="black", back_color="white")
    img.save(out_path, format="JPEG", quality=90)


# ----------------------------------------------------------------------
# Programme principal
# ----------------------------------------------------------------------
def main():
    env_path = sys.argv[1] if len(sys.argv) > 1 else ".env"

    try:
        cfg = load_config(env_path)
    except (FileNotFoundError, KeyError) as e:
        print(f"[CONFIG ERROR] {e}")
        sys.exit(1)

    print(f"[CONFIG] API        = {cfg['api_url']}")
    print(f"[CONFIG] QR content = {cfg['web_url_tpl']}")
    print(f"[CONFIG] CDN root   = {cfg['cdn_root']}")
    print(f"[CONFIG] Timeout    = {cfg['timeout']}s\n")

    try:
        patients = fetch_patients(cfg["api_url"], cfg["timeout"])
    except requests.RequestException as e:
        print(f"[API ERROR] {e}")
        sys.exit(1)

    print(f"[API] {len(patients)} patient(s) récupéré(s)\n")

    created, skipped, errors = 0, 0, 0

    for p in patients:
        pid = p.get("id")
        if pid is None:
            print(f"[WARN] patient sans id : {p}")
            errors += 1
            continue

        qr_path = build_qr_path(cfg["cdn_root"], pid)

        # --- déjà présent → on saute, sauf si la configuration demande la mise à jour
        if qr_path.exists() and not cfg["overwrite"]:
            print(f"[SKIP] {pid} → {qr_path} existe déjà")
            skipped += 1
            continue

        # --- contenu encodé dans le QR code
        content = cfg["web_url_tpl"].replace("{id}", str(pid))

        try:
            generate_qr(content, qr_path)
            print(f"[OK]   {pid} → {qr_path}  ({content})")
            created += 1
        except Exception as e:
            print(f"[ERR]  {pid} → {e}")
            errors += 1

    print("\n=== Résumé ===")
    print(f"  créés   : {created}")
    print(f"  ignorés : {skipped}")
    print(f"  erreurs : {errors}")


if __name__ == "__main__":
    main()