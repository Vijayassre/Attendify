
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

    $pdo = require __DIR__ . '/config/database.php';

    $stmt = $pdo->prepare(
        'SELECT role FROM users WHERE id = :id'
    );
    $stmt->execute(['id' => $_SESSION['user_id']]);
    $user = $stmt->fetch();

    if (!$user || $user['role'] !== 'admin') {
        http_response_code(403);
        throw new RuntimeException('Admin access required.');
    }

    $data = json_decode(file_get_contents('php://input'), true);

    if (!is_array($data)) {
        throw new InvalidArgumentException('Invalid JSON data.');
    }

    $enrollmentId = filter_var(
        $data['enrollment_id'] ?? null,
        FILTER_VALIDATE_INT
    );

    $status = $data['attendance_status'] ?? '';

    if (!$enrollmentId || $enrollmentId <= 0) {
        throw new InvalidArgumentException(
            'Valid enrollment ID is required.'
        );
    }

    if (!in_array($status, ['verified', 'absent'], true)) {
        throw new InvalidArgumentException(
            'Status must be verified or absent.'
        );
    }

    $stmt = $pdo->prepare(
        'SELECT id FROM workshop_participants WHERE id = :id'
    );
    $stmt->execute(['id' => $enrollmentId]);

    if (!$stmt->fetch()) {
        http_response_code(404);
        throw new RuntimeException('Enrolment record not found.');
    }

    $stmt = $pdo->prepare("
        UPDATE workshop_participants
        SET attendance_status = :status
        WHERE id = :id
    ");

    $stmt->execute([
        'status' => $status,
        'id' => $enrollmentId
    ]);

    echo json_encode([
        'success' => true,
        'message' => 'Attendance updated successfully.',
        'attendance_status' => $status,
        'certificate_status' =>
            $status === 'verified' ? 'Eligible' : 'Not eligible'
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
        'message' => 'Unable to update attendance.'
    ]);
}
