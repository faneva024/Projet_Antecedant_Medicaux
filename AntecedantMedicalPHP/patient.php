<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

$patientId = validPatientId($_GET['id'] ?? null);
if ($patientId === null) {
    http_response_code(400);
    exit('Identifiant patient invalide.');
}

$userId = $_SESSION['auth_user_id'] ?? null;
$role = $_SESSION['auth_role'] ?? null;
if (!is_int($userId) || !in_array($role, ['MEDECIN', 'PATIENT'], true)) {
    header('Location: login.php?id=' . $patientId, true, 302);
    exit;
}

try {
    $connection = databaseConnection();
    $roleStatement = $connection->prepare(
        'SELECT r.code FROM utilisateur u '
        . 'JOIN role_utilisateur r ON r.id = u.role_id WHERE u.id = ?'
    );
    $roleStatement->execute([$userId]);
    $currentRole = $roleStatement->fetchColumn();
    if ($currentRole !== $role) {
        $_SESSION = [];
        session_destroy();
        header('Location: login.php?id=' . $patientId, true, 302);
        exit;
    }
    if ($role === 'PATIENT' && $userId !== $patientId) {
        http_response_code(403);
        exit('Vous ne pouvez consulter que votre propre fiche.');
    }

    $statement = $connection->prepare(
        'SELECT u.id, u.nom, u.prenom, u.date_naissance, u.telephone, u.adresse, '
        . 's.libelle AS sexe_libelle '
        . 'FROM utilisateur u '
        . 'JOIN role_utilisateur r ON r.id = u.role_id '
        . 'LEFT JOIN sexe s ON s.id = u.sexe_id '
        . 'WHERE u.id = ? AND r.code = ?'
    );
    $statement->execute([$patientId, 'PATIENT']);
    $patient = $statement->fetch();

    // Consultations du patient (la plus récente d'abord) et lignes de leurs ordonnances.
    $consultations = [];
    $lignesParConsultation = [];
    if (is_array($patient)) {
        $consultationStatement = $connection->prepare(
            'SELECT c.id, DATE_FORMAT(c.date_consultation, \'%d/%m/%Y %H:%i\') AS date_affichage, '
            . 'TRIM(CONCAT_WS(\' \', m.prenom, m.nom)) AS medecin_nom, '
            . 'c.tension_systolique, c.tension_diastolique, c.poids, c.temperature, c.bpm '
            . 'FROM consultation c '
            . 'JOIN utilisateur m ON m.id = c.medecin_id '
            . 'WHERE c.patient_id = ? '
            . 'ORDER BY c.date_consultation DESC, c.id DESC'
        );
        $consultationStatement->execute([$patientId]);
        $consultations = $consultationStatement->fetchAll();

        $ligneStatement = $connection->prepare(
            'SELECT o.consultation_id, md.nom AS medicament_nom, '
            . 'l.matin, l.midi, l.soir, l.duree_jours '
            . 'FROM ordonnance_ligne l '
            . 'JOIN ordonnance o ON o.id = l.ordonnance_id '
            . 'JOIN consultation c ON c.id = o.consultation_id '
            . 'JOIN medicament md ON md.id = l.medicament_id '
            . 'WHERE c.patient_id = ? '
            . 'ORDER BY l.ordonnance_id, l.id'
        );
        $ligneStatement->execute([$patientId]);
        foreach ($ligneStatement->fetchAll() as $ligne) {
            $lignesParConsultation[(int) $ligne['consultation_id']][] = $ligne;
        }
    }
} catch (RuntimeException $exception) {
    error_log($exception->getMessage());
    http_response_code(500);
    exit('Le service des fiches est momentanément indisponible.');
}

if (!is_array($patient)) {
    http_response_code(404);
    exit('Fiche patient introuvable.');
}
?>
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Fiche médicale</title>
    <link rel="stylesheet" href="styles.css">
</head>
<body>
    <main class="page-shell">
        <section class="card">
            <div class="brand">
                <span class="brand-mark" aria-hidden="true">+</span>
                <span>Santé Patient</span>
            </div>
            <div class="record-header">
                <div>
                    <h1>Fiche médicale</h1>
                    <p class="subtitle">Informations personnelles et coordonnées du patient.</p>
                </div>
                <span class="record-badge">Patient <?= $patientId ?></span>
            </div>
            <dl class="details-grid">
                <div class="detail">
                    <dt>Nom</dt><dd><?= escapeHtml($patient['nom'] ?? '') ?></dd>
                </div>
                <div class="detail">
                    <dt>Prénom</dt><dd><?= escapeHtml($patient['prenom'] ?? '') ?></dd>
                </div>
                <div class="detail">
                    <dt>Date de naissance</dt><dd><?= escapeHtml($patient['date_naissance'] ?? '') ?></dd>
                </div>
                <div class="detail">
                    <dt>Téléphone</dt><dd><?= escapeHtml($patient['telephone'] ?? '') ?></dd>
                </div>
                <div class="detail">
                    <dt>Adresse</dt><dd><?= escapeHtml($patient['adresse'] ?? '') ?></dd>
                </div>
                <div class="detail">
                    <dt>Sexe</dt><dd><?= escapeHtml($patient['sexe_libelle'] ?? '') ?></dd>
                </div>
            </dl>
            <section class="consultations">
                <h2>Consultations et ordonnances</h2>
                <?php if (count($consultations) === 0): ?>
                    <p class="empty">Aucune consultation enregistrée.</p>
                <?php endif; ?>
                <?php foreach ($consultations as $consultation): ?>
                    <?php $lignes = $lignesParConsultation[(int) $consultation['id']] ?? []; ?>
                    <article class="consultation-card">
                        <h3>Consultation du <?= escapeHtml((string) $consultation['date_affichage']) ?></h3>
                        <p class="doctor">Médecin : <?= escapeHtml((string) $consultation['medecin_nom']) ?></p>
                        <ul class="vitals">
                            <li>Tension : <strong><?= (int) $consultation['tension_systolique'] ?>/<?= (int) $consultation['tension_diastolique'] ?></strong></li>
                            <li>Poids : <strong><?= escapeHtml(number_format((float) $consultation['poids'], 1, '.', '')) ?> kg</strong></li>
                            <li>Température : <strong><?= escapeHtml(number_format((float) $consultation['temperature'], 1, '.', '')) ?> °C</strong></li>
                            <li>BPM : <strong><?= (int) $consultation['bpm'] ?></strong></li>
                        </ul>
                        <?php if (count($lignes) === 0): ?>
                            <p class="empty">Aucune ordonnance pour cette consultation.</p>
                        <?php else: ?>
                            <div class="table-wrap">
                                <table class="prescription">
                                    <thead>
                                        <tr><th>Médicament</th><th>Matin</th><th>Midi</th><th>Soir</th><th>Traitement</th></tr>
                                    </thead>
                                    <tbody>
                                    <?php foreach ($lignes as $ligne): ?>
                                        <tr>
                                            <td><?= escapeHtml((string) $ligne['medicament_nom']) ?></td>
                                            <td><?= (int) $ligne['matin'] ?></td>
                                            <td><?= (int) $ligne['midi'] ?></td>
                                            <td><?= (int) $ligne['soir'] ?></td>
                                            <td><?= (int) $ligne['duree_jours'] ?> jour<?= (int) $ligne['duree_jours'] > 1 ? 's' : '' ?></td>
                                        </tr>
                                    <?php endforeach; ?>
                                    </tbody>
                                </table>
                            </div>
                        <?php endif; ?>
                    </article>
                <?php endforeach; ?>
            </section>
            <div class="record-actions">
                <form method="post" action="logout.php">
                    <input type="hidden" name="patient_id" value="<?= $patientId ?>">
                    <input type="hidden" name="csrf_token"
                           value="<?= escapeHtml($_SESSION['csrf_token']) ?>">
                    <button class="button button-secondary" type="submit">Se déconnecter</button>
                </form>
            </div>
        </section>
    </main>
</body>
</html>
