#!/usr/bin/env python3
"""Check RabbitMQ credentials and connectivity from the local .env file."""

import pika

import generate_qrcodes


def main():
    config = generate_qrcodes.load_config(".env")
    connection = pika.BlockingConnection(
        generate_qrcodes.connection_parameters(config)
    )
    print("[OK] RabbitMQ est accessible et les identifiants sont valides.")
    connection.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
