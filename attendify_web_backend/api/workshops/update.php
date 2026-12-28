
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

    require __DIR__ . '/../config/session.php';

    session_id($token);
    session_start();

    if (!isset($_SESSION['user_id'])) {
        http_response_code(401);
        throw new RuntimeException('Invalid session.');
    }

    $pdo = require __DIR__ . '/../config/database.php';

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

    $data = json_decode(file_get_contents('php://input'), true);

    if (!is_array($data)) {
        throw new InvalidArgumentException('Invalid JSON data.');
    }

    $id = filter_var(
        $data['id'] ?? null,
        FILTER_VALIDATE_INT
    );

    $title = trim($data['title'] ?? '');
    $description = trim($data['description'] ?? '');
    $venue = trim($data['venue'] ?? '');
    $workshopDate = trim($data['workshop_date'] ?? '');
    $workshopTime = trim($data['workshop_time'] ?? '');
    $workshopEndTime = trim($data['workshop_end_time'] ?? '');

    $capacity = filter_var(
        $data['capacity'] ?? null,
        FILTER_VALIDATE_INT
    );

    if (
        !$id ||
        $title === '' ||
        $description === '' ||
        $venue === '' ||
        $workshopDate === '' ||
        $workshopTime === '' ||
        $workshopEndTime === '' ||
        $capacity === false ||
        $capacity === null ||
        $capacity <= 0
    ) {
        throw new InvalidArgumentException(
            'Please provide all workshop details correctly.'
        );
    }

    $timePattern = '/^(0[1-9]|1[0-2]):[0-5][0-9] (AM|PM)$/';

    if (!preg_match($timePattern, $workshopTime)) {
        throw new InvalidArgumentException('Invalid start time.');
    }

    if (!preg_match($timePattern, $workshopEndTime)) {
        throw new InvalidArgumentException('Invalid end time.');
    }

    $startTime = DateTime::createFromFormat('h:i A', $workshopTime);
    $endTime = DateTime::createFromFormat('h:i A', $workshopEndTime);

    if ($endTime <= $startTime) {
        throw new InvalidArgumentException(
            'End time must be later than start time.'
        );
    }

    $stmt = $pdo->prepare(
        'SELECT id FROM workshops WHERE id = :id'
    );

    $stmt->execute(['id' => $id]);

    if (!$stmt->fetch()) {
        http_response_code(404);
        throw new RuntimeException('Workshop not found.');
    }

    $stmt = $pdo->prepare(
        'SELECT COUNT(*) FROM workshop_participants
         WHERE workshop_id = :id'
    );

    $stmt->execute(['id' => $id]);

    $enrolledCount = (int) $stmt->fetchColumn();

    if ($capacity < $enrolledCount) {
        throw new InvalidArgumentException(
            'Capacity cannot be less than the current enrolment count.'
        );
    }

    $stmt = $pdo->prepare(
        "UPDATE workshops SET
            title = :title,
            description = :description,
            venue = :venue,
            workshop_date = :workshop_date,
            workshop_time = :workshop_time,
            workshop_end_time = :workshop_end_time,
            capacity = :capacity
         WHERE id = :id"
    );

    $stmt->execute([
        'title' => $title,
        'description' => $description,
        'venue' => $venue,
        'workshop_date' => $workshopDate,
        'workshop_time' => $workshopTime,
        'workshop_end_time' => $workshopEndTime,
        'capacity' => $capacity,
        'id' => $id
    ]);

    echo json_encode([
        'success' => true,
        'message' => 'Workshop updated successfully.'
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
