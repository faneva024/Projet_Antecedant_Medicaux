package service;

import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import model.Consultation;
import model.Medicament;
import model.OrdonnanceLigne;
import repository.ConsultationRepository;
import repository.MedicamentRepository;
import repository.PatientRepository;

@Service
public class ConsultationService {

    @Autowired
    private ConsultationRepository consultationRepository;

    @Autowired
    private MedicamentRepository medicamentRepository;

    @Autowired
    private PatientRepository patientRepository;

    public List<Medicament> findAllMedicaments() {
        return medicamentRepository.findAll();
    }

    public List<Consultation> findByPatientId(long patientId) {
        return consultationRepository.findByPatientId(patientId);
    }

    // Enregistre la consultation et, s'il y a au moins une ligne, son ordonnance.
    // Tout est dans une seule transaction : si une ligne echoue, rien n'est enregistre.
    @Transactional
    public long enregistrer(long medecinId, Consultation consultation, List<OrdonnanceLigne> lignes) {
        valider(medecinId, consultation, lignes);

        consultation.setMedecinId(medecinId);
        long consultationId = consultationRepository.insertConsultation(consultation);

        if (!lignes.isEmpty()) {
            long ordonnanceId = consultationRepository.insertOrdonnance(consultationId);
            for (OrdonnanceLigne ligne : lignes) {
                consultationRepository.insertLigne(ordonnanceId, ligne);
            }
        }
        return consultationId;
    }

       public Medicament creerMedicament(String nom) {
        String nomPropre = nom == null ? "" : nom.trim().replaceAll("\\s+", " ");
        if (nomPropre.isEmpty()) {
            throw new IllegalArgumentException("Le nom du médicament est obligatoire.");
        }
        if (nomPropre.length() > 150) {
            throw new IllegalArgumentException("Le nom du médicament ne doit pas dépasser 150 caractères.");
        }
        if (medicamentRepository.existsByNom(nomPropre)) {
            throw new IllegalArgumentException("Ce médicament existe déjà dans la liste.");
        }
        return medicamentRepository.insert(nomPropre);
    }

    // Aucun controle sur les valeurs saisies : seules les references et les doublons sont verifies.
    private void valider(long medecinId, Consultation c, List<OrdonnanceLigne> lignes) {
        if (medecinId <= 0) {
            throw new IllegalArgumentException("Médecin non identifié.");
        }
        if (c.getPatientId() <= 0 || patientRepository.findById(c.getPatientId()) == null) {
            throw new IllegalArgumentException("Patient introuvable.");
        }
        for (int i = 0; i < lignes.size(); i++) {
            OrdonnanceLigne ligne = lignes.get(i);
            int numero = i + 1;
            if (!medicamentRepository.exists(ligne.getMedicamentId())) {
                throw new IllegalArgumentException("Médicament " + numero + " : médicament inconnu.");
            }
            for (int j = 0; j < i; j++) {
                if (lignes.get(j).getMedicamentId() == ligne.getMedicamentId()) {
                    throw new IllegalArgumentException(
                            "Médicament " + numero + " : ce médicament est déjà dans l'ordonnance.");
                }
            }
        }
    }
}

