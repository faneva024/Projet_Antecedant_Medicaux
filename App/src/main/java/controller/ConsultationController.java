package controller;

import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

import jakarta.servlet.http.HttpServletRequest;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.dao.DataAccessException;
import annotations.Controllers;
import annotations.UrlMapping;
import model.Consultation;
import model.OrdonnanceLigne;
import model.Role;
import model.Utilisateur;
import model.UtilisateurSession;
import models.ModelView;
import service.ConsultationService;
import service.PatientService;

@Controllers
public class ConsultationController {

    private static final String TOKEN_SESSION = "consultationToken";

    @Autowired
    private ConsultationService consultationService;

    @Autowired
    private PatientService patientService;

    // Etape 1 : choisir un patient. Quand patientId est connu, la page affiche
    // ses informations puis le formulaire (parametres + ordonnance).
    @UrlMapping(value = "/consultation/new", METHOD = "GET")
    public ModelView nouvelle(String patientId, HttpServletRequest request) {
        Utilisateur patient = null;
        String error = null;
        if (patientId != null && !patientId.trim().isEmpty()) {
            long id = lireLong(patientId);
            patient = id > 0 ? patientService.findById(id) : null;
            if (patient == null) {
                error = "Patient introuvable.";
            }
        }
        return form(request, patient, new Consultation(), new ArrayList<OrdonnanceLigne>(), error, false);
    }

       @UrlMapping(value = "/consultation/create", METHOD = "POST")
    public ModelView create(String patientId, String tensionSystolique, String tensionDiastolique,
            String poids, String temperature, String bpm, String token, HttpServletRequest request) {
        long id = lireLong(patientId);
        Utilisateur patient = id > 0 ? patientService.findById(id) : null;

        Consultation consultation = new Consultation();
        consultation.setPatientId(id);

        Object attendu = request.getSession().getAttribute(TOKEN_SESSION);
        request.getSession().removeAttribute(TOKEN_SESSION);
        if (token == null || attendu == null || !token.equals(attendu)) {
            if (patient == null) {
                return form(request, null, consultation, new ArrayList<OrdonnanceLigne>(),
                        "Patient introuvable.", false);
            }
            return fiche(patient, "Ce formulaire a déjà été envoyé ou a expiré. "
                    + "Vérifiez la liste des consultations avant de recommencer.");
        }

        List<OrdonnanceLigne> lignes = new ArrayList<OrdonnanceLigne>();
        try {
            // Seul controle : chaque champ doit etre un nombre. Aucune limite de valeur.
            consultation.setTensionSystolique(lireEntierObligatoire(tensionSystolique, "La tension systolique"));
            consultation.setTensionDiastolique(lireEntierObligatoire(tensionDiastolique, "La tension diastolique"));
            consultation.setPoids(lireDecimalObligatoire(poids, "Le poids"));
            consultation.setTemperature(lireDecimalObligatoire(temperature, "La température"));
            consultation.setBpm(lireEntierObligatoire(bpm, "Le BPM"));
            lignes = lireLignes(request);
            consultationService.enregistrer(medecinConnecte(request), consultation, lignes);
        } catch (IllegalArgumentException error) {
            return form(request, patient, consultation, lignes, error.getMessage(), true);
        } catch (DataAccessException error) {
            return form(request, patient, consultation, lignes,
                    "Une valeur saisie est trop grande pour être enregistrée.", true);
        }
        return fiche(patient, "Consultation enregistrée.");
    }

    private ModelView form(HttpServletRequest request, Utilisateur patient, Consultation consultation,
            List<OrdonnanceLigne> lignes, String error, boolean restituer) {
        ModelView mv = new ModelView("consultation_form");
        mv.addAttribute("patients", patientService.findAll());
        mv.addAttribute("patient", patient);
        mv.addAttribute("consultation", consultation);
        mv.addAttribute("lignes", lignes);
        mv.addAttribute("medicaments", consultationService.findAllMedicaments());
        mv.addAttribute("restituer", restituer);
        mv.addAttribute("error", error);
        if (patient != null) {
            String token = UUID.randomUUID().toString();
            request.getSession().setAttribute(TOKEN_SESSION, token);
            mv.addAttribute("token", token);
        }
        return mv;
    }

    private ModelView fiche(Utilisateur patient, String message) {
        ModelView mv = new ModelView("patient_detail");
        mv.addAttribute("patient", patient);
        mv.addAttribute("consultations", consultationService.findByPatientId(patient.getId()));
        mv.addAttribute("message", message);
        return mv;
    }

    // Lit les lignes de l'ordonnance : le framework ne sait pas lire les parametres
    // repetes (plusieurs "medicamentId"), donc on passe par request.getParameterValues.
       private List<OrdonnanceLigne> lireLignes(HttpServletRequest request) {
        String[] medicamentIds = request.getParameterValues("medicamentId");
        String[] matins = request.getParameterValues("matin");
        String[] midis = request.getParameterValues("midi");
        String[] soirs = request.getParameterValues("soir");
        String[] durees = request.getParameterValues("dureeJours");

        List<OrdonnanceLigne> lignes = new ArrayList<OrdonnanceLigne>();
        if (medicamentIds == null) {
            return lignes;
        }
        for (int i = 0; i < medicamentIds.length; i++) {
            int numero = i + 1;
            String matinTexte = valeurA(matins, i);
            String midiTexte = valeurA(midis, i);
            String soirTexte = valeurA(soirs, i);
            String dureeTexte = valeurA(durees, i);
            String medicamentTexte = medicamentIds[i];

            if (medicamentTexte == null || medicamentTexte.trim().isEmpty()) {
                if (saisi(matinTexte) || saisi(midiTexte) || saisi(soirTexte) || saisi(dureeTexte)) {
                    throw new IllegalArgumentException("Médicament " + numero + " : choisissez un médicament.");
                }
                continue;
            }
            OrdonnanceLigne ligne = new OrdonnanceLigne();
            ligne.setMedicamentId(lireEntier(medicamentTexte, -1));
            ligne.setMatin(lireEntierLigne(matinTexte, "La prise du matin", numero, false));
            ligne.setMidi(lireEntierLigne(midiTexte, "La prise de midi", numero, false));
            ligne.setSoir(lireEntierLigne(soirTexte, "La prise du soir", numero, false));
            ligne.setDureeJours(lireEntierLigne(dureeTexte, "La durée du traitement", numero, true));
            lignes.add(ligne);
        }
        return lignes;
    }

    private boolean saisi(String texte) {
        return texte != null && !texte.trim().isEmpty() && !"0".equals(texte.trim());
    }

    private long medecinConnecte(HttpServletRequest request) {
        String cle = request.getServletContext().getInitParameter("sessionName");
        Object utilisateur = request.getSession().getAttribute(cle);
        if (utilisateur instanceof UtilisateurSession
                && ((UtilisateurSession) utilisateur).getRole() == Role.MEDECIN) {
            return ((UtilisateurSession) utilisateur).getId();
        }
        return 0;
    }

    private String valeurA(String[] valeurs, int index) {
        return valeurs != null && index < valeurs.length ? valeurs[index] : null;
    }

    // Texte vide -> valeurParDefaut ; texte invalide -> -1 (refuse ensuite par la validation).
    private int lireEntier(String texte, int valeurParDefaut) {
        if (texte == null || texte.trim().isEmpty()) {
            return valeurParDefaut;
        }
        try {
            return Integer.parseInt(texte.trim());
        } catch (NumberFormatException error) {
            return -1;
        }
    }

    private long lireLong(String texte) {
        if (texte == null || texte.trim().isEmpty()) {
            return 0;
        }
        try {
            return Long.parseLong(texte.trim());
        } catch (NumberFormatException error) {
            return 0;
        }
    }

    // Accepte "37.5" et "37,5". Texte vide ou invalide -> 0 (refuse ensuite par la validation).
       private int lireEntierObligatoire(String texte, String champ) {
        if (texte == null || texte.trim().isEmpty()) {
            throw new IllegalArgumentException(champ + " est obligatoire.");
        }
        try {
            return Integer.parseInt(texte.trim());
        } catch (NumberFormatException error) {
            throw new IllegalArgumentException(champ + " doit être un nombre entier.");
        }
    }

    // Accepte "37.5" et "37,5".
    private double lireDecimalObligatoire(String texte, String champ) {
        if (texte == null || texte.trim().isEmpty()) {
            throw new IllegalArgumentException(champ + " est obligatoire.");
        }
        try {
            double valeur = Double.parseDouble(texte.trim().replace(',', '.'));
            if (Double.isNaN(valeur) || Double.isInfinite(valeur)) {
                throw new NumberFormatException();
            }
            return valeur;
        } catch (NumberFormatException error) {
            throw new IllegalArgumentException(champ + " doit être un nombre.");
        }
    }

    private int lireEntierLigne(String texte, String champ, int numero, boolean obligatoire) {
        if (texte == null || texte.trim().isEmpty()) {
            if (obligatoire) {
                throw new IllegalArgumentException("Médicament " + numero + " : " + champ.toLowerCase() + " est obligatoire.");
            }
            return 0;
        }
        try {
            return Integer.parseInt(texte.trim());
        } catch (NumberFormatException error) {
            throw new IllegalArgumentException("Médicament " + numero + " : " + champ.toLowerCase() + " doit être un nombre entier.");
        }
    }
}
