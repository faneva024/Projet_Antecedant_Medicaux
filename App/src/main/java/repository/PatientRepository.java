package repository;

import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.support.GeneratedKeyHolder;
import org.springframework.jdbc.support.KeyHolder;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import model.Role;
import model.Sexe;
import model.Utilisateur;

@Repository
public class PatientRepository {
    private static final String PATIENT_ROLE = Role.PATIENT.name();

    @Autowired
    private JdbcTemplate jdbcTemplate;

    public List<Utilisateur> findAll() {
        String sql = "SELECT u.*, s.libelle AS sexe_libelle "
                   + "FROM utilisateur u "
                   + "JOIN role_utilisateur r ON r.id = u.role_id "
                   + "LEFT JOIN sexe s ON s.id = u.sexe_id "
                   + "WHERE r.code = ? ORDER BY u.id";
        return jdbcTemplate.query(sql, new UtilisateurMapper(), PATIENT_ROLE);
    }

    public Utilisateur findById(long id) {
        String sql = "SELECT u.*, s.libelle AS sexe_libelle "
                   + "FROM utilisateur u "
                   + "JOIN role_utilisateur r ON r.id = u.role_id "
                   + "LEFT JOIN sexe s ON s.id = u.sexe_id "
                   + "WHERE u.id = ? AND r.code = ?";
        List<Utilisateur> utilisateurs = jdbcTemplate.query(
                sql, new UtilisateurMapper(), id, PATIENT_ROLE);
        return utilisateurs.isEmpty() ? null : utilisateurs.get(0);
    }

    public boolean existsDuplicate(Utilisateur utilisateur) {
        String sql = "SELECT COUNT(*) FROM utilisateur u "
                   + "JOIN role_utilisateur r ON r.id = u.role_id "
                   + "WHERE r.code = ? "
                   + "AND LOWER(TRIM(u.nom)) = LOWER(TRIM(?)) "
                   + "AND LOWER(TRIM(u.prenom)) = LOWER(TRIM(?)) "
                   + "AND u.date_naissance = ?";
        Object[] parameters;
        if (utilisateur.getId() > 0) {
            sql += " AND u.id <> ?";
            parameters = new Object[] { PATIENT_ROLE, utilisateur.getNom(), utilisateur.getPrenom(),
                    Date.valueOf(utilisateur.getDateNaissance()), utilisateur.getId() };
        } else {
            parameters = new Object[] { PATIENT_ROLE, utilisateur.getNom(), utilisateur.getPrenom(),
                    Date.valueOf(utilisateur.getDateNaissance()) };
        }
        Integer matches = jdbcTemplate.queryForObject(sql, Integer.class, parameters);
        return matches != null && matches > 0;
    }

    public long insert(Utilisateur utilisateur, String passwordHash) {
        String sql = "INSERT INTO utilisateur "
                   + "(identifiant, email, password_hash, role_id, nom, prenom, date_naissance, "
                   + "telephone, adresse, sexe_id) "
                   + "VALUES (?, ?, ?, (SELECT id FROM role_utilisateur WHERE code = ?), ?, ?, ?, ?, ?, ?)";
        KeyHolder keyHolder = new GeneratedKeyHolder();
        jdbcTemplate.update(connection -> {
            PreparedStatement statement = connection.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS);
            statement.setString(1, utilisateur.getIdentifiant().trim());
            statement.setString(2, utilisateur.getEmail().trim());
            statement.setString(3, passwordHash);
            statement.setString(4, PATIENT_ROLE);
            statement.setString(5, utilisateur.getNom());
            statement.setString(6, utilisateur.getPrenom());
            statement.setDate(7, Date.valueOf(utilisateur.getDateNaissance()));
            statement.setString(8, utilisateur.getTelephone());
            statement.setString(9, utilisateur.getAdresse());
            statement.setInt(10, utilisateur.getSexeId());
            return statement;
        }, keyHolder);

        Number generatedId = keyHolder.getKey();
        if (generatedId == null) {
            throw new IllegalStateException("MySQL n'a pas retourné l'identifiant du patient créé.");
        }
        return generatedId.longValue();
    }

    public void update(Utilisateur utilisateur, String passwordHash) {
        String sql = "UPDATE utilisateur SET identifiant = ?, email = ?, "
                   + "password_hash = COALESCE(?, password_hash), nom = ?, prenom = ?, "
                   + "date_naissance = ?, telephone = ?, adresse = ?, sexe_id = ? "
                   + "WHERE id = ? AND role_id = (SELECT id FROM role_utilisateur WHERE code = ?)";
        jdbcTemplate.update(sql, utilisateur.getIdentifiant().trim(),
                utilisateur.getEmail().trim(), passwordHash, utilisateur.getNom(), utilisateur.getPrenom(),
                Date.valueOf(utilisateur.getDateNaissance()), utilisateur.getTelephone(),
                utilisateur.getAdresse(), utilisateur.getSexeId(), utilisateur.getId(), PATIENT_ROLE);
    }

    public int delete(long id) {
        return jdbcTemplate.update("DELETE FROM utilisateur "
                + "WHERE id = ? AND role_id = (SELECT id FROM role_utilisateur WHERE code = ?)",
                id, PATIENT_ROLE);
    }

    public List<Sexe> findAllSexes() {
        return jdbcTemplate.query("SELECT id, libelle FROM sexe ORDER BY id", new RowMapper<Sexe>() {
            @Override
            public Sexe mapRow(ResultSet rs, int rowNum) throws SQLException {
                Sexe sexe = new Sexe();
                sexe.setId(rs.getInt("id"));
                sexe.setLibelle(rs.getString("libelle"));
                return sexe;
            }
        });
    }

    private static class UtilisateurMapper implements RowMapper<Utilisateur> {
        @Override
        public Utilisateur mapRow(ResultSet rs, int rowNum) throws SQLException {
            Utilisateur utilisateur = new Utilisateur();
            utilisateur.setId(rs.getLong("id"));
            utilisateur.setIdentifiant(rs.getString("identifiant"));
            utilisateur.setEmail(rs.getString("email"));
            utilisateur.setPasswordHash(rs.getString("password_hash"));
            utilisateur.setNom(rs.getString("nom"));
            utilisateur.setPrenom(rs.getString("prenom"));
            Date dateNaissance = rs.getDate("date_naissance");
            utilisateur.setDateNaissance(dateNaissance == null ? null : dateNaissance.toString());
            utilisateur.setTelephone(rs.getString("telephone"));
            utilisateur.setAdresse(rs.getString("adresse"));
            utilisateur.setSexeId(rs.getInt("sexe_id"));
            utilisateur.setSexeLibelle(rs.getString("sexe_libelle"));
            return utilisateur;
        }
    }
}
