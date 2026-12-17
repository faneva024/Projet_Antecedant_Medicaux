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

    private String decimal(double valeur) {
        return String.format(java.util.Locale.US, "%.1f", valeur);
    }
%>
<%
    model.Utilisateur patient = (model.Utilisateur) request.getAttribute("patient");
    java.util.List<model.Consultation> consultations =
            (java.util.List<model.Consultation>) request.getAttribute("consultations");
    String message = (String) request.getAttribute("message");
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
        h2 { margin-top: 36px; border-bottom: 2px solid #2563eb; padding-bottom: 6px; max-width: 900px; }
        .message { color: #166534; background: #dcfce7; padding: 10px 14px; border-radius: 4px; max-width: 900px; }
        .btn { display: inline-block; padding: 8px 14px; background: #16a34a; color: white;
               text-decoration: none; border-radius: 4px; margin-right: 10px; }
        .consultation { max-width: 900px; border: 1px solid #cbd5e1; border-radius: 6px;
                        padding: 14px 18px; margin-top: 16px; }
        .consultation h3 { margin: 0 0 4px 0; }
        .medecin { color: #475569; margin: 0 0 10px 0; }
        .parametres { display: flex; flex-wrap: wrap; gap: 10px; margin-bottom: 12px; }
        .parametres span { background: #eff6ff; border-radius: 4px; padding: 6px 10px; }
        table { border-collapse: collapse; width: 100%; }
        th, td { border: 1px solid #ddd; padding: 6px; text-align: left; }
        th { background: #2563eb; color: white; }
        .vide { color: #64748b; font-style: italic; }
    </style>
</head>
<body>
<% if (patient == null) { %>
    <h1>Patient introuvable</h1>
<% } else if (role == null) { %>
    <%-- Lien public : informations de base uniquement, jamais de donnees medicales. --%>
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
<% } else { %>
    <h1><%= "MEDECIN".equals(role) ? "Fiche du patient" : "Ma fiche" %></h1>
    <% if (message != null) { %>
        <p class="message" role="status"><%= escapeHtml(message) %></p>
    <% } %>

    <!-- <h2>Informations</h2>
    <dl>
        <dt>ID</dt><dd><%= patient.getId() %></dd>
        <dt>Nom</dt><dd><%= escapeHtml(patient.getNom()) %></dd>
        <dt>Prénom</dt><dd><%= escapeHtml(patient.getPrenom()) %></dd>
        <dt>Date de naissance</dt><dd><%= escapeHtml(patient.getDateNaissance()) %></dd>
        <dt>Sexe</dt><dd><%= escapeHtml(patient.getSexeLibelle()) %></dd>
        <dt>Téléphone</dt><dd><%= escapeHtml(patient.getTelephone()) %></dd>
        <dt>Adresse</dt><dd><%= escapeHtml(patient.getAdresse()) %></dd>
        <dt>Email</dt><dd><%= escapeHtml(patient.getEmail()) %></dd>
    </dl> -->

    <h2>QR code</h2>
    <p>Scannez ce code pour ouvrir le lien sécurisé vers la fiche.</p>
    <img src="${pageContext.request.contextPath}/qr/patient?id=<%= patient.getId() %>"
         alt="QR code du patient" width="220" height="220">
    <p class="vide">Si le QR code n’apparaît pas, vérifiez que le générateur l’a créé.</p>

    <h2>Consultations et ordonnances</h2>
    <% if ("MEDECIN".equals(role)) { %>
        <a class="btn" href="${pageContext.request.contextPath}/consultation/new?patientId=<%= patient.getId() %>">Nouvelle consultation</a>
    <% } %>
    <%
        if (consultations == null || consultations.isEmpty()) {
    %>
        <p class="vide">Aucune consultation enregistrée.</p>
    <%
        } else {
            for (model.Consultation c : consultations) {
    %>
        <div class="consultation">
            <h3>Consultation du <%= escapeHtml(c.getDateConsultation()) %></h3>
            <p class="medecin">Médecin : <%= escapeHtml(c.getMedecinNom()) %></p>
            <div class="parametres">
                <span>Tension : <strong><%= c.getTensionSystolique() %>/<%= c.getTensionDiastolique() %></strong></span>
                <span>Poids : <strong><%= decimal(c.getPoids()) %> kg</strong></span>
                <span>Température : <strong><%= decimal(c.getTemperature()) %> °C</strong></span>
                <span>BPM : <strong><%= c.getBpm() %></strong></span>
            </div>
            <% if (c.getOrdonnance() == null || c.getOrdonnance().getLignes().isEmpty()) { %>
                <p class="vide">Aucune ordonnance pour cette consultation.</p>
            <% } else { %>
                <strong>Ordonnance</strong>
                <table>
                    <thead>
                        <tr><th>Médicament</th><th>Matin</th><th>Midi</th><th>Soir</th><th>Traitement</th></tr>
                    </thead>
                    <tbody>
                    <% for (model.OrdonnanceLigne l : c.getOrdonnance().getLignes()) { %>
                        <tr>
                            <td><%= escapeHtml(l.getMedicamentNom()) %></td>
                            <td><%= l.getMatin() %></td>
                            <td><%= l.getMidi() %></td>
                            <td><%= l.getSoir() %></td>
                            <td><%= l.getDureeJours() %> jour<%= l.getDureeJours() > 1 ? "s" : "" %></td>
                        </tr>
                    <% } %>
                    </tbody>
                </table>
            <% } %>
        </div>
    <%
            }
        }
    %>
<% } %>
    <% if ("MEDECIN".equals(role)) { %>
        <br><a href="${pageContext.request.contextPath}/patient">Retour à la liste</a>
    <% } %>
    <% if (role != null) { %>
        <form action="${pageContext.request.contextPath}/logout" method="post">
            <button type="submit">Se déconnecter</button>
        </form>
    <% } %>
</body>
</html>
