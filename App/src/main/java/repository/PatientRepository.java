package repository;

import java.sql.Date;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import model.Patient;
import model.Sexe;

@Repository
public class PatientRepository {

    @Autowired
    private JdbcTemplate jdbcTemplate;

    public List<Patient> findAll() {
        String sql = "SELECT p.*, s.libelle AS sexe_libelle FROM patient p "
                   + "JOIN sexe s ON s.id = p.sexe_id ORDER BY p.id";
        return jdbcTemplate.query(sql, new PatientMapper());
    }

    public Patient findById(long id) {
        String sql = "SELECT p.*, s.libelle AS sexe_libelle FROM patient p "
                   + "JOIN sexe s ON s.id = p.sexe_id WHERE p.id = ?";
        List<Patient> patients = jdbcTemplate.query(sql, new PatientMapper(), id);
        return patients.isEmpty() ? null : patients.get(0);
    }

    public boolean existsDuplicate(Patient patient) {
        String sql = "SELECT COUNT(*) FROM patient "
                   + "WHERE LOWER(TRIM(nom)) = LOWER(TRIM(?)) "
                   + "AND LOWER(TRIM(prenom)) = LOWER(TRIM(?)) "
                   + "AND date_naissance = ?";
        List<Object> parameters = new ArrayList<>();
        parameters.add(patient.getNom());
        parameters.add(patient.getPrenom());
        parameters.add(Date.valueOf(patient.getDateNaissance()));

        if (patient.getId() > 0) {
            sql += " AND id <> ?";
            parameters.add(patient.getId());
        }

        Integer matches = jdbcTemplate.queryForObject(sql, Integer.class, parameters.toArray());
        return matches != null && matches > 0;
    }

    public void insert(Patient patient) {
        String sql = "INSERT INTO patient(nom, prenom, date_naissance, telephone, adresse, sexe_id) "
                   + "VALUES (?, ?, ?, ?, ?, ?)";
        jdbcTemplate.update(sql, patient.getNom(), patient.getPrenom(),
                Date.valueOf(patient.getDateNaissance()), patient.getTelephone(),
                patient.getAdresse(), patient.getSexeId());
    }

    public void update(Patient patient) {
        String sql = "UPDATE patient SET nom=?, prenom=?, date_naissance=?, telephone=?, adresse=?, sexe_id=? "
                   + "WHERE id=?";
        jdbcTemplate.update(sql, patient.getNom(), patient.getPrenom(),
                Date.valueOf(patient.getDateNaissance()), patient.getTelephone(),
                patient.getAdresse(), patient.getSexeId(), patient.getId());
    }

    public int delete(long id) {
        return jdbcTemplate.update("DELETE FROM patient WHERE id=?", id);
    }

    public List<Sexe> findAllSexes() {
        return jdbcTemplate.query("SELECT id, libelle FROM sexe ORDER BY id", new RowMapper<Sexe>() {
            public Sexe mapRow(ResultSet rs, int rowNum) throws SQLException {
                Sexe sexe = new Sexe();
                sexe.setId(rs.getInt("id"));
                sexe.setLibelle(rs.getString("libelle"));
                return sexe;
            }
        });
    }

    private static class PatientMapper implements RowMapper<Patient> {
        public Patient mapRow(ResultSet rs, int rowNum) throws SQLException {
            Patient patient = new Patient();
            patient.setId(rs.getLong("id"));
            patient.setNom(rs.getString("nom"));
            patient.setPrenom(rs.getString("prenom"));
            patient.setDateNaissance(rs.getDate("date_naissance").toString());
            patient.setTelephone(rs.getString("telephone"));
            patient.setAdresse(rs.getString("adresse"));
            patient.setSexeId(rs.getInt("sexe_id"));
            patient.setSexeLibelle(rs.getString("sexe_libelle"));
            return patient;
        }
    }
}
