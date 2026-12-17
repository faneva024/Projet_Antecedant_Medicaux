package controller;

import java.io.IOException;
import java.nio.file.FileVisitResult;
import java.nio.file.Files;
import java.nio.file.LinkOption;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.SimpleFileVisitor;
import java.nio.file.attribute.BasicFileAttributes;

import jakarta.servlet.ServletContext;
import org.springframework.beans.factory.annotation.*;
import annotations.Controllers;
import annotations.UrlMapping;
import models.ModelView;
import model.Utilisateur;
import service.ConsultationService;
import service.PatientService;

@Controllers
public class PatientController {

    @Autowired
    private PatientService patientService;

    @Autowired
    private ConsultationService consultationService;

    @UrlMapping(value = "/", METHOD = "GET")
    public ModelView accueil() {
        return list();
    }

    @UrlMapping(value = "/patient", METHOD = "GET")
    public ModelView list() {
        ModelView mv = new ModelView("patient_list");
        mv.addAttribute("patients", patientService.findAll());
        return mv;
    }

    @UrlMapping(value = "/patient/new", METHOD = "GET")
    public ModelView form() {
        return patientForm(new Utilisateur(), false, null);
    }

    @UrlMapping(value = "/patient/create", METHOD = "POST")
    public ModelView create(Utilisateur utilisateur) {
        if (patientService.existsDuplicate(utilisateur)) {
            return patientForm(utilisateur, false,
                    "Un patient avec le même nom, prénom et date de naissance existe déjà.");
        }
        if (patientService.existsDuplicateAccount(utilisateur)) {
            return patientForm(utilisateur, false,
                    "Cette adresse email est déjà utilisée.");
        }
        try {
            patientService.insert(utilisateur);
        } catch (IllegalArgumentException error) {
            return patientForm(utilisateur, false, error.getMessage());
        }
        return list();
    }

    @UrlMapping(value = "/patient/edit", METHOD = "GET")
    public ModelView edit(Long id) {
        return patientForm(patientService.findById(id), true, null);
    }

    @UrlMapping(value = "/patient/view", METHOD = "GET")
    public ModelView view(Long id) {
        ModelView mv = new ModelView("patient_detail");
        mv.addAttribute("patient", id == null ? null : patientService.findById(id));
        if (id != null) {
            mv.addAttribute("consultations", consultationService.findByPatientId(id));
        }
        return mv;
    }

    @UrlMapping(value = "/patient/public/view", METHOD = "GET")
    public ModelView publicView(Long id) {
        ModelView mv = new ModelView("patient_detail");
        mv.addAttribute("patient", id == null ? null : patientService.findById(id));
        return mv;
    }

    @UrlMapping(value = "/patient/update", METHOD = "POST")
    public ModelView update(Utilisateur utilisateur) {
        if (patientService.existsDuplicate(utilisateur)) {
            return patientForm(utilisateur, true,
                    "Un autre patient avec le même nom, prénom et date de naissance existe déjà.");
        }
        if (patientService.existsDuplicateAccount(utilisateur)) {
            return patientForm(utilisateur, true,
                    "Cette adresse email est déjà utilisée.");
        }
        try {
            patientService.update(utilisateur);
        } catch (IllegalArgumentException error) {
            return patientForm(utilisateur, true, error.getMessage());
        }
        return list();
    }

    private ModelView patientForm(Utilisateur utilisateur, boolean isEdit, String error) {
        ModelView mv = new ModelView("patient_form");
        mv.addAttribute("patient", utilisateur);
        mv.addAttribute("sexes", patientService.findAllSexes());
        mv.addAttribute("isEdit", isEdit);
        mv.addAttribute("error", error);
        return mv;
    }

    @UrlMapping(value = "/patient/delete", METHOD = "POST")
    public ModelView delete(Long id, ServletContext servletContext) throws IOException {
        if (id == null || id <= 0) {
            throw new IllegalArgumentException("Identifiant de patient invalide.");
        }

        int deletedRows = patientService.delete(id);
        if (deletedRows > 0) {
            deletePatientFiles(id, servletContext);
        }
        return list();
    }

    private void deletePatientFiles(Long id, ServletContext servletContext) throws IOException {
        String configuredRoot = servletContext.getInitParameter("qrCodeRoot");
        if (configuredRoot == null || configuredRoot.trim().isEmpty()) {
            throw new IllegalStateException("Le paramètre qrCodeRoot est absent du web.xml.");
        }

        Path root = Paths.get(configuredRoot).toAbsolutePath().normalize();
        Path patientDirectory = root.resolve(id.toString()).normalize();

        if (!patientDirectory.startsWith(root) || patientDirectory.equals(root)) {
            throw new IllegalArgumentException("Le dossier du patient est invalide.");
        }

        if (Files.exists(patientDirectory, LinkOption.NOFOLLOW_LINKS)) {
            Files.walkFileTree(patientDirectory, new SimpleFileVisitor<Path>() {
                @Override
                public FileVisitResult visitFile(Path file, BasicFileAttributes attributes) throws IOException {
                    Files.delete(file);
                    return FileVisitResult.CONTINUE;
                }

                @Override
                public FileVisitResult postVisitDirectory(Path directory, IOException error) throws IOException {
                    if (error != null) {
                        throw error;
                    }
                    Files.delete(directory);
                    return FileVisitResult.CONTINUE;
                }
            });
        }
    }

}
