package repository;

import java.sql.Date;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import model.Role;
import model.Utilisateur;

@Repository
public class UtilisateurRepository {
    @Autowired
    private JdbcTemplate jdbcTemplate;

    public Utilisateur findByEmail(String email) {
        String sql = "SELECT u.*, r.code AS role_code, s.libelle AS sexe_libelle "
                   + "FROM utilisateur u "
                   + "JOIN role_utilisateur r ON r.id = u.role_id "
                   + "LEFT JOIN sexe s ON s.id = u.sexe_id "
                   + "WHERE LOWER(u.email) = LOWER(?)";
        List<Utilisateur> utilisateurs = jdbcTemplate.query(sql, new UtilisateurMapper(), email);
        return utilisateurs.isEmpty() ? null : utilisateurs.get(0);
    }

    public boolean existsEmail(String email, long excludedUserId) {
        Integer matches = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM utilisateur WHERE LOWER(email) = LOWER(?) AND id <> ?",
                Integer.class, email == null ? null : email.trim(), excludedUserId);
        return matches != null && matches > 0;
    }

    private static class UtilisateurMapper implements RowMapper<Utilisateur> {
        @Override
        public Utilisateur mapRow(ResultSet rs, int rowNum) throws SQLException {
            Utilisateur utilisateur = new Utilisateur();
            utilisateur.setId(rs.getLong("id"));
            utilisateur.setEmail(rs.getString("email"));
            utilisateur.setPasswordHash(rs.getString("password_hash"));
            utilisateur.setRole(Role.valueOf(rs.getString("role_code")));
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
