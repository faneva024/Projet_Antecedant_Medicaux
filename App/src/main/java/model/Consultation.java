package model;

public class Consultation {
    private long id;
    private long patientId;
    private long medecinId;
    private String medecinNom;
    private String dateConsultation;
    private int tensionSystolique;
    private int tensionDiastolique;
    private double poids;
    private double temperature;
    private int bpm;
    // null quand la consultation n'a pas d'ordonnance
    private Ordonnance ordonnance;

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public long getPatientId() { return patientId; }
    public void setPatientId(long patientId) { this.patientId = patientId; }

    public long getMedecinId() { return medecinId; }
    public void setMedecinId(long medecinId) { this.medecinId = medecinId; }

    public String getMedecinNom() { return medecinNom; }
    public void setMedecinNom(String medecinNom) { this.medecinNom = medecinNom; }

    public String getDateConsultation() { return dateConsultation; }
    public void setDateConsultation(String dateConsultation) { this.dateConsultation = dateConsultation; }

    public int getTensionSystolique() { return tensionSystolique; }
    public void setTensionSystolique(int tensionSystolique) { this.tensionSystolique = tensionSystolique; }

    public int getTensionDiastolique() { return tensionDiastolique; }
    public void setTensionDiastolique(int tensionDiastolique) { this.tensionDiastolique = tensionDiastolique; }

    public double getPoids() { return poids; }
    public void setPoids(double poids) { this.poids = poids; }

    public double getTemperature() { return temperature; }
    public void setTemperature(double temperature) { this.temperature = temperature; }

    public int getBpm() { return bpm; }
    public void setBpm(int bpm) { this.bpm = bpm; }

    public Ordonnance getOrdonnance() { return ordonnance; }
    public void setOrdonnance(Ordonnance ordonnance) { this.ordonnance = ordonnance; }
}
