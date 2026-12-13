-- A executer une fois sur une base projet_sante deja existante.
USE projet_sante;

CREATE TABLE IF NOT EXISTS qr_queue_outbox (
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

INSERT IGNORE INTO qr_queue_outbox (patient_id, event_type)
SELECT u.id, 'PATIENT_CREATED'
FROM utilisateur u
JOIN role_utilisateur r ON r.id = u.role_id
WHERE r.code = 'PATIENT';
