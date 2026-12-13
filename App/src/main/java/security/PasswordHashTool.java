package security;

import java.io.Console;
import java.util.Arrays;

public final class PasswordHashTool {
    private PasswordHashTool() {}

    public static void main(String[] args) {
        Console console = System.console();
        if (console == null) {
            throw new IllegalStateException("Lancez cet outil depuis un terminal interactif.");
        }
        char[] password = console.readPassword("Mot de passe médecin : ");
        char[] confirmation = console.readPassword("Confirmez le mot de passe : ");
        try {
            if (password.length < 12 || !Arrays.equals(password, confirmation)) {
                throw new IllegalArgumentException(
                        "Le mot de passe doit avoir au moins 12 caractères et les saisies doivent correspondre.");
            }
            System.out.println(PasswordUtil.hash(password));
        } finally {
            Arrays.fill(password, '\0');
            Arrays.fill(confirmation, '\0');
        }
    }
}
