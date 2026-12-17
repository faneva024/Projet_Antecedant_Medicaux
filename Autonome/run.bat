@echo off
cd /d "%~dp0"

set "PYTHON=C:\Users\AK\AppData\Local\Programs\Python\Python314\python.exe"

if not exist "%PYTHON%" (
    echo [ERREUR] Python introuvable : %PYTHON%
    pause
    exit /b 1
)

echo ========================================
echo   ECOUTE RABBITMQ - QR CODES PATIENTS
echo ========================================

"%PYTHON%" -u generate_qrcodes.py %*

echo.
echo ========================================
echo   FIN DU TRAITEMENT
echo ========================================
pause