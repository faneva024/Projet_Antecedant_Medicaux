package model;

public class Patient {
    private long id;
    private String nom;
    private String prenom;
    private String dateNaissance;
    private String telephone;
    private String adresse;
    private int sexeId;
    private String sexeLibelle;

    public Patient() {}

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public String getNom() { return nom; }
    public void setNom(String nom) { this.nom = nom; }

    public String getPrenom() { return prenom; }
    public void setPrenom(String prenom) { this.prenom = prenom; }

    public String getDateNaissance() { return dateNaissance; }
    public void setDateNaissance(String dateNaissance) { this.dateNaissance = dateNaissance; }

    public String getTelephone() { return telephone; }
    public void setTelephone(String telephone) { this.telephone = telephone; }

    public String getAdresse() { return adresse; }
    public void setAdresse(String adresse) { this.adresse = adresse; }

    public int getSexeId() { return sexeId; }
    public void setSexeId(int sexeId) { this.sexeId = sexeId; }

    public String getSexeLibelle() { return sexeLibelle; }
    public void setSexeLibelle(String sexeLibelle) { this.sexeLibelle = sexeLibelle; }
}
