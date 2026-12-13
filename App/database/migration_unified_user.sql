-- Migration de l'ancien schema utilisateur + patient vers utilisateur unique.
-- Faites une sauvegarde de la base avant execution.
-- Les anciens patients sans compte recoivent un compte temporaire non connectable.
USE projet_sante;

CREATE TABLE role_utilisateur (
    id INT NOT NULL AUTO_INCREMENT,
    code VARCHAR(20) NOT NULL,
    libelle VARCHAR(50) NOT NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uq_role_utilisateur_code (code),
    CONSTRAINT chk_role_utilisateur_code
        CHECK (code IN ('MEDECIN', 'PATIENT'))
) ENGINE=InnoDB;

INSERT INTO role_utilisateur (id, code, libelle) VALUES
    (1, 'MEDECIN', 'Médecin'),
    (2, 'PATIENT', 'Patient');

ALTER TABLE utilisateur
    ADD COLUMN role_id INT NULL,
    ADD COLUMN nom VARCHAR(100) NULL,
    ADD COLUMN prenom VARCHAR(100) NULL,
    ADD COLUMN date_naissance DATE NULL,
    ADD COLUMN telephone VARCHAR(20) NULL,
    ADD COLUMN adresse TEXT NULL,
    ADD COLUMN sexe_id INT NULL,
    ADD KEY ix_utilisateur_role (role_id);

UPDATE utilisateur u
JOIN role_utilisateur r ON r.code = u.role_name
SET u.role_id = r.id;

-- Compatibilite avec les anciens comptes de demonstration qui stockaient le
-- mot de passe en clair. Les autres mots de passe non haches sont desactives.
UPDATE utilisateur
SET password_hash = CASE
    WHEN identifiant = 'medecin' AND password_hash = 'medecin'
        THEN 'pbkdf2$310000$AAECAwQFBgcICQoLDA0ODw==$jtrDeFnTKIE91osz3AWr3F7DFDBZqMtAkW1Mkm2U7/8='
    WHEN identifiant = 'patient' AND password_hash = 'patient'
        THEN 'pbkdf2$310000$AAECAwQFBgcICQoLDA0ODw==$jo330IlUv9xRHnYI17iJRsCdf1vSaSi21mF02psRQ9U='
    WHEN password_hash LIKE 'pbkdf2$%' THEN password_hash
    ELSE 'disabled$legacy_password_reset_required'
END;

UPDATE utilisateur u
JOIN patient p ON p.utilisateur_id = u.id
SET u.nom = p.nom,
    u.prenom = p.prenom,
    u.date_naissance = p.date_naissance,
    u.telephone = p.telephone,
    u.adresse = p.adresse,
    u.sexe_id = p.sexe_id;

INSERT INTO utilisateur
    (identifiant, email, password_hash, role_name, role_id, nom, prenom,
     date_naissance, telephone, adresse, sexe_id)
SELECT CONCAT('legacy_patient_', p.id),
       CONCAT('legacy_patient_', p.id, '@invalid.local'),
       'disabled$legacy_account_requires_doctor_setup',
       'PATIENT',
       (SELECT id FROM role_utilisateur WHERE code = 'PATIENT'),
       p.nom, p.prenom, p.date_naissance, p.telephone, p.adresse, p.sexe_id
FROM patient p
WHERE p.utilisateur_id IS NULL;

ALTER TABLE utilisateur
    MODIFY COLUMN role_id INT NOT NULL,
    DROP CHECK chk_utilisateur_role,
    DROP COLUMN role_name,
    ADD CONSTRAINT fk_utilisateur_role
        FOREIGN KEY (role_id) REFERENCES role_utilisateur(id),
    ADD CONSTRAINT fk_utilisateur_sexe
        FOREIGN KEY (sexe_id) REFERENCES sexe(id);

DROP TABLE patient;
