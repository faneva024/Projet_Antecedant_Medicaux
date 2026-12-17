package controller;

import java.util.HashMap;
import java.util.Map;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.dao.DuplicateKeyException;

import annotations.ApiRest;
import annotations.Controllers;
import annotations.UrlMapping;
import model.Medicament;
import service.ConsultationService;

@Controllers
public class MedicamentController {

    @Autowired
    private ConsultationService consultationService;

    // Reussite : {"id": 17, "nom": "..."}   Echec : {"erreur": "message"}
    @ApiRest
    @UrlMapping(value = "/medicament/create", METHOD = "POST")
    public Map<String, Object> create(String nom) {
        Map<String, Object> reponse = new HashMap<String, Object>();
        try {
            Medicament medicament = consultationService.creerMedicament(nom);
            reponse.put("id", medicament.getId());
            reponse.put("nom", medicament.getNom());
        } catch (IllegalArgumentException error) {
            reponse.put("erreur", error.getMessage());
        } catch (DuplicateKeyException error) {
            reponse.put("erreur", "Ce médicament existe déjà dans la liste.");
        }
        return reponse;
    }
}