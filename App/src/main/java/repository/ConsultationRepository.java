package repository;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.PreparedStatementCreator;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.jdbc.support.GeneratedKeyHolder;
import org.springframework.jdbc.support.KeyHolder;
import org.springframework.stereotype.Repository;

import model.Consultation;
import model.Ordonnance;
import model.OrdonnanceLigne;

@Repository
public class ConsultationRepository {

    @Autowired
    private JdbcTemplate jdbcTemplate;

    public long insertConsultation(final Consultation consultation) {
        final String sql = "INSERT INTO consultation "
                         + "(patient_id, medecin_id, tension_systolique, tension_diastolique, "
                         + "poids, temperature, bpm) VALUES (?, ?, ?, ?, ?, ?, ?)";
        KeyHolder keyHolder = new GeneratedKeyHolder();
        jdbcTemplate.update(new PreparedStatementCreator() {
            @Override
            public PreparedStatement createPreparedStatement(Connection connection) throws SQLException {
                PreparedStatement statement = connection.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS);
                statement.setLong(1, consultation.getPatientId());
                statement.setLong(2, consultation.getMedecinId());
                statement.setInt(3, consultation.getTensionSystolique());
                statement.setInt(4, consultation.getTensionDiastolique());
                statement.setDouble(5, consultation.getPoids());
                statement.setDouble(6, consultation.getTemperature());
                statement.setInt(7, consultation.getBpm());
                return statement;
            }
        }, keyHolder);
        return generatedId(keyHolder, "la consultation");
    }

    public long insertOrdonnance(final long consultationId) {
        final String sql = "INSERT INTO ordonnance (consultation_id) VALUES (?)";
        KeyHolder keyHolder = new GeneratedKeyHolder();
        jdbcTemplate.update(new PreparedStatementCreator() {
            @Override
            public PreparedStatement createPreparedStatement(Connection connection) throws SQLException {
                PreparedStatement statement = connection.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS);
                statement.setLong(1, consultationId);
                return statement;
            }
        }, keyHolder);
        return generatedId(keyHolder, "l'ordonnance");
    }

    public void insertLigne(long ordonnanceId, OrdonnanceLigne ligne) {
        jdbcTemplate.update("INSERT INTO ordonnance_ligne "
                + "(ordonnance_id, medicament_id, matin, midi, soir, duree_jours) "
                + "VALUES (?, ?, ?, ?, ?, ?)",
                ordonnanceId, ligne.getMedicamentId(), ligne.getMatin(),
                ligne.getMidi(), ligne.getSoir(), ligne.getDureeJours());
    }

    // Consultations d'un patient (la plus recente d'abord), avec leur ordonnance et le medecin.
    public List<Consultation> findByPatientId(long patientId) {
        String sqlConsultations =
                "SELECT c.id, c.patient_id, c.medecin_id, "
              + "TRIM(CONCAT_WS(' ', m.prenom, m.nom)) AS medecin_nom, "
              + "DATE_FORMAT(c.date_consultation, '%d/%m/%Y %H:%i') AS date_affichage, "
              + "c.tension_systolique, c.tension_diastolique, c.poids, c.temperature, c.bpm, "
              + "o.id AS ordonnance_id "
              + "FROM consultation c "
              + "JOIN utilisateur m ON m.id = c.medecin_id "
              + "LEFT JOIN ordonnance o ON o.consultation_id = c.id "
              + "WHERE c.patient_id = ? "
              + "ORDER BY c.date_consultation DESC, c.id DESC";
        List<Consultation> consultations = jdbcTemplate.query(sqlConsultations, new RowMapper<Consultation>() {
            @Override
            public Consultation mapRow(ResultSet rs, int rowNum) throws SQLException {
                Consultation consultation = new Consultation();
                consultation.setId(rs.getLong("id"));
                consultation.setPatientId(rs.getLong("patient_id"));
                consultation.setMedecinId(rs.getLong("medecin_id"));
                consultation.setMedecinNom(rs.getString("medecin_nom"));
                consultation.setDateConsultation(rs.getString("date_affichage"));
                consultation.setTensionSystolique(rs.getInt("tension_systolique"));
                consultation.setTensionDiastolique(rs.getInt("tension_diastolique"));
                consultation.setPoids(rs.getDouble("poids"));
                consultation.setTemperature(rs.getDouble("temperature"));
                consultation.setBpm(rs.getInt("bpm"));
                long ordonnanceId = rs.getLong("ordonnance_id");
                if (!rs.wasNull()) {
                    Ordonnance ordonnance = new Ordonnance();
                    ordonnance.setId(ordonnanceId);
                    consultation.setOrdonnance(ordonnance);
                }
                return consultation;
            }
        }, patientId);

        // Une seule requete pour toutes les lignes, rattachees ensuite a leur ordonnance.
        Map<Long, Ordonnance> ordonnancesParId = new HashMap<Long, Ordonnance>();
        for (Consultation consultation : consultations) {
            if (consultation.getOrdonnance() != null) {
                ordonnancesParId.put(consultation.getOrdonnance().getId(), consultation.getOrdonnance());
            }
        }
        if (!ordonnancesParId.isEmpty()) {
            String sqlLignes =
                    "SELECT l.id, l.ordonnance_id, l.medicament_id, md.nom AS medicament_nom, "
                  + "l.matin, l.midi, l.soir, l.duree_jours "
                  + "FROM ordonnance_ligne l "
                  + "JOIN ordonnance o ON o.id = l.ordonnance_id "
                  + "JOIN consultation c ON c.id = o.consultation_id "
                  + "JOIN medicament md ON md.id = l.medicament_id "
                  + "WHERE c.patient_id = ? "
                  + "ORDER BY l.ordonnance_id, l.id";
            final List<Long> ordonnanceIds = new ArrayList<Long>();
            List<OrdonnanceLigne> lignes = jdbcTemplate.query(sqlLignes, new RowMapper<OrdonnanceLigne>() {
                @Override
                public OrdonnanceLigne mapRow(ResultSet rs, int rowNum) throws SQLException {
                    OrdonnanceLigne ligne = new OrdonnanceLigne();
                    ligne.setId(rs.getLong("id"));
                    ligne.setMedicamentId(rs.getInt("medicament_id"));
                    ligne.setMedicamentNom(rs.getString("medicament_nom"));
                    ligne.setMatin(rs.getInt("matin"));
                    ligne.setMidi(rs.getInt("midi"));
                    ligne.setSoir(rs.getInt("soir"));
                    ligne.setDureeJours(rs.getInt("duree_jours"));
                    ordonnanceIds.add(rs.getLong("ordonnance_id"));
                    return ligne;
                }
            }, patientId);
            for (int i = 0; i < lignes.size(); i++) {
                Ordonnance ordonnance = ordonnancesParId.get(ordonnanceIds.get(i));
                if (ordonnance != null) {
                    ordonnance.getLignes().add(lignes.get(i));
                }
            }
        }
        return consultations;
    }

    private long generatedId(KeyHolder keyHolder, String objet) {
        Number generatedId = keyHolder.getKey();
        if (generatedId == null) {
            throw new IllegalStateException("MySQL n'a pas retourné l'identifiant de " + objet + ".");
        }
        return generatedId.longValue();
    }
}
