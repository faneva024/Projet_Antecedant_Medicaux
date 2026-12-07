#!/bin/bash

# Configuration des chemins
TOMCAT_HOME="/home/itu/apache-tomcat-10.1.28"
TOMCAT_WEBAPPS="$TOMCAT_HOME/webapps"
WAR_NAME="FrameworkTestApp.war"

SRC_DIR="src/main/java"
BUILD_DIR="build"
LIB_DIR="lib"
WEB_DIR="src/main/webapp"

echo "=== 1. Nettoyage et création des dossiers du build ==="
rm -rf $BUILD_DIR
rm -f $WAR_NAME
mkdir -p $BUILD_DIR/WEB-INF/classes
mkdir -p $BUILD_DIR/WEB-INF/lib

echo "=== 2. Compilation des classes Java ==="
# On inclut l'API Servlet de Tomcat et framework.jar pour la compilation
javac -d $BUILD_DIR/WEB-INF/classes \
      -cp "$TOMCAT_HOME/lib/servlet-api.jar:$LIB_DIR/*" \
      $(find $SRC_DIR -name "*.java" 2>/dev/null || true)

echo "=== 3. Copie du.jar dans le build ==="
cp $LIB_DIR/*.jar $BUILD_DIR/WEB-INF/lib/ 2>/dev/null || true

echo "=== 4. Copie de la configuration Web (web.xml) ==="
cp -r $WEB_DIR/WEB-INF/* $BUILD_DIR/WEB-INF/

echo "=== 5. Création du fichier .war ==="
cd $BUILD_DIR
jar -cf $WAR_NAME *
mv $WAR_NAME ..
cd ..

echo "=== 6. Arrêt de Tomcat ==="
$TOMCAT_HOME/bin/shutdown.sh 2>/dev/null || true
sleep 2

echo "=== 7. Nettoyage de l'ancien déploiement dans Tomcat ==="
rm -rf $TOMCAT_WEBAPPS/FrameworkTestApp
rm -f  $TOMCAT_WEBAPPS/$WAR_NAME

echo "=== 8. Déploiement du nouveau .war ==="
cp $WAR_NAME $TOMCAT_WEBAPPS/

echo "=== 9. Redémarrage de Tomcat ==="
$TOMCAT_HOME/bin/startup.sh

echo "Compilation terminer"
echo " Lien  : http://localhost:8080/FrameworkTestApp"