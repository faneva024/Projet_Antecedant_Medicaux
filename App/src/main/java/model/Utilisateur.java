package model;

public class Utilisateur {
    private long id;
    private String identifiant;
    private String email;
    private String passwordHash;
    private Role role;
    private String nom;
    private String prenom;
    private String dateNaissance;
    private String telephone;
    private String adresse;
    private int sexeId;
    private String sexeLibelle;
    private String motDePasse;

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public String getIdentifiant() { return identifiant; }
    public void setIdentifiant(String identifiant) { this.identifiant = identifiant; }

    public String getEmail() { return email; }
    public void setEmail(String email) { this.email = email; }

    public String getPasswordHash() { return passwordHash; }
    public void setPasswordHash(String passwordHash) { this.passwordHash = passwordHash; }

    public Role getRole() { return role; }
    public void setRole(Role role) { this.role = role; }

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

    public String getMotDePasse() { return motDePasse; }
    public void setMotDePasse(String motDePasse) { this.motDePasse = motDePasse; }
}
