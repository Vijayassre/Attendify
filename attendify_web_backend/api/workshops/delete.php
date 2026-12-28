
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
    echo json_encode([
        'success' => false,
        'message' => 'POST required.'
    ]);
    exit;
}

try {
    // Check admin session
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
        throw new RuntimeException('Please login first.');
    }

    require __DIR__ . '/../config/session.php';

    session_id($token);
    session_start();

    if (!isset($_SESSION['user_id'])) {
        http_response_code(401);
        throw new RuntimeException('Invalid session.');
    }

    // Connect to database
    $pdo = require __DIR__ . '/../config/database.php';

    // Verify admin role
    $stmt = $pdo->prepare(
        'SELECT role FROM users WHERE id = :id'
    );

    $stmt->execute([
        'id' => $_SESSION['user_id']
    ]);

    $user = $stmt->fetch();

    if (!$user || $user['role'] !== 'admin') {
        http_response_code(403);
        throw new RuntimeException('Admin access required.');
    }

    // Read JSON input
    $data = json_decode(file_get_contents('php://input'), true);

    if (!is_array($data)) {
        throw new InvalidArgumentException('Invalid JSON data.');
    }

    $id = filter_var(
        $data['id'] ?? null,
        FILTER_VALIDATE_INT
    );

    if (!$id || $id <= 0) {
        throw new InvalidArgumentException(
            'Valid workshop ID is required.'
        );
    }

    // Check workshop exists
    $stmt = $pdo->prepare(
        'SELECT id, status FROM workshops WHERE id = :id'
    );

    $stmt->execute(['id' => $id]);

    $workshop = $stmt->fetch();

    if (!$workshop) {
        http_response_code(404);
        throw new RuntimeException('Workshop not found.');
    }

    if ($workshop['status'] === 'cancelled') {
        throw new InvalidArgumentException(
            'Workshop is already cancelled.'
        );
    }

    // Soft cancel workshop
    $stmt = $pdo->prepare(
        "UPDATE workshops
         SET status = 'cancelled'
         WHERE id = :id"
    );

    $stmt->execute(['id' => $id]);

    echo json_encode([
        'success' => true,
        'message' => 'Workshop cancelled successfully.'
    ]);

} catch (InvalidArgumentException $e) {
    http_response_code(400);

    echo json_encode([
        'success' => false,
        'message' => $e->getMessage()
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
        'message' => 'Server error. Please try again.'
    ]);
}
