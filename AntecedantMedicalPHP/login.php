<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

$patientId = validPatientId($_SERVER['REQUEST_METHOD'] === 'POST'
    ? ($_POST['patient_id'] ?? null)
    : ($_GET['id'] ?? null));
if ($patientId === null) {
    http_response_code(400);
    exit('Identifiant patient invalide.');
}

if (empty($_SESSION['csrf_token'])) {
    $_SESSION['csrf_token'] = bin2hex(random_bytes(32));
}

$error = '';
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $csrfToken = $_POST['csrf_token'] ?? '';
    $emailInput = $_POST['email'] ?? '';
    $password = $_POST['mot_de_passe'] ?? '';

    if (!is_string($csrfToken) || !hash_equals($_SESSION['csrf_token'], $csrfToken)) {
        http_response_code(403);
        exit('Requête invalide. Rechargez la page et réessayez.');
    }
    if (!is_string($emailInput) || !is_string($password)) {
        http_response_code(400);
        exit('Données de connexion invalides.');
    }
    $email = trim($emailInput);

    try {
        $statement = databaseConnection()->prepare(
            'SELECT u.id, u.password_hash, r.code AS role_code '
            . 'FROM utilisateur u JOIN role_utilisateur r ON r.id = u.role_id '
            . 'WHERE LOWER(u.email) = LOWER(?)'
        );
        $statement->execute([$email]);
        $user = $statement->fetch();
    } catch (RuntimeException $exception) {
        error_log($exception->getMessage());
        http_response_code(500);
        $error = 'Le service de connexion est momentanément indisponible.';
        $user = false;
    }

    if (is_array($user) && verifyStoredPassword($password, $user['password_hash'])
            && in_array($user['role_code'], ['MEDECIN', 'PATIENT'], true)) {
        session_regenerate_id(true);
        $_SESSION['auth_user_id'] = (int) $user['id'];
        $_SESSION['auth_role'] = $user['role_code'];
        $_SESSION['csrf_token'] = bin2hex(random_bytes(32));
        header('Location: patient.php?id=' . $patientId, true, 303);
        exit;
    }

    if ($error === '') {
        $error = 'Email ou mot de passe incorrect.';
    }
}
?>
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Connexion à la fiche patient</title>
    <link rel="stylesheet" href="styles.css">
</head>
<body>
    <main class="page-shell">
        <section class="card">
            <div class="brand">
                <span class="brand-mark" aria-hidden="true">+</span>
                <span>Santé Patient</span>
            </div>
            <h1>Connexion requise</h1>
            <p class="subtitle">Connectez-vous pour consulter la fiche médicale.</p>
        <?php if ($error !== ''): ?>
            <p class="alert" role="alert"><?= escapeHtml($error) ?></p>
        <?php endif; ?>
        <form method="post" action="login.php">
            <input type="hidden" name="patient_id" value="<?= $patientId ?>">
            <input type="hidden" name="csrf_token" value="<?= escapeHtml($_SESSION['csrf_token']) ?>">
            <div class="form-group">
                <label for="email">Email</label>
                <input id="email" name="email" type="email"
                       autocomplete="username" required>
            </div>
            <div class="form-group">
                <label for="mot_de_passe">Mot de passe</label>
                <div class="password-wrap">
                    <input id="mot_de_passe" name="mot_de_passe" type="password"
                           autocomplete="current-password" required>
                    <button class="password-toggle" type="button"
                            aria-label="Afficher le mot de passe"
                            aria-controls="mot_de_passe" aria-pressed="false">
                        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor"
                             stroke-width="2" stroke-linecap="round" stroke-linejoin="round"
                             aria-hidden="true">
                            <path d="M2 12s3.5-6 10-6 10 6 10 6-3.5 6-10 6S2 12 2 12Z"/>
                            <circle cx="12" cy="12" r="3"/>
                        </svg>
                    </button>
                </div>
            </div>
            <button class="button button-full" type="submit">Se connecter</button>
        </form>
        </section>
    </main>
    <script>
        const passwordInput = document.getElementById("mot_de_passe");
        const passwordToggle = document.querySelector(".password-toggle");
        passwordToggle.addEventListener("click", function () {
            const visible = passwordInput.type === "text";
            passwordInput.type = visible ? "password" : "text";
            passwordToggle.setAttribute("aria-pressed", String(!visible));
            passwordToggle.setAttribute(
                "aria-label",
                visible ? "Afficher le mot de passe" : "Masquer le mot de passe"
            );
        });
    </script>
</body>
</html>
