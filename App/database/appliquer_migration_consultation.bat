@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"

:: ==============================
:: Configuration (adapter si besoin)
:: ==============================
set "MYSQL_DIR=C:\xampp\mysql\bin"
set "DB_USER=root"
:: Si l'utilisateur a un mot de passe, remplacez par : set "PWD_OPT=-p" (le mot de passe sera demande)
set "PWD_OPT="
set "SQL_FILE=base.sql"
:: Dossier des QR codes (CDN_ROOT du worker et qrCodeRoot du web.xml)
set "QR_ROOT=C:\cdn\patient"

if not exist "%MYSQL_DIR%\mysql.exe" (
    echo ERREUR : mysql.exe introuvable dans "%MYSQL_DIR%". Corrigez MYSQL_DIR dans ce script.
    exit /b 1
)
if not exist "%SQL_FILE%" (
    echo ERREUR : fichier "%SQL_FILE%" introuvable.
    exit /b 1
)

echo ============================================================
echo  REINITIALISATION COMPLETE de la base projet_sante
echo  Toutes les donnees actuelles seront SUPPRIMEES, puis
echo  remplacees par les donnees de test (2 medecins, 5 patients).
echo  Les anciens QR codes de "%QR_ROOT%" seront aussi supprimes.
echo ============================================================
set /p "CONFIRM=Tapez OUI (en majuscules) pour continuer : "
if not "%CONFIRM%"=="OUI" (
    echo Annule. Rien n'a ete modifie.
    exit /b 1
)

echo.
echo === 1. Recreation de la base ===
"%MYSQL_DIR%\mysql.exe" -u %DB_USER% %PWD_OPT% --default-character-set=utf8mb4 < "%SQL_FILE%"
if errorlevel 1 (
    echo ERREUR : la reinitialisation de la base a echoue.
    exit /b 1
)

echo === 2. Nettoyage des anciens QR codes ===
if exist "%QR_ROOT%\" (
    :: On ne supprime que les sous-dossiers dont le nom est un numero de patient.
    for /d %%D in ("%QR_ROOT%\*") do (
        echo %%~nxD| findstr /r "^[0-9][0-9]*$" >nul
        if not errorlevel 1 rmdir /s /q "%%D"
    )
    echo Anciens QR codes supprimes.
) else (
    echo Dossier "%QR_ROOT%" absent : rien a nettoyer.
)

echo.
echo Base reinitialisee.
echo Pour que les QR codes soient regeneres, verifiez que Tomcat et le worker
echo Python (Autonome\run.bat) sont lances. Si Tomcat tournait avant la
echo reinitialisation, deconnectez-vous ou redemarrez-le (anciennes sessions).
endlocal