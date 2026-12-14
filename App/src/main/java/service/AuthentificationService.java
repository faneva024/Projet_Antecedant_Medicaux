package service;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import model.Utilisateur;
import model.UtilisateurSession;
import repository.UtilisateurRepository;
import security.PasswordUtil;

@Service
public class AuthentificationService {
    @Autowired
    private UtilisateurRepository utilisateurRepository;

    public UtilisateurSession authentifier(String email, char[] motDePasse) {
        if (email == null || email.trim().isEmpty()
                || motDePasse == null || motDePasse.length == 0) {
            return null;
        }
        Utilisateur utilisateur = utilisateurRepository.findByEmail(email.trim());
        if (utilisateur == null || !PasswordUtil.verify(motDePasse, utilisateur.getPasswordHash())) {
            return null;
        }
        return new UtilisateurSession(utilisateur.getId(), utilisateur.getEmail(),
                utilisateur.getRole());
    }
}
