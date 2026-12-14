<?php
declare(strict_types=1);

require_once __DIR__ . '/config.php';

ini_set('session.use_strict_mode', '1');
$isHttps = isset($_SERVER['HTTPS']) && strtolower((string) $_SERVER['HTTPS']) !== 'off';
if (!$isHttps && getenv('APP_REQUIRE_HTTPS') !== '0') {
    http_response_code(403);
    exit('Cette page de données médicales doit être consultée en HTTPS.');
}
session_set_cookie_params([
    'httponly' => true,
    'secure' => $isHttps,
    'samesite' => 'Lax',
    'path' => '/',
]);
session_start();

header('Cache-Control: no-store, private');
header('X-Content-Type-Options: nosniff');
header('Referrer-Policy: no-referrer');

function escapeHtml(string $value): string
{
    return htmlspecialchars($value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
}

function validPatientId($value): ?int
{
    if (!is_string($value) && !is_int($value)) {
        return null;
    }
    $validated = filter_var($value, FILTER_VALIDATE_INT, [
        'options' => ['min_range' => 1],
    ]);
    return $validated === false ? null : $validated;
}

function verifyStoredPassword(string $password, string $encoded): bool
{
    $parts = explode('$', $encoded);
    if (count($parts) !== 4 || $parts[0] !== 'pbkdf2'
            || !ctype_digit($parts[1])) {
        return false;
    }

    $iterations = (int) $parts[1];
    $salt = base64_decode($parts[2], true);
    $expected = base64_decode($parts[3], true);
    if ($iterations < 1 || $iterations > 1000000
            || $salt === false || $expected === false || strlen($expected) !== 32) {
        return false;
    }

    $actual = hash_pbkdf2('sha256', $password, $salt, $iterations, 32, true);
    return hash_equals($expected, $actual);
}
