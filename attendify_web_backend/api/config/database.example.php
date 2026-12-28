
<?php

// Example SQLite database configuration for Attendify.
// Copy this file to database.php for local setup.

$dbDirectory = dirname(__DIR__, 2) . '/.data';
$dbPath = $dbDirectory . '/workshop.sqlite';

try {

    // Create the database directory if it does not exist.
    if (!is_dir($dbDirectory)) {
        mkdir($dbDirectory, 0700, true);
    }

    if (!is_dir($dbDirectory) || !is_writable($dbDirectory)) {
        throw new RuntimeException('Database directory is not writable.');
    }

    // Connect to SQLite using PDO.
    $pdo = new PDO('sqlite:' . $dbPath);

    $pdo->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
    $pdo->setAttribute(PDO::ATTR_DEFAULT_FETCH_MODE, PDO::FETCH_ASSOC);

    $pdo->exec('PRAGMA busy_timeout = 5000');
    $pdo->exec('PRAGMA foreign_keys = ON');

    return $pdo;

} catch (Throwable $e) {
    error_log('Database error: ' . $e->getMessage());
    throw new RuntimeException('Database connection failed.');
}
