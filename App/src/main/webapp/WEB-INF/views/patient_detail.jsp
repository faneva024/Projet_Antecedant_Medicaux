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
    model.Utilisateur patient = (model.Utilisateur) request.getAttribute("patient");
    String role = request.getSession(false) == null
            ? null : (String) request.getSession(false).getAttribute("role");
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
<% } else if ("MEDECIN".equals(role)) { %>
    <h1>QR code du patient</h1>
    <p>Scannez ce code pour ouvrir le lien sécurisé vers la fiche.</p>
    <img src="${pageContext.request.contextPath}/qr/patient?id=<%= patient.getId() %>"
         alt="QR code du patient" width="300" height="300">
    <p>Si le QR code n’apparaît pas, vérifiez que le générateur l’a créé.</p>
<% } else { %>
    <h1>Ma fiche</h1>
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
    <% if ("MEDECIN".equals(role)) { %>
        <a href="${pageContext.request.contextPath}/patient">Retour à la liste</a>
    <% } %>
    <% if (role != null) { %>
        <form action="${pageContext.request.contextPath}/logout" method="post">
            <button type="submit">Se déconnecter</button>
        </form>
    <% } %>
</body>
</html>
