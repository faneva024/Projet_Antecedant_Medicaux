# Installation sous Linux (Debian / Ubuntu)

Ces scripts remplacent les `.bat` Windows. Ils ne modifient AUCUN fichier source :
les reglages propres a Linux sont appliques uniquement sur la copie `build/` (Java)
et dans la configuration Apache (PHP). Windows continue de fonctionner a l'identique.

## Premiere installation (dans cet ordre)
1. `sudo ./installer_dependances_linux.sh`   (JDK 21, MariaDB, Apache+PHP, Python, RabbitMQ)
2. Telechargez Tomcat 10.x (tar.gz), decompressez-le, puis :
   `cp config_linux.env.example config_linux.env` et renseignez `TOMCAT_HOME`, `DB_PASSWORD`.
3. Dans `Autonome/.env` : `CDN_ROOT` doit etre un chemin Linux absolu
   (ex. `/home/utilisateur/cdn/patient`), et `PATIENT_WEB_URL` utilise `{host}`.
4. `Autonome/configurer_rabbitmq.sh`          (plugin de gestion + utilisateur, sans Docker)
5. `App/database/reinitialiser_base.sh`       (base, utilisateur MySQL, donnees de test)
6. `App/compile.sh`                           (compile, construit le WAR, redemarre Tomcat)
7. `AntecedantMedicalPHP/deployer_php.sh`     (page PHP sous Apache)
8. `Autonome/run.sh`                          (worker QR : laissez ce terminal ouvert)

## Au quotidien
- Modification du code Java : `App/compile.sh`
- Modification de la page PHP : `AntecedantMedicalPHP/deployer_php.sh`
- Changement de wifi : relancer `Autonome/run.sh` (les QR existants sont regeneres)
- Forcer la regeneration des QR : `Autonome/run.sh --regenerate`
- Remise a zero des donnees de test : `App/database/reinitialiser_base.sh`

Si vous modifiez ces fichiers sous Windows, enregistrez-les avec des fins de ligne
LF (et non CRLF), sinon Bash affichera des erreurs du type `\r: commande introuvable`.
