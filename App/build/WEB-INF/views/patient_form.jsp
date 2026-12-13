<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <title>Patient</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; }
        form { max-width: 600px; }
        label { display: block; margin-top: 12px; font-weight: bold; }
        input, textarea, select { width: 100%; padding: 8px; box-sizing: border-box; }
        button { margin-top: 16px; padding: 8px 14px; background: #2563eb; color: white; border: none; }
        .password-field { display: flex; }
        .password-field input { flex: 1; min-width: 0; }
        .password-toggle { width: auto; margin: 0; padding: 0 10px; background: #e5e7eb; color: #111827; cursor: pointer; }
        .password-toggle svg { display: block; width: 20px; height: 20px; }
        .password-toggle [hidden] { display: none; }
        .back { display: inline-block; margin-left: 8px; }
        .error { color: #b91c1c; font-weight: bold; }
    </style>
</head>
<body>
<%
    model.Utilisateur patient = (model.Utilisateur) request.getAttribute("patient");
    Boolean isEditValue = (Boolean) request.getAttribute("isEdit");
    boolean isEdit = isEditValue != null && isEditValue;
    boolean hasAccount = patient.getId() > 0;
    java.util.List<model.Sexe> sexes =
            (java.util.List<model.Sexe>) request.getAttribute("sexes");
%>
    <h1><%= isEdit ? "Modifier le patient" : "Ajouter un patient" %></h1>
    <% if (request.getAttribute("error") != null) { %>
        <p class="error" role="alert"><%= request.getAttribute("error") %></p>
    <% } %>

    <form action="${pageContext.request.contextPath}/patient/<%= isEdit ? "update" : "create" %>" method="post">
        <% if (isEdit) { %>
            <input type="hidden" name="id" value="<%= patient.getId() %>">
        <% } %>

        <label for="nom">Nom</label>
        <input id="nom" type="text" name="nom" value="<%= patient.getNom() == null ? "" : patient.getNom() %>" required maxlength="100">

        <label for="prenom">Prénom</label>
        <input id="prenom" type="text" name="prenom" value="<%= patient.getPrenom() == null ? "" : patient.getPrenom() %>" required maxlength="100">

        <label for="dateNaissance">Date de naissance</label>
        <input id="dateNaissance" type="date" name="dateNaissance" value="<%= patient.getDateNaissance() == null ? "" : patient.getDateNaissance() %>" required>

        <label for="identifiant">Identifiant de connexion</label>
        <input id="identifiant" type="text" name="identifiant" value="<%= patient.getIdentifiant() == null ? "" : patient.getIdentifiant().replace("&", "&amp;").replace("\"", "&quot;").replace("<", "&lt;").replace(">", "&gt;") %>" required maxlength="100">

        <label for="email">Email</label>
        <input id="email" type="email" name="email" value="<%= patient.getEmail() == null ? "" : patient.getEmail().replace("&", "&amp;").replace("\"", "&quot;").replace("<", "&lt;").replace(">", "&gt;") %>" required maxlength="254">

        <label for="motDePasse">Mot de passe <%= isEdit && hasAccount ? "(laisser vide pour le conserver)" : "" %></label>
        <div class="password-field">
            <input id="motDePasse" type="password" name="motDePasse" minlength="12" <%= isEdit && hasAccount ? "" : "required" %> autocomplete="new-password">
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

        <label for="telephone">Téléphone</label>
        <input id="telephone" type="text" name="telephone" value="<%= patient.getTelephone() == null ? "" : patient.getTelephone() %>" maxlength="20">

        <label for="adresse">Adresse</label>
        <textarea id="adresse" name="adresse" rows="3"><%= patient.getAdresse() == null ? "" : patient.getAdresse() %></textarea>

        <label for="sexeId">Sexe</label>
        <select id="sexeId" name="sexeId" required>
            <option value="">Sélectionner</option>
        <%
            if (sexes != null) {
                for (model.Sexe sexe : sexes) {
                    boolean selected = isEdit && sexe.getId() == patient.getSexeId();
        %>
            <option value="<%= sexe.getId() %>" <%= selected ? "selected" : "" %>><%= sexe.getLibelle() %></option>
        <%
                }
            }
        %>
        </select>

        <button type="submit"><%= isEdit ? "Enregistrer les modifications" : "Ajouter" %></button>
        <a class="back" href="${pageContext.request.contextPath}/patient">Retour à la liste</a>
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
