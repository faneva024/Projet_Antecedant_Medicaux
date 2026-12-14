package model;

import java.io.Serializable;

public class UtilisateurSession implements Serializable {
    private static final long serialVersionUID = 1L;

    private final long id;
    private final String email;
    private final Role role;

    public UtilisateurSession(long id, String email, Role role) {
        this.id = id;
        this.email = email;
        this.role = role;
    }

    public long getId() { return id; }
    public String getEmail() { return email; }
    public Role getRole() { return role; }
}
