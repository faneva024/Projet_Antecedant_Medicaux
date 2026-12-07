package service;

import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import model.Patient;
import model.Sexe;
import repository.PatientRepository;

@Service
public class PatientService {

    @Autowired
    private PatientRepository repository;

    public List<Patient> findAll() {
        return repository.findAll();
    }

    public Patient findById(long id) {
        return repository.findById(id);
    }

    public boolean existsDuplicate(Patient patient) {
        return repository.existsDuplicate(patient);
    }

    public void insert(Patient patient) {
        repository.insert(patient);
    }

    public void update(Patient patient) {
        repository.update(patient);
    }

    public int delete(long id) {
        return repository.delete(id);
    }

    public List<Sexe> findAllSexes() {
        return repository.findAllSexes();
    }
}
