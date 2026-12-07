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
        .back { display: inline-block; margin-left: 8px; }
        .error { color: #b91c1c; font-weight: bold; }
    </style>
</head>
<body>
<%
    model.Patient patient = (model.Patient) request.getAttribute("patient");
    Boolean isEditValue = (Boolean) request.getAttribute("isEdit");
    boolean isEdit = isEditValue != null && isEditValue;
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
</body>
</html>
