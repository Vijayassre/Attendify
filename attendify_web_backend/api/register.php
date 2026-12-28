
<?php
header("Content-Type: application/json; charset=utf-8");
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

// Handle browser preflight request
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

// Only POST requests are allowed
if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    http_response_code(405);
    echo json_encode([
        'success' => false,
        'message' => 'POST method required.'
    ]);
    exit;
}

try {

    // Connect to SQLite database
    $pdo = require __DIR__ . '/config/database.php';

    // Read JSON input
    $input = json_decode(file_get_contents('php://input'), true);

    if (!is_array($input)) {
        throw new InvalidArgumentException('Invalid JSON data.');
    }

    // Get registration details
    $name = trim($input['name'] ?? '');
    $email = trim($input['email'] ?? '');
    $password = $input['password'] ?? '';
    $confirmPassword = $input['confirm_password'] ?? '';

    // Validate required fields
    if (
        $name === '' ||
        $email === '' ||
        $password === '' ||
        $confirmPassword === ''
    ) {
        throw new InvalidArgumentException('All fields are required.');
    }

    // Validate name
    if (strlen($name) > 100) {
        throw new InvalidArgumentException(
            'Name must not exceed 100 characters.'
        );
    }

    // Validate email
    if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
        throw new InvalidArgumentException('Invalid email address.');
    }

    // Check password confirmation
    if ($password !== $confirmPassword) {
        throw new InvalidArgumentException('Passwords do not match.');
    }

    // Check password length
    if (strlen($password) < 8) {
        throw new InvalidArgumentException(
            'Password must contain at least 8 characters.'
        );
    }

    // Check whether email already exists
    $check = $pdo->prepare(
        'SELECT id FROM users WHERE email = :email'
    );

    $check->execute([
        'email' => $email
    ]);

    if ($check->fetch()) {
        http_response_code(409);

        echo json_encode([
            'success' => false,
            'message' => 'Email already registered.'
        ]);

        exit;
    }

    // Securely hash password
    $passwordHash = password_hash(
        $password,
        PASSWORD_DEFAULT
    );

    // Insert new participant
    $stmt = $pdo->prepare(
        'INSERT INTO users (name, email, password_hash, role)
         VALUES (:name, :email, :password_hash, :role)'
    );

    $stmt->execute([
        'name' => $name,
        'email' => $email,
        'password_hash' => $passwordHash,
        'role' => 'participant'
    ]);

    http_response_code(201);

    echo json_encode([
        'success' => true,
        'message' => 'Registration successful!'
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
