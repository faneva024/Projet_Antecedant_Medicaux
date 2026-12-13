package model;

import java.io.Serializable;

public class UtilisateurSession implements Serializable {
    private static final long serialVersionUID = 1L;

    private final long id;
    private final String identifiant;
    private final Role role;

    public UtilisateurSession(long id, String identifiant, Role role) {
        this.id = id;
        this.identifiant = identifiant;
        this.role = role;
    }

    public long getId() { return id; }
    public String getIdentifiant() { return identifiant; }
    public Role getRole() { return role; }
}
