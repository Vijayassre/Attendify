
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

    // Get workshop ID from URL
    $workshopId = filter_input(
        INPUT_GET,
        'workshop_id',
        FILTER_VALIDATE_INT
    );

    if (!$workshopId || $workshopId <= 0) {
        http_response_code(400);
        throw new InvalidArgumentException(
            'Valid workshop ID is required.'
        );
    }

    // Check whether workshop exists
    $stmt = $pdo->prepare(
        'SELECT id, title FROM workshops WHERE id = :id'
    );

    $stmt->execute([
        'id' => $workshopId
    ]);

    $workshop = $stmt->fetch();

    if (!$workshop) {
        http_response_code(404);
        throw new RuntimeException('Workshop not found.');
    }

    // Retrieve enrolled participants
    $stmt = $pdo->prepare(
        "SELECT
            wp.id AS enrollment_id,
            u.name,
            u.email,
            wp.attendance_status,
            wp.enrolled_at
        FROM workshop_participants wp
        INNER JOIN users u
            ON wp.user_id = u.id
        WHERE wp.workshop_id = :workshop_id
        ORDER BY u.name ASC"
    );

    $stmt->execute([
        'workshop_id' => $workshopId
    ]);

    $participants = $stmt->fetchAll();

    // Return workshop and participant details
    echo json_encode([
        'success' => true,
        'workshop' => $workshop,
        'participants' => $participants
    ]);

} catch (InvalidArgumentException $e) {

    http_response_code(400);

    echo json_encode([
        'success' => false,
        'message' => $e->getMessage()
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
        'message' => 'Unable to retrieve participants.'
    ]);
}
