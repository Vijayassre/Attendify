
<?php

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    http_response_code(405);
    echo json_encode([
        'success' => false,
        'message' => 'GET required.'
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

    if (!$user || $user['role'] !== 'participant') {
        http_response_code(403);
        throw new RuntimeException('Participant access required.');
    }

    $sql = "
        SELECT
            w.id,
            w.title,
            w.description,
            w.venue,
            w.workshop_date,
            w.workshop_time,
            w.workshop_end_time,
            w.capacity,
            w.status,

            COUNT(wp.id) AS enrolled_count,

            CASE
                WHEN EXISTS (
                    SELECT 1
                    FROM workshop_participants my_wp
                    WHERE my_wp.workshop_id = w.id
                    AND my_wp.user_id = :user_id
                )
                THEN 1
                ELSE 0
            END AS is_enrolled

        FROM workshops w

        LEFT JOIN workshop_participants wp
            ON w.id = wp.workshop_id

        GROUP BY w.id

        ORDER BY w.created_at DESC, w.id DESC
    ";

    $stmt = $pdo->prepare($sql);

    $stmt->execute([
        'user_id' => $_SESSION['user_id']
    ]);

    $workshops = $stmt->fetchAll(PDO::FETCH_ASSOC);

    foreach ($workshops as &$workshop) {
        $workshop['is_enrolled'] =
            (bool) $workshop['is_enrolled'];
    }

    unset($workshop);

    echo json_encode([
        'success' => true,
        'workshops' => $workshops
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
        'message' => 'Unable to retrieve workshops.'
    ]);
}
