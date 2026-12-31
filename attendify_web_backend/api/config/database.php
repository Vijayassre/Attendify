
<?php

$dbDirectory = dirname(__DIR__, 2) . '/.data';
$dbPath = $dbDirectory . '/workshop.sqlite';

try {

    // Create private database directory if needed
    if (!is_dir($dbDirectory)) {
        mkdir($dbDirectory, 0700, true);
    }

    if (!is_dir($dbDirectory) || !is_writable($dbDirectory)) {
        throw new RuntimeException('Database directory is not writable.');
    }

    $pdo = new PDO('sqlite:' . $dbPath);

    $pdo->setAttribute(
        PDO::ATTR_ERRMODE,
        PDO::ERRMODE_EXCEPTION
    );

    $pdo->setAttribute(
        PDO::ATTR_DEFAULT_FETCH_MODE,
        PDO::FETCH_ASSOC
    );

    $pdo->exec('PRAGMA busy_timeout = 5000');
    $pdo->exec('PRAGMA foreign_keys = ON');

    return $pdo;

} catch (Throwable $e) {
    error_log('Database error: ' . $e->getMessage());
    throw new RuntimeException('Database connection failed.');
}
