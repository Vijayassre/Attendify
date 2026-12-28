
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

    require __DIR__ . '/config/session.php';

    session_id($token);
    session_start();

    if (!isset($_SESSION['user_id'])) {
        http_response_code(401);
        throw new RuntimeException('Invalid session.');
    }

    // Connect to database
    $pdo = require __DIR__ . '/config/database.php';

    // Check participant role
    $stmt = $pdo->prepare(
        'SELECT role FROM users WHERE id = :id'
    );
    $stmt->execute(['id' => $_SESSION['user_id']]);
    $user = $stmt->fetch();

    if (!$user || $user['role'] !== 'participant') {
        http_response_code(403);
        throw new RuntimeException('Participant access required.');
    }

    // Read workshop ID
    $data = json_decode(file_get_contents('php://input'), true);
    $workshopId = filter_var(
        $data['workshop_id'] ?? null,
        FILTER_VALIDATE_INT
    );

    if (!$workshopId || $workshopId <= 0) {
        http_response_code(400);
        throw new RuntimeException('Invalid workshop ID.');
    }

    // Start transaction with write lock
    $pdo->exec('BEGIN IMMEDIATE');

    // Find active workshop
    $stmt = $pdo->prepare(
        "SELECT capacity FROM workshops
         WHERE id = :id AND status = 'active'"
    );
    $stmt->execute(['id' => $workshopId]);
    $workshop = $stmt->fetch();

    if (!$workshop) {
        throw new RuntimeException('Workshop not available.');
    }

    // Check duplicate enrolment
    $stmt = $pdo->prepare(
        'SELECT id FROM workshop_participants
         WHERE user_id = :user_id AND workshop_id = :workshop_id'
    );
    $stmt->execute([
        'user_id' => $_SESSION['user_id'],
        'workshop_id' => $workshopId
    ]);

    if ($stmt->fetch()) {
        throw new RuntimeException('You are already enrolled.');
    }

    // Check available seats
    $stmt = $pdo->prepare(
        'SELECT COUNT(*) FROM workshop_participants
         WHERE workshop_id = :id'
    );
    $stmt->execute(['id' => $workshopId]);
    $enrolledCount = (int) $stmt->fetchColumn();

    if ($enrolledCount >= (int) $workshop['capacity']) {
        throw new RuntimeException('Workshop is full.');
    }

    // Save enrolment
    $stmt = $pdo->prepare(
        "INSERT INTO workshop_participants
         (user_id, workshop_id, attendance_status)
         VALUES (:user_id, :workshop_id, 'pending')"
    );

    $stmt->execute([
        'user_id' => $_SESSION['user_id'],
        'workshop_id' => $workshopId
    ]);

    $pdo->exec('COMMIT');

    echo json_encode([
        'success' => true,
        'message' => 'Workshop enrolment successful.'
    ]);

} catch (RuntimeException $e) {
    if (isset($pdo) && $pdo->inTransaction()) {
        $pdo->exec('ROLLBACK');
    }

    if (http_response_code() < 400) {
        http_response_code(400);
    }

    echo json_encode([
        'success' => false,
        'message' => $e->getMessage()
    ]);

} catch (Throwable $e) {
    if (isset($pdo) && $pdo->inTransaction()) {
        $pdo->exec('ROLLBACK');
    }

    error_log($e->getMessage());
    http_response_code(500);

    echo json_encode([
        'success' => false,
        'message' => 'Server error. Please try again.'
    ]);
}
