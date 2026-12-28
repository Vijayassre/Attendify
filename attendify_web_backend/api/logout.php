
<?php

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    http_response_code(405);
    exit(json_encode([
        'success' => false,
        'message' => 'POST required.'
    ]));
}

try {

    // Get session token
    $headers = function_exists('getallheaders')
        ? getallheaders()
        : [];

    $header = $_SERVER['HTTP_AUTHORIZATION']
        ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION']
        ?? $headers['Authorization']
        ?? $headers['authorization']
        ?? '';

    $token = preg_replace('/^Bearer\s+/i', '', trim($header));

    if ($token === '') {
        http_response_code(401);
        throw new RuntimeException('Token required.');
    }

    // Configure and restore existing session
    require __DIR__ . '/config/session.php';
  
    session_id($token);
    session_start();

    if (!isset($_SESSION['user_id'])) {
        http_response_code(401);
        throw new RuntimeException('Invalid session.');
    }

    // Destroy authenticated session
    $_SESSION = [];

    $sessionFile = session_save_path() . '/sess_' . session_id();

    session_destroy();

    if (is_file($sessionFile)) {
        unlink($sessionFile);
    }

    echo json_encode([
        'success' => true,
        'message' => 'Logout successful.'
    ]);

} catch (RuntimeException $e) {

    if (http_response_code() < 400) {
        http_response_code(401);
    }

    echo json_encode([
        'success' => false,
        'message' => $e->getMessage()
    ]);

} catch (Throwable $e) {

    error_log($e->getMessage());

    http_response_code(500);

    echo json_encode([
        'success' => false,
        'message' => 'Server error.'
    ]);
}
