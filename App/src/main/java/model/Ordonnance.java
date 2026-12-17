package model;

import java.util.ArrayList;
import java.util.List;

public class Ordonnance {
    private long id;
    private List<OrdonnanceLigne> lignes = new ArrayList<OrdonnanceLigne>();

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public List<OrdonnanceLigne> getLignes() { return lignes; }
    public void setLignes(List<OrdonnanceLigne> lignes) { this.lignes = lignes; }
}
