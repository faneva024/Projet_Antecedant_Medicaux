<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%!
    private String escapeHtml(Object value) {
        if (value == null) {
            return "";
        }
        return value.toString()
                .replace("&", "&amp;")
                .replace("<", "&lt;")
                .replace(">", "&gt;")
                .replace("\"", "&quot;")
                .replace("'", "&#39;");
    }
%>
<%
    model.Patient patient = (model.Patient) request.getAttribute("patient");
%>
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <title>Fiche patient</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; }
        dl { max-width: 700px; display: grid; grid-template-columns: 220px 1fr; gap: 12px; }
        dt { font-weight: bold; }
        dd { margin: 0; }
        a { display: inline-block; margin-top: 20px; }
    </style>
</head>
<body>
<% if (patient == null) { %>
    <h1>Patient introuvable</h1>
<% } else { %>
    <h1>Fiche du patient</h1>
    <dl>
        <dt>ID</dt><dd><%= patient.getId() %></dd>
        <dt>Nom</dt><dd><%= escapeHtml(patient.getNom()) %></dd>
        <dt>Prénom</dt><dd><%= escapeHtml(patient.getPrenom()) %></dd>
        <dt>Date de naissance</dt><dd><%= escapeHtml(patient.getDateNaissance()) %></dd>
        <dt>Téléphone</dt><dd><%= escapeHtml(patient.getTelephone()) %></dd>
        <dt>Adresse</dt><dd><%= escapeHtml(patient.getAdresse()) %></dd>
        <dt>Sexe</dt><dd><%= escapeHtml(patient.getSexeLibelle()) %></dd>
    </dl>
<% } %>
    <a href="${pageContext.request.contextPath}/patient">Retour à la liste</a>
</body>
</html>
