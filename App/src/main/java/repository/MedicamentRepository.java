package repository;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.List;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.Statement;
import org.springframework.jdbc.core.PreparedStatementCreator;
import org.springframework.jdbc.support.GeneratedKeyHolder;
import org.springframework.jdbc.support.KeyHolder;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import model.Medicament;

@Repository
public class MedicamentRepository {

    @Autowired
    private JdbcTemplate jdbcTemplate;

    public List<Medicament> findAll() {
        return jdbcTemplate.query("SELECT id, nom FROM medicament ORDER BY nom", new RowMapper<Medicament>() {
            @Override
            public Medicament mapRow(ResultSet rs, int rowNum) throws SQLException {
                Medicament medicament = new Medicament();
                medicament.setId(rs.getInt("id"));
                medicament.setNom(rs.getString("nom"));
                return medicament;
            }
        });
    }

    public boolean exists(int id) {
        Integer count = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM medicament WHERE id = ?", Integer.class, id);
        return count != null && count > 0;
    }

        public boolean existsByNom(String nom) {
        Integer count = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM medicament WHERE nom = ?", Integer.class, nom);
        return count != null && count > 0;
    }

    public Medicament insert(final String nom) {
        final String sql = "INSERT INTO medicament (nom) VALUES (?)";
        KeyHolder keyHolder = new GeneratedKeyHolder();
        jdbcTemplate.update(new PreparedStatementCreator() {
            @Override
            public PreparedStatement createPreparedStatement(Connection connection) throws SQLException {
                PreparedStatement statement = connection.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS);
                statement.setString(1, nom);
                return statement;
            }
        }, keyHolder);
        Number generatedId = keyHolder.getKey();
        if (generatedId == null) {
            throw new IllegalStateException("MySQL n'a pas retourné l'identifiant du médicament.");
        }
        Medicament medicament = new Medicament();
        medicament.setId(generatedId.intValue());
        medicament.setNom(nom);
        return medicament;
    }
}
