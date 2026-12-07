package controller;

import java.io.IOException;
import java.nio.file.FileVisitResult;
import java.nio.file.Files;
import java.nio.file.LinkOption;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.SimpleFileVisitor;
import java.nio.file.attribute.BasicFileAttributes;
import java.util.List;

import jakarta.servlet.ServletContext;
import org.springframework.beans.factory.annotation.*;
import annotations.*;
import models.ModelView;
import model.Patient;
import service.PatientService;

@Controllers
public class PatientController {

    @Autowired
    private PatientService patientService;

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
        return patientForm(new Patient(), false, null);
    }

    @UrlMapping(value = "/patient/create", METHOD = "POST")
    public ModelView create(Patient patient) {
        if (patientService.existsDuplicate(patient)) {
            return patientForm(patient, false,
                    "Un patient avec le même nom, prénom et date de naissance existe déjà.");
        }
        patientService.insert(patient);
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
        return mv;
    }

    @UrlMapping(value = "/patient/update", METHOD = "POST")
    public ModelView update(Patient patient) {
        if (patientService.existsDuplicate(patient)) {
            return patientForm(patient, true,
                    "Un autre patient avec le même nom, prénom et date de naissance existe déjà.");
        }
        patientService.update(patient);
        return list();
    }

    private ModelView patientForm(Patient patient, boolean isEdit, String error) {
        ModelView mv = new ModelView("patient_form");
        mv.addAttribute("patient", patient);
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

    @ApiRest
    @UrlMapping(value = "/api/patients", METHOD = "GET")
    public List<Patient> getAll() {
        return patientService.findAll();
    }
}
