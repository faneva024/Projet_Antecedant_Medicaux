<?php
declare(strict_types=1);

require_once __DIR__ . '/bootstrap.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    http_response_code(405);
    header('Allow: POST');
    exit;
}

$csrfToken = $_POST['csrf_token'] ?? '';
$patientId = validPatientId($_POST['patient_id'] ?? null);
if (!is_string($csrfToken) || empty($_SESSION['csrf_token'])
        || !hash_equals($_SESSION['csrf_token'], $csrfToken) || $patientId === null) {
    http_response_code(403);
    exit('Requête invalide.');
}

$_SESSION = [];
$cookie = session_get_cookie_params();
setcookie(session_name(), '', [
    'expires' => time() - 42000,
    'path' => $cookie['path'],
    'domain' => $cookie['domain'],
    'secure' => $cookie['secure'],
    'httponly' => $cookie['httponly'],
    'samesite' => $cookie['samesite'],
]);
session_destroy();
header('Location: login.php?id=' . $patientId, true, 303);
