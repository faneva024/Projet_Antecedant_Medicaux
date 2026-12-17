package model;

public class OrdonnanceLigne {
    private long id;
    private int medicamentId;
    private String medicamentNom;
    private int matin;
    private int midi;
    private int soir;
    private int dureeJours;

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public int getMedicamentId() { return medicamentId; }
    public void setMedicamentId(int medicamentId) { this.medicamentId = medicamentId; }

    public String getMedicamentNom() { return medicamentNom; }
    public void setMedicamentNom(String medicamentNom) { this.medicamentNom = medicamentNom; }

    public int getMatin() { return matin; }
    public void setMatin(int matin) { this.matin = matin; }

    public int getMidi() { return midi; }
    public void setMidi(int midi) { this.midi = midi; }

    public int getSoir() { return soir; }
    public void setSoir(int soir) { this.soir = soir; }

    public int getDureeJours() { return dureeJours; }
    public void setDureeJours(int dureeJours) { this.dureeJours = dureeJours; }
}
