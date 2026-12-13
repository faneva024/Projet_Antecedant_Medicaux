<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <title>Connexion</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; }
        form { max-width: 420px; }
        label { display: block; margin-top: 12px; font-weight: bold; }
        input { width: 100%; padding: 8px; box-sizing: border-box; }
        button { margin-top: 16px; padding: 8px 14px; background: #2563eb; color: white; border: 0; }
        .password-field { display: flex; }
        .password-field input { flex: 1; min-width: 0; }
        .password-toggle { margin: 0; padding: 0 10px; background: #e5e7eb; color: #111827; cursor: pointer; }
        .password-toggle svg { display: block; width: 20px; height: 20px; }
        .password-toggle [hidden] { display: none; }
        .error { color: #b91c1c; font-weight: bold; }
    </style>
</head>
<body>
    <h1>Connexion</h1>
    <% if (request.getAttribute("error") != null) { %>
        <p class="error" role="alert"><%= request.getAttribute("error") %></p>
    <% } %>
    <form action="${pageContext.request.contextPath}/login" method="post">
        <label for="identifiant">Identifiant</label>
        <input id="identifiant" name="identifiant" type="text" required autocomplete="username">
        <label for="motDePasse">Mot de passe</label>
        <div class="password-field">
            <input id="motDePasse" name="motDePasse" type="password" required autocomplete="current-password">
            <button class="password-toggle" type="button" aria-label="Afficher le mot de passe" aria-pressed="false">
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                    <path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z"/>
                    <circle cx="12" cy="12" r="3"/>
                </svg>
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true" hidden>
                    <path d="M3 3l18 18M10.6 10.6a2 2 0 002.8 2.8"/>
                    <path d="M9.9 5.2A10.7 10.7 0 0112 5c6.5 0 10 7 10 7a15.7 15.7 0 01-3 3.8M6.2 6.2C3.5 8 2 12 2 12s3.5 7 10 7c1.6 0 3-.4 4.2-1"/>
                </svg>
            </button>
        </div>
        <button type="submit">Se connecter</button>
    </form>
    <script>
        const passwordInput = document.getElementById("motDePasse");
        const toggleButton = document.querySelector(".password-toggle");
        const toggleIcons = toggleButton.querySelectorAll("svg");
        toggleButton.addEventListener("click", function () {
            const showPassword = passwordInput.type === "password";
            passwordInput.type = showPassword ? "text" : "password";
            toggleButton.setAttribute("aria-pressed", String(showPassword));
            toggleButton.setAttribute("aria-label", showPassword
                ? "Masquer le mot de passe" : "Afficher le mot de passe");
            toggleIcons[0].hidden = showPassword;
            toggleIcons[1].hidden = !showPassword;
        });
    </script>
</body>
</html>
