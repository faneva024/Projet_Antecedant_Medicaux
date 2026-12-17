-- ============================================================================
-- base.sql : creation COMPLETE et REINITIALISATION de la base projet_sante
-- ============================================================================
-- ATTENTION : ce script SUPPRIME la base projet_sante puis la recree entierement
-- (structure + donnees de test). Toutes les donnees existantes sont perdues.
-- Ne l'executez jamais sur une base contenant des donnees a conserver.
--
-- Usage : App\database\reinitialiser_base.bat   (ou mysql -u root < base.sql)
--
-- Comptes de TEST (changez les mots de passe avant tout autre usage) :
--   Medecins (mot de passe : Medecin2026!)
--     hery.rasolofo@gmail.com            Dr Hery Rasolofo
--     volatiana.rakotomalala@gmail.com   Dr Volatiana Rakotomalala
--   Patients (mot de passe : Patient2026!)
--     jean.rakoto@gmail.com              Jean Rakoto
--     lalaina.randrianarisoa@gmail.com   Lalaina Randrianarisoa
--     tiana.andrianaivo@gmail.com        Tiana Andrianaivo
--     mamy.razafindrakoto@gmail.com      Mamy Razafindrakoto
--     fara.ravelonarivo@gmail.com        Fara Ravelonarivo
-- ============================================================================

DROP DATABASE IF EXISTS projet_sante;
CREATE DATABASE projet_sante
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE projet_sante;

-- ---------------------------------------------------------------------------
-- Referentiels
-- ---------------------------------------------------------------------------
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

-- ---------------------------------------------------------------------------
-- Utilisateurs (medecins et patients) : meme structure, tous les champs
-- d'identite sont obligatoires pour les deux roles.
-- ---------------------------------------------------------------------------
CREATE TABLE utilisateur (
    id BIGINT NOT NULL AUTO_INCREMENT,
    email VARCHAR(254) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role_id INT NOT NULL,
    nom VARCHAR(100) NOT NULL,
    prenom VARCHAR(100) NOT NULL,
    date_naissance DATE NOT NULL,
    telephone VARCHAR(20),
    adresse TEXT,
    sexe_id INT NOT NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uq_utilisateur_email (email),
    KEY ix_utilisateur_role (role_id),
    CONSTRAINT fk_utilisateur_role
        FOREIGN KEY (role_id) REFERENCES role_utilisateur(id),
    CONSTRAINT fk_utilisateur_sexe
        FOREIGN KEY (sexe_id) REFERENCES sexe(id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------------
-- File d'evenements QR (lue par l'application, publiee vers RabbitMQ)
-- ---------------------------------------------------------------------------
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

-- ---------------------------------------------------------------------------
-- Catalogue des medicaments
-- ---------------------------------------------------------------------------
CREATE TABLE medicament (
    id INT NOT NULL AUTO_INCREMENT,
    nom VARCHAR(150) NOT NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uq_medicament_nom (nom)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------------
-- Consultation : un patient vu par un medecin (aucun controle de valeur)
-- ---------------------------------------------------------------------------
CREATE TABLE consultation (
    id BIGINT NOT NULL AUTO_INCREMENT,
    patient_id BIGINT NOT NULL,
    medecin_id BIGINT NOT NULL,
    date_consultation TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    tension_systolique INT NOT NULL,
    tension_diastolique INT NOT NULL,
    poids DECIMAL(5,1) NOT NULL,
    temperature DECIMAL(4,1) NOT NULL,
    bpm INT NOT NULL,
    PRIMARY KEY (id),
    KEY ix_consultation_patient (patient_id, date_consultation),
    KEY ix_consultation_medecin (medecin_id),
    CONSTRAINT fk_consultation_patient
        FOREIGN KEY (patient_id) REFERENCES utilisateur(id) ON DELETE CASCADE,
    CONSTRAINT fk_consultation_medecin
        FOREIGN KEY (medecin_id) REFERENCES utilisateur(id)
) ENGINE=InnoDB;

-- Ordonnance : au plus une par consultation.
CREATE TABLE ordonnance (
    id BIGINT NOT NULL AUTO_INCREMENT,
    consultation_id BIGINT NOT NULL,
    date_creation TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_ordonnance_consultation (consultation_id),
    CONSTRAINT fk_ordonnance_consultation
        FOREIGN KEY (consultation_id) REFERENCES consultation(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Lignes de l'ordonnance : un medicament, sa posologie et sa duree.
CREATE TABLE ordonnance_ligne (
    id BIGINT NOT NULL AUTO_INCREMENT,
    ordonnance_id BIGINT NOT NULL,
    medicament_id INT NOT NULL,
    matin INT NOT NULL DEFAULT 0,
    midi INT NOT NULL DEFAULT 0,
    soir INT NOT NULL DEFAULT 0,
    duree_jours INT NOT NULL,
    PRIMARY KEY (id),
    KEY ix_ordonnance_ligne_ordonnance (ordonnance_id),
    CONSTRAINT fk_ordonnance_ligne_ordonnance
        FOREIGN KEY (ordonnance_id) REFERENCES ordonnance(id) ON DELETE CASCADE,
    CONSTRAINT fk_ordonnance_ligne_medicament
        FOREIGN KEY (medicament_id) REFERENCES medicament(id)
) ENGINE=InnoDB;

-- ===========================================================================
-- DONNEES DE TEST
-- ===========================================================================
INSERT INTO role_utilisateur (id, code, libelle) VALUES
    (1, 'MEDECIN', 'Médecin'),
    (2, 'PATIENT', 'Patient');

INSERT INTO sexe (id, libelle) VALUES
    (1, 'Masculin'),
    (2, 'Féminin');

INSERT INTO medicament (nom) VALUES
    ('Paracétamol 500 mg'),
    ('Paracétamol 1 g'),
    ('Ibuprofène 400 mg'),
    ('Amoxicilline 500 mg'),
    ('Amoxicilline + acide clavulanique 1 g'),
    ('Métronidazole 500 mg'),
    ('Ciprofloxacine 500 mg'),
    ('Artéméther + luméfantrine'),
    ('Sels de réhydratation orale (SRO)'),
    ('Oméprazole 20 mg'),
    ('Cétirizine 10 mg'),
    ('Salbutamol (inhalateur)'),
    ('Vitamine C 500 mg'),
    ('Fer + acide folique'),
    ('Métformine 500 mg'),
    ('Amlodipine 5 mg');

-- 2 medecins (id 1 et 2) : mot de passe Medecin2026!
INSERT INTO utilisateur
    (id, email, password_hash, role_id, nom, prenom,
     date_naissance, telephone, adresse, sexe_id)
VALUES
    (1, 'hery.rasolofo@gmail.com',
     'pbkdf2$310000$SdTPQnJiVsJQgcHL3ZZGgg==$COt8IDeBZ7sHDkdsVpNArqNae5i+i3uDNgbXz8JKuCQ=',
     1, 'Rasolofo', 'Hery', '1978-03-14', '034 11 222 33',
     'Lot IIA 27 Ankadifotsy, Antananarivo 101', 1),
    (2, 'volatiana.rakotomalala@gmail.com',
     'pbkdf2$310000$yAsb+ee9agUFgS7dQeLxBA==$i3XStkaWW1U/Z4rDaLbVu8CQbkOuuW2rcLaLri2No3I=',
     1, 'Rakotomalala', 'Volatiana', '1985-09-02', '032 44 555 66',
     'Lot IVG 112 Ivandry, Antananarivo 101', 2);

-- 5 patients (id 3 a 7) : mot de passe Patient2026!
INSERT INTO utilisateur
    (id, email, password_hash, role_id, nom, prenom,
     date_naissance, telephone, adresse, sexe_id)
VALUES
    (3, 'jean.rakoto@gmail.com',
     'pbkdf2$310000$in1TDaGdvUIvA9E1OKwriA==$CqhU3cTayQYuY493i5MNSkET8+IOHPhoMy/et0yzS8E=',
     2, 'Rakoto', 'Jean', '1990-05-12', '034 12 345 67',
     'Lot II M 45 Analakely, Antananarivo 101', 1),
    (4, 'lalaina.randrianarisoa@gmail.com',
     'pbkdf2$310000$fcSPftDKb5bVBxaNg+bCzg==$8BDRHLem97g2T03jBrvhXAZwMSxXocNLWiahGgkA8Fc=',
     2, 'Randrianarisoa', 'Lalaina', '1995-11-23', '032 45 678 90',
     'Lot VK 8 Ambohimanarina, Antananarivo 101', 2),
    (5, 'tiana.andrianaivo@gmail.com',
     'pbkdf2$310000$rORWzA+S510VRMsgH9dkCQ==$5uCYiPSiW42hMK9eN24hCP2p4lUdP8QZDo39ocYX3SY=',
     2, 'Andrianaivo', 'Tiana', '2001-02-08', '033 78 901 23',
     'Lot 67 Ha Andoharanofotsy, Antananarivo 102', 2),
    (6, 'mamy.razafindrakoto@gmail.com',
     'pbkdf2$310000$nkxoSrjEgFX7VOiTWSwn9g==$795KDSwl9lhFDUEkb2VoNQOTmx83MEwddzFXCJJiFPw=',
     2, 'Razafindrakoto', 'Mamy', '1982-07-30', '038 23 456 78',
     'Lot 204 Isotry, Antananarivo 101', 1),
    (7, 'fara.ravelonarivo@gmail.com',
     'pbkdf2$310000$mesTIm+iU20o455n35urvw==$YG0NSZxSdC3eXYSHOtWnUb0wTUa2inqnrAzNJeMx7B4=',
     2, 'Ravelonarivo', 'Fara', '1968-12-19', '034 56 789 01',
     'Lot III B 15 Itaosy, Antananarivo 102', 2);

-- Un QR code doit etre genere pour chaque patient de test.
INSERT INTO qr_queue_outbox (patient_id, event_type)
SELECT id, 'PATIENT_CREATED' FROM utilisateur
WHERE role_id = (SELECT id FROM role_utilisateur WHERE code = 'PATIENT');