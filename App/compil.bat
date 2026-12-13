@echo off
setlocal enabledelayedexpansion

set "APP_DIR=%~dp0"
cd /d "%APP_DIR%"

set "PATH=%PATH%;%SystemRoot%\System32;%SystemRoot%"

:: ==============================
:: Configuration des chemins
:: ==============================
set "TOMCAT_HOME=D:\FANEVA\apache-tomcat-10.0.16"
set "CATALINA_HOME=%TOMCAT_HOME%"
set "TOMCAT_WEBAPPS=%TOMCAT_HOME%\webapps"
set "APP_CONTEXT=AntecedantMedical"
set "WAR_NAME=%APP_CONTEXT%.war"

set "SRC_DIR=src\main\java"
set "BUILD_DIR=build"
set "LIB_DIR=lib"
set "WEB_DIR=src\main\webapp"
set "EXCLUDED_JARS=servlet-api.jar jakarta.servlet-api-6.0.0.jar spring-aop-6.1.12.jar spring-beans-6.1.12.jar spring-context-6.1.12.jar spring-core-6.1.12.jar spring-jcl-6.1.12.jar spring-web-6.1.12.jar spring-expression-6.0.11.jar"

:: L'application Java lit la configuration RabbitMQ partagee avec le worker.
set "AUTONOME_ENV=%APP_DIR%..\Autonome\.env"
if not exist "%AUTONOME_ENV%" (
    echo ERREUR : fichier de configuration introuvable : "%AUTONOME_ENV%"
    exit /b 1
)
set "RABBITMQ_CONFIG_FILE=%AUTONOME_ENV%"

echo === 1. Arret de Tomcat (Obligatoire avant nettoyage sous Windows) ===
call "%TOMCAT_HOME%\bin\shutdown.bat" >nul 2>&1
echo Attente de la liberation des verrous de fichiers...
timeout /t 5 /nobreak >nul

echo === 2. Nettoyage complet ===
if exist "%BUILD_DIR%" rmdir /s /q "%BUILD_DIR%"
if exist "%WAR_NAME%" del /f /q "%WAR_NAME%"
if exist "%TOMCAT_WEBAPPS%\%APP_CONTEXT%" rmdir /s /q "%TOMCAT_WEBAPPS%\%APP_CONTEXT%"
if exist "%TOMCAT_WEBAPPS%\%WAR_NAME%" del /f /q "%TOMCAT_WEBAPPS%\%WAR_NAME%"
if exist "%TOMCAT_WEBAPPS%\FrameworkTestApp" rmdir /s /q "%TOMCAT_WEBAPPS%\FrameworkTestApp"

mkdir "%BUILD_DIR%\WEB-INF\classes"
mkdir "%BUILD_DIR%\WEB-INF\lib"

echo === 3. Compilation des classes Java ===
if exist sources.txt del /f /q sources.txt
for /r "%SRC_DIR%" %%f in (*.java) do echo %%f >> sources.txt

if not exist sources.txt (
    echo ERREUR : Aucun fichier source Java trouve. Deploiement annule.
    exit /b 1
) else (
    set "CLASSPATH=%TOMCAT_HOME%\lib\servlet-api.jar"
    for %%f in ("%LIB_DIR%\*.jar") do (
        set "SKIP_JAR="
        for %%x in (%EXCLUDED_JARS%) do (
            if /I "%%~nxf"=="%%x" set "SKIP_JAR=1"
        )
        if not defined SKIP_JAR set "CLASSPATH=!CLASSPATH!;%%f"
    )

    javac --release 17 -parameters -d "%BUILD_DIR%\WEB-INF\classes" ^
          -cp "!CLASSPATH!" ^
          @sources.txt
    if errorlevel 1 (
        del /f /q sources.txt
        echo ERREUR : La compilation Java a echoue. Deploiement annule.
        exit /b 1
    )
    del /f /q sources.txt
)

echo === 4. Copie des JAR compatibles (sans API Servlet ni anciennes versions Spring) ===
if exist "%LIB_DIR%\*.jar" (
    for %%f in ("%LIB_DIR%\*.jar") do (
        set "SKIP_JAR="
        for %%x in (%EXCLUDED_JARS%) do (
            if /I "%%~nxf"=="%%x" set "SKIP_JAR=1"
        )
        if not defined SKIP_JAR copy /y "%%f" "%BUILD_DIR%\WEB-INF\lib\" >nul
    )
)

echo === 5. Copie de l'intégralité des ressources Web ===
xcopy /s /e /y "%WEB_DIR%\*" "%BUILD_DIR%\" >nul

echo === 6. Creation du fichier .war ===
cd "%BUILD_DIR%"
jar -cf "%WAR_NAME%" *
move /y "%WAR_NAME%" ..\ >nul
cd ..

echo === 7. Deploiement dans Tomcat ===
copy /y "%WAR_NAME%" "%TOMCAT_WEBAPPS%\" >nul

echo === 8. Redemarrage de Tomcat ===
call "%TOMCAT_HOME%\bin\startup.bat"

echo.
echo Compilation et deploiement termines !
echo Lien : http://localhost:8080/AntecedantMedical
endlocal