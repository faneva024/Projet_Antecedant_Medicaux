-- ATTENTION : ce script supprime et recrée la base projet_sante.
-- Ne l'exécutez pas sur une base contenant des données à conserver.

DROP DATABASE IF EXISTS projet_sante;
CREATE DATABASE projet_sante
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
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

CREATE TABLE sexe (
    id INT NOT NULL AUTO_INCREMENT,
    libelle VARCHAR(30) NOT NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uq_sexe_libelle (libelle)
) ENGINE=InnoDB;

CREATE TABLE utilisateur (
    id BIGINT NOT NULL AUTO_INCREMENT,
    identifiant VARCHAR(100) NOT NULL,
    email VARCHAR(254) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role_id INT NOT NULL,
    nom VARCHAR(100),
    prenom VARCHAR(100),
    date_naissance DATE,
    telephone VARCHAR(20),
    adresse TEXT,
    sexe_id INT,
    PRIMARY KEY (id),
    UNIQUE KEY uq_utilisateur_identifiant (identifiant),
    UNIQUE KEY uq_utilisateur_email (email),
    KEY ix_utilisateur_role (role_id),
    CONSTRAINT fk_utilisateur_role
        FOREIGN KEY (role_id) REFERENCES role_utilisateur(id),
    CONSTRAINT fk_utilisateur_sexe
        FOREIGN KEY (sexe_id) REFERENCES sexe(id),
    CONSTRAINT chk_utilisateur_profile_by_role
        CHECK (
            (role_id = 1 AND nom IS NULL AND prenom IS NULL AND date_naissance IS NULL
                AND sexe_id IS NULL)
            OR
            (role_id = 2 AND nom IS NOT NULL AND prenom IS NOT NULL
                AND date_naissance IS NOT NULL AND sexe_id IS NOT NULL)
        )
) ENGINE=InnoDB;

CREATE TABLE qr_queue_outbox (
    id BIGINT NOT NULL AUTO_INCREMENT,
    patient_id BIGINT NOT NULL,
    event_type VARCHAR(20) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    published_at TIMESTAMP NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uq_qr_queue_outbox_patient_event (patient_id, event_type),
    KEY ix_qr_queue_outbox_pending (published_at, id),
    CONSTRAINT chk_qr_queue_outbox_event
        CHECK (event_type IN ('PATIENT_CREATED', 'PATIENT_DELETED'))
) ENGINE=InnoDB;

INSERT INTO role_utilisateur (id, code, libelle) VALUES
    (1, 'MEDECIN', 'Médecin'),
    (2, 'PATIENT', 'Patient');

INSERT INTO sexe (id, libelle) VALUES
    (1, 'Masculin'),
    (2, 'Féminin');

-- Comptes réservés aux tests locaux : le mot de passe des deux est
-- identique à l'identifiant. Changez-les avant tout autre usage.
INSERT INTO utilisateur
    (id, identifiant, email, password_hash, role_id, nom, prenom,
     date_naissance, telephone, adresse, sexe_id)
VALUES
    (1, 'medecin', 'medecin@gmail.com',
     'pbkdf2$310000$AAECAwQFBgcICQoLDA0ODw==$jtrDeFnTKIE91osz3AWr3F7DFDBZqMtAkW1Mkm2U7/8=',
     1, NULL, NULL, NULL, NULL, NULL, NULL),
    (2, 'patient', 'patient@gmail.com',
     'pbkdf2$310000$AAECAwQFBgcICQoLDA0ODw==$jo330IlUv9xRHnYI17iJRsCdf1vSaSi21mF02psRQ9U=',
     2, 'Rakoto', 'Jean', '1990-04-15', '0340000001', 'Antananarivo', 1);

INSERT INTO qr_queue_outbox (patient_id, event_type)
SELECT id, 'PATIENT_CREATED' FROM utilisateur
WHERE role_id = (SELECT id FROM role_utilisateur WHERE code = 'PATIENT');
