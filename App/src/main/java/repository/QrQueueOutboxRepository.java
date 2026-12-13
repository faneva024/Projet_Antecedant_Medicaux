package repository;

import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import model.QrQueueEvent;

@Repository
public class QrQueueOutboxRepository {
    @Autowired
    private JdbcTemplate jdbcTemplate;

    public void enqueue(long patientId, String eventType) {
        jdbcTemplate.update(
                "INSERT INTO qr_queue_outbox (patient_id, event_type) VALUES (?, ?)",
                patientId, eventType);
    }

    public List<QrQueueEvent> findPending() {
        return jdbcTemplate.query(
                "SELECT id, patient_id, event_type FROM qr_queue_outbox "
                        + "WHERE published_at IS NULL ORDER BY id LIMIT 25",
                (rs, rowNum) -> new QrQueueEvent(
                        rs.getLong("id"), rs.getLong("patient_id"), rs.getString("event_type")));
    }

    public void markPublished(long eventId) {
        int updated = jdbcTemplate.update(
                "UPDATE qr_queue_outbox SET published_at = CURRENT_TIMESTAMP "
                        + "WHERE id = ? AND published_at IS NULL",
                eventId);
        if (updated != 1) {
            throw new IllegalStateException("L'événement QR n'a pas pu être marqué comme publié.");
        }
    }
}
