#!/usr/bin/env python3
"""Consume RabbitMQ patient lifecycle events and manage their QR codes."""

import json
import os
import shutil
import sys
import time
import ssl
from pathlib import Path

import pika
import qrcode
from dotenv import load_dotenv


def load_config(env_path=".env"):
    if not os.path.isfile(env_path):
        raise FileNotFoundError(f"Fichier de configuration introuvable : {env_path}")

    load_dotenv(dotenv_path=env_path, override=True)
    required = [
        "RABBITMQ_HOST",
        "RABBITMQ_USER",
        "RABBITMQ_PASSWORD",
        "RABBITMQ_VHOST",
        "RABBITMQ_QUEUE",
        "PATIENT_WEB_URL",
        "CDN_ROOT",
    ]
    missing = [key for key in required if not os.getenv(key, "").strip()]
    if missing:
        raise ValueError(f"Variables manquantes dans {env_path} : {', '.join(missing)}")

    queue = os.getenv("RABBITMQ_QUEUE", "").strip()
    if not queue.isascii() or not 1 <= len(queue) <= 123 \
            or not all(char.isalnum() or char in "._-" for char in queue):
        raise ValueError("RABBITMQ_QUEUE contient des caractères non autorisés.")

    web_url = os.getenv("PATIENT_WEB_URL", "").strip()
    if "{id}" not in web_url:
        raise ValueError("PATIENT_WEB_URL doit contenir le marqueur {id}.")

    try:
        port = int(os.getenv("RABBITMQ_PORT", "5672"))
    except ValueError as error:
        raise ValueError("RABBITMQ_PORT doit être un nombre.") from error
    if not 1 <= port <= 65535:
        raise ValueError("RABBITMQ_PORT doit être compris entre 1 et 65535.")

    return {
        "host": os.getenv("RABBITMQ_HOST", "").strip(),
        "port": port,
        "user": os.getenv("RABBITMQ_USER", "").strip(),
        "password": os.getenv("RABBITMQ_PASSWORD", ""),
        "vhost": os.getenv("RABBITMQ_VHOST", "").strip(),
        "queue": queue,
        "web_url": web_url,
        "cdn_root": os.getenv("CDN_ROOT", "").strip(),
        "overwrite": os.getenv("QR_OVERWRITE", "false").strip().lower() == "true",
        "tls": os.getenv("RABBITMQ_TLS", "false").strip().lower() == "true",
    }


def build_qr_path(cdn_root, patient_id):
    return Path(cdn_root) / str(patient_id) / "qrcode" / f"{patient_id}-qrcode.jpeg"


def generate_qr(content, out_path):
    out_path.parent.mkdir(parents=True, exist_ok=True)
    qr = qrcode.QRCode(
        version=None,
        error_correction=qrcode.constants.ERROR_CORRECT_M,
        box_size=10,
        border=4,
    )
    qr.add_data(content)
    qr.make(fit=True)
    image = qr.make_image(fill_color="black", back_color="white")
    image.save(out_path, format="JPEG", quality=90)


def patient_event_from_message(body):
    message = json.loads(body.decode("utf-8"))
    if not isinstance(message, dict):
        raise ValueError("Le message RabbitMQ doit être un objet JSON.")

    event_type = message.get("event_type")
    if event_type not in ("PATIENT_CREATED", "PATIENT_DELETED"):
        raise ValueError("Le type d'événement patient est invalide.")
    patient_id = message.get("patient_id")
    if isinstance(patient_id, bool):
        raise ValueError("L'identifiant patient est invalide.")
    if isinstance(patient_id, str) and patient_id.isdecimal():
        patient_id = int(patient_id)
    if not isinstance(patient_id, int) or not 1 <= patient_id <= 9223372036854775807:
        raise ValueError("L'identifiant patient est invalide.")
    return event_type, patient_id


def remove_patient_qr(cdn_root, patient_id):
    root = Path(cdn_root).resolve()
    patient_directory = root / str(patient_id)
    if not patient_directory.exists() and not patient_directory.is_symlink():
        return
    if patient_directory.is_symlink():
        raise ValueError(f"Le dossier QR du patient {patient_id} est un lien symbolique.")
    resolved_directory = patient_directory.resolve(strict=True)
    if resolved_directory.parent != root:
        raise ValueError(f"Le chemin QR du patient {patient_id} sort du dossier CDN.")
    shutil.rmtree(patient_directory)


def handle_message(channel, method, properties, body, config, connection):
    try:
        event_type, patient_id = patient_event_from_message(body)
    except (UnicodeDecodeError, ValueError) as error:
        print(f"[MESSAGE INVALIDE] {error}; déplacement vers la queue dead-letter.")
        channel.basic_nack(delivery_tag=method.delivery_tag, requeue=False)
        return

    if event_type == "PATIENT_DELETED":
        try:
            remove_patient_qr(config["cdn_root"], patient_id)
        except OSError as error:
            print(f"[STORAGE ERROR] suppression QR patient {patient_id}: {error}; nouvel essai dans 5 secondes.")
            connection.sleep(5)
            channel.basic_nack(delivery_tag=method.delivery_tag, requeue=True)
            return
        except ValueError as error:
            print(f"[PATH ERROR] patient {patient_id}: {error}; déplacement vers dead-letter.")
            channel.basic_nack(delivery_tag=method.delivery_tag, requeue=False)
            return
        print(f"[OK] QR du patient {patient_id} supprimé.")
        channel.basic_ack(delivery_tag=method.delivery_tag)
        return

    qr_path = build_qr_path(config["cdn_root"], patient_id)
    if qr_path.exists() and not config["overwrite"]:
        print(f"[SKIP] patient {patient_id}: le QR existe déjà.")
        channel.basic_ack(delivery_tag=method.delivery_tag)
        return

    content = config["web_url"].replace("{id}", str(patient_id))
    try:
        generate_qr(content, qr_path)
    except qrcode.exceptions.DataOverflowError as error:
        print(f"[QR ERROR] patient {patient_id}: {error}; déplacement vers dead-letter.")
        channel.basic_nack(delivery_tag=method.delivery_tag, requeue=False)
        return
    except OSError as error:
        print(f"[STORAGE ERROR] patient {patient_id}: {error}; nouvel essai dans 5 secondes.")
        connection.sleep(5)
        channel.basic_nack(delivery_tag=method.delivery_tag, requeue=True)
        return

    print(f"[OK] patient {patient_id}: QR généré dans {qr_path}")
    channel.basic_ack(delivery_tag=method.delivery_tag)


def connection_parameters(config):
    credentials = pika.PlainCredentials(config["user"], config["password"])
    options = {
        "host": config["host"],
        "port": config["port"],
        "virtual_host": config["vhost"],
        "credentials": credentials,
        "heartbeat": 60,
        "blocked_connection_timeout": 30,
        "socket_timeout": 5,
    }
    if config["tls"]:
        tls_context = ssl.create_default_context()
        options["ssl_options"] = pika.SSLOptions(tls_context, config["host"])
    return pika.ConnectionParameters(**options)


def consume(config):
    parameters = connection_parameters(config)
    queue = config["queue"]
    dead_queue = queue + ".dead"

    while True:
        connection = None
        try:
            print(f"[RABBITMQ] Connexion à {config['host']}:{config['port']}, queue={queue}")
            connection = pika.BlockingConnection(parameters)
            channel = connection.channel()
            channel.queue_declare(queue=dead_queue, durable=True)
            channel.queue_declare(
                queue=queue,
                durable=True,
                arguments={
                    "x-dead-letter-exchange": "",
                    "x-dead-letter-routing-key": dead_queue,
                },
            )
            channel.basic_qos(prefetch_count=1)
            channel.basic_consume(
                queue=queue,
                on_message_callback=lambda ch, method, properties, body:
                    handle_message(ch, method, properties, body, config, connection),
            )
            print("[RABBITMQ] En attente de nouveaux patients; Ctrl+C pour arrêter.")
            channel.start_consuming()
        except (pika.exceptions.AMQPConnectionError, OSError) as error:
            detail = str(error) or "aucun détail Pika"
            print(
                f"[RABBITMQ] Connexion perdue ({type(error).__name__}: {detail}). "
                "Vérifiez RabbitMQ, RABBITMQ_HOST, RABBITMQ_PORT et "
                "RABBITMQ_USER/RABBITMQ_PASSWORD."
            )
            print("[RABBITMQ] Nouvelle tentative dans 5 secondes.")
            time.sleep(5)
        finally:
            if connection is not None and connection.is_open:
                connection.close()


def main():
    env_path = sys.argv[1] if len(sys.argv) > 1 else ".env"
    try:
        config = load_config(env_path)
    except (FileNotFoundError, ValueError) as error:
        print(f"[CONFIG ERROR] {error}")
        return 1

    print(f"[CONFIG] Queue      = {config['queue']}")
    print(f"[CONFIG] QR URL     = {config['web_url']}")
    print(f"[CONFIG] CDN root   = {config['cdn_root']}")
    try:
        consume(config)
    except KeyboardInterrupt:
        print("\n[RABBITMQ] Worker arrêté.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
