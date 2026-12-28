
<?php

header('Content-Type: application/json');

try {
    $pdo = require __DIR__ . '/../config/database.php';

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
            COUNT(wp.id) AS enrolled_count
        FROM workshops w
        LEFT JOIN workshop_participants wp
            ON w.id = wp.workshop_id
        GROUP BY w.id
        ORDER BY w.created_at DESC, w.id DESC
    ";

    $stmt = $pdo->query($sql);
    $workshops = $stmt->fetchAll(PDO::FETCH_ASSOC);

    echo json_encode([
        'success' => true,
        'workshops' => $workshops
    ]);

} catch (Throwable $e) {
    error_log('Workshop list error: ' . $e->getMessage());

    http_response_code(500);

    echo json_encode([
        'success' => false,
        'message' => 'Unable to retrieve workshops.'
    ]);
}
