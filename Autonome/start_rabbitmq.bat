@echo off
cd /d "%~dp0"

findstr /b /c:"RABBITMQ_PASSWORD=replace-with-a-strong-password" .env >nul
if not errorlevel 1 (
    echo [ERREUR] RABBITMQ_PASSWORD est encore la valeur exemple.
    echo Remplacez-la par un mot de passe reel dans Autonome\.env, puis relancez.
    exit /b 1
)

where docker >nul 2>&1
if errorlevel 1 (
    echo [ERREUR] Docker est introuvable. Installez Docker Desktop puis redemarrez.
    exit /b 1
)

docker info >nul 2>&1
if errorlevel 1 (
    echo [ERREUR] Docker Desktop n'est pas demarre.
    echo Demarrez Docker Desktop, attendez qu'il soit pret, puis relancez ce script.
    exit /b 1
)

docker compose --env-file .env up -d rabbitmq
if errorlevel 1 (
    echo [ERREUR] Impossible de demarrer RabbitMQ avec Docker Compose.
    exit /b 1
)

docker compose --env-file .env ps rabbitmq
