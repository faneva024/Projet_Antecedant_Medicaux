<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <title>Liste des patients</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; }
        table { border-collapse: collapse; width: 100%; }
        th, td { border: 1px solid #ddd; padding: 8px; }
        th { background: #2563eb; color: white; }
        .actions { white-space: nowrap; }
        .btn { display: inline-block; padding: 6px 10px; text-decoration: none; border-radius: 4px; }
        .new { background: #16a34a; color: white; }
        .consult { background: #2563eb; color: white; }
        .edit { background: #d97706; color: white; }
        .delete { background: #dc2626; color: white; border: none; cursor: pointer; }
        tbody tr[data-href] { cursor: pointer; }
        tbody tr[data-href]:hover { background: #eff6ff; }
        tbody tr[data-href]:focus-visible { outline: 2px solid #2563eb; outline-offset: -2px; }
    </style>
</head>
<body>
    <h1>Gestion des patients</h1>
    <p>
        <a class="btn new" href="${pageContext.request.contextPath}/patient/new">Ajouter un patient</a>
        <a class="btn consult" href="${pageContext.request.contextPath}/consultation/new">Nouvelle consultation</a>
    </p>
    <form action="${pageContext.request.contextPath}/logout" method="post">
        <button type="submit">Se déconnecter</button>
    </form>

    <table>
        <thead>
            <tr>
                <th>ID</th>
                <th>Nom</th>
                <th>Prénom</th>
                <th>Date de naissance</th>
                <th>Téléphone</th>
                <th>Adresse</th>
                <th>Sexe</th>
                <th>Actions</th>
            </tr>
        </thead>
        <tbody>
        <%
            java.util.List<model.Utilisateur> patients =
                    (java.util.List<model.Utilisateur>) request.getAttribute("patients");
            if (patients != null) {
                for (model.Utilisateur patient : patients) {
        %>
            <tr data-href="${pageContext.request.contextPath}/patient/view?id=<%= patient.getId() %>" tabindex="0" role="link">
                <td><%= patient.getId() %></td>
                <td><%= patient.getNom() %></td>
                <td><%= patient.getPrenom() %></td>
                <td><%= patient.getDateNaissance() %></td>
                <td><%= patient.getTelephone() == null ? "" : patient.getTelephone() %></td>
                <td><%= patient.getAdresse() == null ? "" : patient.getAdresse() %></td>
                <td><%= patient.getSexeLibelle() %></td>
                <td class="actions">
                    <a class="btn consult" href="${pageContext.request.contextPath}/consultation/new?patientId=<%= patient.getId() %>">Consulter</a>
                    <a class="btn edit" href="${pageContext.request.contextPath}/patient/edit?id=<%= patient.getId() %>">Modifier</a>
                    <form action="${pageContext.request.contextPath}/patient/delete" method="post" style="display:inline">
                        <input type="hidden" name="id" value="<%= patient.getId() %>">
                        <button class="btn delete" type="submit" onclick="return confirm('Supprimer ce patient ?')">Supprimer</button>
                    </form>
                </td>
            </tr>
        <%
                }
            }
        %>
        </tbody>
    </table>
    <script>
        document.querySelectorAll("tr[data-href]").forEach(function (row) {
            row.addEventListener("click", function (event) {
                if (event.target.closest("a, button, form, input, select, textarea")) {
                    return;
                }
                window.location.href = row.dataset.href;
            });
            row.addEventListener("keydown", function (event) {
                if (event.key === "Enter" && event.target === row) {
                    window.location.href = row.dataset.href;
                }
            });
        });
    </script>
</body>
</html>
