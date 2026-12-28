
<?php

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

// Handle browser preflight
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

// Only allow GET requests
if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    http_response_code(405);
    echo json_encode([
        'success' => false,
        'message' => 'GET required.'
    ]);
    exit;
}

try {

    // Check login session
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

    // Configure and restore authenticated session
    require __DIR__ . '/config/session.php';
  
    session_id($token);
    session_start();

    if (!isset($_SESSION['user_id'])) {
        http_response_code(401);
        throw new RuntimeException('Invalid session.');
    }

    // Connect to SQLite database
    $pdo = require __DIR__ . '/config/database.php';

    // Check participant role
    $stmt = $pdo->prepare(
        'SELECT role FROM users WHERE id = :id'
    );

    $stmt->execute([
        'id' => $_SESSION['user_id']
    ]);

    $user = $stmt->fetch();

    if (!$user || $user['role'] !== 'participant') {
        http_response_code(403);
        throw new RuntimeException(
            'Participant access required.'
        );
    }

    // Retrieve participant's enrolled workshops
    $stmt = $pdo->prepare(
        "SELECT
            w.id,
            w.title,
            w.description,
            w.venue,
            w.workshop_date,
            w.workshop_time,
            w.workshop_end_time,
            w.capacity,
            w.status,
            wp.attendance_status,
            wp.enrolled_at,
            CASE
                WHEN wp.attendance_status = 'verified'
                THEN 'Eligible'
                ELSE 'Not eligible'
            END AS certificate_status
        FROM workshop_participants wp
        INNER JOIN workshops w
            ON wp.workshop_id = w.id
        WHERE wp.user_id = :user_id
        ORDER BY w.created_at DESC, w.id DESC"
    );

    $stmt->execute([
        'user_id' => $_SESSION['user_id']
    ]);

    $workshops = $stmt->fetchAll();

    echo json_encode([
        'success' => true,
        'workshops' => $workshops
    ]);

} catch (RuntimeException $e) {

    if (http_response_code() < 400) {
        http_response_code(400);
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
        'message' => 'Unable to retrieve your workshops.'
    ]);
}
