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

        // Formulaire neuf : champs vides. Formulaire renvoye avec une erreur : valeurs saisies.
    private String entier(boolean restituer, int valeur) {
        return restituer ? String.valueOf(valeur) : "";
    }

    private String decimal(boolean restituer, double valeur) {
        if (!restituer) {
            return "";
        }
        return valeur == Math.rint(valeur) && Math.abs(valeur) < 1e9
                ? String.valueOf((long) valeur) : String.valueOf(valeur);
    }
%>
<%
    model.Utilisateur patient = (model.Utilisateur) request.getAttribute("patient");
    model.Consultation consultation = (model.Consultation) request.getAttribute("consultation");
    java.util.List<model.Utilisateur> patients =
            (java.util.List<model.Utilisateur>) request.getAttribute("patients");
    java.util.List<model.Medicament> medicaments =
            (java.util.List<model.Medicament>) request.getAttribute("medicaments");
    java.util.List<model.OrdonnanceLigne> lignes =
            (java.util.List<model.OrdonnanceLigne>) request.getAttribute("lignes");
    String token = (String) request.getAttribute("token");
    String error = (String) request.getAttribute("error");
    boolean restituer = Boolean.TRUE.equals(request.getAttribute("restituer"));
    if (lignes == null) {
        lignes = new java.util.ArrayList<model.OrdonnanceLigne>();
    }
%>
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <title>Nouvelle consultation</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; }
        form { max-width: 820px; }
        h2 { margin-top: 32px; border-bottom: 2px solid #2563eb; padding-bottom: 6px; }
        label { display: block; margin-top: 12px; font-weight: bold; }
        input, select { padding: 8px; box-sizing: border-box; }
        .grid { display: grid; grid-template-columns: repeat(2, 1fr); gap: 0 20px; }
        .grid input { width: 100%; }
        .tension { display: flex; align-items: center; gap: 8px; }
        .tension input { flex: 1; min-width: 0; }
        .btn { display: inline-block; padding: 8px 14px; border: none; border-radius: 4px;
               color: white; text-decoration: none; cursor: pointer; font-size: 14px; }
        .primary { background: #2563eb; }
        .add { background: #16a34a; margin-top: 10px; }
        .remove { background: #dc2626; padding: 6px 10px; }
        .back { display: inline-block; margin-left: 12px; }
        .error { color: #b91c1c; font-weight: bold; }
        .patient-info { max-width: 820px; display: grid; grid-template-columns: 200px 1fr; gap: 8px 12px;
                        background: #f1f5f9; padding: 14px 18px; border-radius: 6px; }
        .patient-info dt { font-weight: bold; }
        .patient-info dd { margin: 0; }
        table { border-collapse: collapse; width: 100%; margin-top: 8px; }
        th, td { border: 1px solid #ddd; padding: 6px; text-align: left; }
        th { background: #2563eb; color: white; }
        td input[type=number] { width: 70px; }
        td select { width: 100%; }
        tbody { counter-reset: ligne; }
        tbody tr { counter-increment: ligne; }
        td.num::before { content: counter(ligne); font-weight: bold; }
        .hint { color: #64748b; font-size: 13px; }

                .nouveau-medicament { margin-top: 18px; padding: 12px 14px; background: #f1f5f9; border-radius: 6px; }
        .nouveau-medicament label { margin-top: 0; }
        .nouveau-medicament input { width: 320px; max-width: 100%; }
        .erreur-js { color: #b91c1c; font-size: 13px; }
    </style>
</head>
<body>
    <h1>Nouvelle consultation</h1>
    <% if (error != null) { %>
        <p class="error" role="alert"><%= escapeHtml(error) %></p>
    <% } %>

    <h2>1. Patient</h2>
    <form action="${pageContext.request.contextPath}/consultation/new" method="get">
        <label for="patientId">Choisir le patient à consulter</label>
        <select id="patientId" name="patientId" required>
            <option value="">Sélectionner</option>
        <%
            if (patients != null) {
                for (model.Utilisateur p : patients) {
                    boolean selected = patient != null && p.getId() == patient.getId();
        %>
            <option value="<%= p.getId() %>" <%= selected ? "selected" : "" %>><%= escapeHtml(p.getNom()) %> <%= escapeHtml(p.getPrenom()) %> (n° <%= p.getId() %>)</option>
        <%
                }
            }
        %>
        </select>
        <button class="btn primary" type="submit">Afficher le patient</button>
    </form>

<% if (patient != null) { %>
    <dl class="patient-info">
        <dt>Nom</dt><dd><%= escapeHtml(patient.getNom()) %></dd>
        <dt>Prénom</dt><dd><%= escapeHtml(patient.getPrenom()) %></dd>
        <dt>Date de naissance</dt><dd><%= escapeHtml(patient.getDateNaissance()) %></dd>
        <dt>Sexe</dt><dd><%= escapeHtml(patient.getSexeLibelle()) %></dd>
        <dt>Téléphone</dt><dd><%= escapeHtml(patient.getTelephone()) %></dd>
        <dt>Adresse</dt><dd><%= escapeHtml(patient.getAdresse()) %></dd>
    </dl>

    <form id="consultation-form" action="${pageContext.request.contextPath}/consultation/create" method="post">
        <input type="hidden" name="patientId" value="<%= patient.getId() %>">
        <input type="hidden" name="token" value="<%= escapeHtml(token) %>">

        <h2>2. Paramètres de la consultation</h2>
        <div class="grid">
            <div>
                <label for="tensionSystolique">Tension (systolique / diastolique)</label>
                <div class="tension">
                    <input id="tensionSystolique" type="number" name="tensionSystolique" required placeholder="120"
       value="<%= entier(restituer, consultation.getTensionSystolique()) %>">
<span>/</span>
<input id="tensionDiastolique" type="number" name="tensionDiastolique" required placeholder="80"
       aria-label="Tension diastolique" value="<%= entier(restituer, consultation.getTensionDiastolique()) %>">
                </div>
            </div>
            <div>
                <label for="poids">Poids (kg)</label>
                <input id="poids" type="number" name="poids" step="any" required
                   value="<%= decimal(restituer, consultation.getPoids()) %>">
            </div>
            <div>
                <label for="temperature">Température (°C)</label>
                <input id="temperature" type="number" name="temperature" step="any" required
                  value="<%= decimal(restituer, consultation.getTemperature()) %>">
            </div>
            <div>
                <label for="bpm">BPM (battements par minute)</label>
                <input id="bpm" type="number" name="bpm" required
                 value="<%= entier(restituer, consultation.getBpm()) %>">
            </div>
        </div>

        <h2>3. Ordonnance</h2>
        <p class="hint">Facultative : sans médicament, la consultation est enregistrée sans ordonnance.</p>
        <table>
            <thead>
                <tr>
                    <th>N°</th><th>Médicament</th><th>Matin</th><th>Midi</th><th>Soir</th>
                    <th>Traitement (jours)</th><th></th>
                </tr>
            </thead>
            <tbody id="lignes">
            <%
                for (model.OrdonnanceLigne ligne : lignes) {
            %>
                <tr>
                    <td class="num"></td>
                    <td>
                        <select name="medicamentId">
                            <option value="">Choisir un médicament</option>
                        <% for (model.Medicament m : medicaments) { %>
                            <option value="<%= m.getId() %>" <%= m.getId() == ligne.getMedicamentId() ? "selected" : "" %>><%= escapeHtml(m.getNom()) %></option>
                        <% } %>
                        </select>
                    </td>
                    <td><input type="number" name="matin" value="<%= ligne.getMatin() %>"></td>
                    <td><input type="number" name="midi" value="<%= ligne.getMidi() %>"></td>
                    <td><input type="number" name="soir" value="<%= ligne.getSoir() %>"></td>
                    <td><input type="number" name="dureeJours" value="<%= ligne.getDureeJours() %>"></td>
                    <td><button class="btn remove" type="button" data-remove>Retirer</button></td>
                </tr>
            <%
                }
            %>
            </tbody>
        </table>
        <button class="btn add" type="button" id="ajouter-ligne">+ Ajouter un médicament</button>
        <div class="nouveau-medicament">
            <label for="nouveauMedicament">Médicament absent de la liste ? Créez-le ici</label>
            <input id="nouveauMedicament" type="text" maxlength="150" placeholder="Ex. : Diclofénac 50 mg" autocomplete="off">
            <button class="btn add" type="button" id="creer-medicament">Créer le médicament</button>
            <span id="retour-medicament" class="hint" role="status"></span>
        </div>

        <template id="modele-ligne">
            <tr>
                <td class="num"></td>
                <td>
                    <select name="medicamentId">
                        <option value="">Choisir un médicament</option>
                    <% for (model.Medicament m : medicaments) { %>
                        <option value="<%= m.getId() %>"><%= escapeHtml(m.getNom()) %></option>
                    <% } %>
                    </select>
                </td>
                <td><input type="number" name="matin" value="0"></td>
                <td><input type="number" name="midi" value="0"></td>
                <td><input type="number" name="soir" value="0"></td>
                <td><input type="number" name="dureeJours"></td>
                <td><button class="btn remove" type="button" data-remove>Retirer</button></td>
            </tr>
        </template>

        <p style="margin-top: 28px;">
            <button class="btn primary" type="submit" id="enregistrer">Enregistrer la consultation</button>
            <a class="back" href="${pageContext.request.contextPath}/patient">Annuler</a>
        </p>
    </form>

    <script>
        var corps = document.getElementById("lignes");
        var modele = document.getElementById("modele-ligne");

        function ajouterLigne() {
            corps.appendChild(modele.content.cloneNode(true));
        }

        document.getElementById("ajouter-ligne").addEventListener("click", ajouterLigne);

        corps.addEventListener("click", function (event) {
            var bouton = event.target.closest("[data-remove]");
            if (bouton) {
                bouton.closest("tr").remove();
            }
        });

        // Une ligne entierement vide est retiree avant l'envoi, pour ne pas bloquer la saisie.
        document.getElementById("consultation-form").addEventListener("submit", function (event) {
            var vides = [];
            corps.querySelectorAll("tr").forEach(function (ligne) {
                var medicament = ligne.querySelector("[name=medicamentId]").value;
                var matin = ligne.querySelector("[name=matin]").value;
                var midi = ligne.querySelector("[name=midi]").value;
                var soir = ligne.querySelector("[name=soir]").value;
                var duree = ligne.querySelector("[name=dureeJours]").value;
                var rienSaisi = medicament === "" && duree === "" && (matin === "" || matin === "0")
                        && (midi === "" || midi === "0") && (soir === "" || soir === "0");
                if (rienSaisi) {
                    vides.push(ligne);
                }
            });
            vides.forEach(function (ligne) { ligne.remove(); });
            // Evite le double clic : le bouton est bloque apres l'envoi.
            document.getElementById("enregistrer").disabled = true;
        });

                var contexte = "<%= request.getContextPath() %>";
        var champMedicament = document.getElementById("nouveauMedicament");
        var boutonMedicament = document.getElementById("creer-medicament");
        var retourMedicament = document.getElementById("retour-medicament");

        function afficherRetour(texte, estErreur) {
            retourMedicament.textContent = texte;
            retourMedicament.className = estErreur ? "erreur-js" : "hint";
        }

        function ajouterOption(id, nom) {
            var listes = Array.prototype.slice.call(corps.querySelectorAll("select"));
            listes = listes.concat(Array.prototype.slice.call(modele.content.querySelectorAll("select")));
            listes.forEach(function (liste) {
                var option = document.createElement("option");
                option.value = id;
                option.textContent = nom;
                liste.appendChild(option);
            });
        }

        function selectionnerDansUneLigne(id) {
            var libre = null;
            corps.querySelectorAll("select[name=medicamentId]").forEach(function (liste) {
                if (libre === null && liste.value === "") {
                    libre = liste;
                }
            });
            if (libre === null) {
                ajouterLigne();
                var listes = corps.querySelectorAll("select[name=medicamentId]");
                libre = listes[listes.length - 1];
            }
            libre.value = String(id);
        }

        function creerMedicament() {
            var nom = champMedicament.value.trim();
            if (nom === "") {
                afficherRetour("Saisissez le nom du médicament.", true);
                return;
            }
            boutonMedicament.disabled = true;
            fetch(contexte + "/medicament/create", {
                method: "POST",
                headers: { "Content-Type": "application/x-www-form-urlencoded; charset=UTF-8" },
                body: "nom=" + encodeURIComponent(nom),
                credentials: "same-origin"
            }).then(function (reponse) {
                return reponse.json();
            }).then(function (donnees) {
                if (donnees.erreur) {
                    afficherRetour(donnees.erreur, true);
                    return;
                }
                ajouterOption(donnees.id, donnees.nom);
                selectionnerDansUneLigne(donnees.id);
                champMedicament.value = "";
                afficherRetour("Médicament « " + donnees.nom + " » créé et sélectionné.", false);
            }).catch(function () {
                afficherRetour("Création impossible (connexion perdue ou session expirée).", true);
            }).then(function () {
                boutonMedicament.disabled = false;
            });
        }

        boutonMedicament.addEventListener("click", creerMedicament);
        champMedicament.addEventListener("keydown", function (event) {
            if (event.key === "Enter") {
                event.preventDefault();   // n'envoie pas la consultation
                creerMedicament();
            }
        });

        if (corps.children.length === 0) {
            ajouterLigne();
        }
    </script>
<% } %>
</body>
</html>
