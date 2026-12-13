package service;

import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import model.Sexe;
import model.Utilisateur;
import repository.PatientRepository;
import repository.QrQueueOutboxRepository;
import repository.UtilisateurRepository;
import security.PasswordUtil;

@Service
public class PatientService {

    @Autowired
    private PatientRepository repository;

    @Autowired
    private UtilisateurRepository utilisateurRepository;

    @Autowired
    private QrQueueOutboxRepository qrQueueOutboxRepository;

    public List<Utilisateur> findAll() {
        return repository.findAll();
    }

    public Utilisateur findById(long id) {
        return repository.findById(id);
    }

    public boolean existsDuplicate(Utilisateur utilisateur) {
        return repository.existsDuplicate(utilisateur);
    }

    public boolean existsDuplicateAccount(Utilisateur utilisateur) {
        return utilisateurRepository.existsCredentials(utilisateur.getIdentifiant(),
                utilisateur.getEmail(), utilisateur.getId());
    }

    @Transactional
    public void insert(Utilisateur utilisateur) {
        validateAccount(utilisateur, true);
        String passwordHash = hashAndClearPassword(utilisateur);
        long patientId = repository.insert(utilisateur, passwordHash);
        qrQueueOutboxRepository.enqueue(patientId, "PATIENT_CREATED");
    }

    @Transactional
    public void update(Utilisateur utilisateur) {
        Utilisateur storedPatient = repository.findById(utilisateur.getId());
        if (storedPatient == null) {
            throw new IllegalArgumentException("La fiche patient est introuvable.");
        }
        validateAccount(utilisateur, false);
        String passwordHash = utilisateur.getMotDePasse() == null || utilisateur.getMotDePasse().isEmpty()
                ? null : hashAndClearPassword(utilisateur);
        repository.update(utilisateur, passwordHash);
    }

    @Transactional
    public int delete(long id) {
        int deletedRows = repository.delete(id);
        if (deletedRows > 0) {
            qrQueueOutboxRepository.enqueue(id, "PATIENT_DELETED");
        }
        return deletedRows;
    }

    public List<Sexe> findAllSexes() {
        return repository.findAllSexes();
    }

    private void validateAccount(Utilisateur utilisateur, boolean requirePassword) {
        if (utilisateur.getIdentifiant() == null || utilisateur.getIdentifiant().trim().isEmpty()
                || utilisateur.getEmail() == null || utilisateur.getEmail().trim().isEmpty()) {
            throw new IllegalArgumentException("L'identifiant et l'email sont obligatoires.");
        }
        if (utilisateur.getNom() == null || utilisateur.getNom().trim().isEmpty()
                || utilisateur.getPrenom() == null || utilisateur.getPrenom().trim().isEmpty()
                || utilisateur.getDateNaissance() == null || utilisateur.getDateNaissance().trim().isEmpty()) {
            throw new IllegalArgumentException("Le nom, le prénom et la date de naissance sont obligatoires.");
        }
        if (requirePassword && (utilisateur.getMotDePasse() == null || utilisateur.getMotDePasse().length() < 12)) {
            throw new IllegalArgumentException("Le mot de passe doit contenir au moins 12 caractères.");
        }
        if (!requirePassword && utilisateur.getMotDePasse() != null && !utilisateur.getMotDePasse().isEmpty()
                && utilisateur.getMotDePasse().length() < 12) {
            throw new IllegalArgumentException("Le nouveau mot de passe doit contenir au moins 12 caractères.");
        }
    }

    private String hashAndClearPassword(Utilisateur utilisateur) {
        char[] password = utilisateur.getMotDePasse().toCharArray();
        try {
            return PasswordUtil.hash(password);
        } finally {
            java.util.Arrays.fill(password, '\0');
            utilisateur.setMotDePasse(null);
        }
    }
}
