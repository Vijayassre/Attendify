
<?php

header("Content-Type: application/json; charset=utf-8");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: POST, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type, Authorization, X-Participant-Reset-Key");

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    http_response_code(405);
    echo json_encode([
        'success' => false,
        'message' => 'POST required.'
    ]);
    exit;
}

try {

    $pdo = require __DIR__ . '/config/database.php';

    // Read JSON input
    $data = json_decode(file_get_contents('php://input'), true);

    if (!is_array($data)) {
        throw new InvalidArgumentException('Invalid JSON data.');
    }

    $email = trim($data['email'] ?? '');
    $password = $data['password'] ?? '';

    // Validate fields
    if ($email === '' || $password === '') {
        throw new InvalidArgumentException(
            'Email and password are required.'
        );
    }

    // Find user
    $stmt = $pdo->prepare(
        'SELECT id, name, email, password_hash, role
         FROM users
         WHERE email = :email'
    );

    $stmt->execute([
        'email' => $email
    ]);

    $user = $stmt->fetch();

    // Verify password
    if (
        !$user ||
        !password_verify($password, $user['password_hash'])
    ) {
        http_response_code(401);

        echo json_encode([
            'success' => false,
            'message' => 'Invalid email or password.'
        ]);

        exit;
    }

    // Configure session storage
    require __DIR__ . '/config/session.php';

    // Start authenticated session
    session_start();
    session_regenerate_id(true);

    $_SESSION['user_id'] = $user['id'];

    // Remove password hash
    unset($user['password_hash']);

    // Successful login response
    echo json_encode([
        'success' => true,
        'message' => 'Login successful.',
        'user' => $user,
        'session_id' => session_id()
    ]);

} catch (InvalidArgumentException $e) {

    http_response_code(400);

    echo json_encode([
        'success' => false,
        'message' => $e->getMessage()
    ]);

} catch (Throwable $e) {

    error_log($e->getMessage());

    http_response_code(500);

    echo json_encode([
        'success' => false,
        'message' => 'Server error. Please try again.'
    ]);
}
