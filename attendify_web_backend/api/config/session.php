
<?php

$sessionDirectory = '/app/.data/sessions';

if (!is_dir($sessionDirectory) || !is_writable($sessionDirectory)) {
    throw new RuntimeException('Session directory is not available.');
}

if (session_status() === PHP_SESSION_NONE) {
    session_save_path($sessionDirectory);

    ini_set('session.use_strict_mode', '1');
    ini_set('session.use_only_cookies', '0');
    ini_set('session.use_trans_sid', '0');

    session_set_cookie_params([
        'lifetime' => 0,
        'path' => '/',
        'secure' => true,
        'httponly' => true,
        'samesite' => 'Lax'
    ]);
}
