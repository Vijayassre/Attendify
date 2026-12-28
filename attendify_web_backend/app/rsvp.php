<?php
// Everything index.php uses: the database, sessions, checking replies and drawing pages.

declare(strict_types=1);

// .data/ is private to your project, survives restarts and is never served to visitors.
const DATA_DIR = __DIR__ . '/../.data';
const ANSWERS = ['yes' => 'Coming', 'maybe' => 'Maybe', 'no' => "Can't make it"];
// Limits on new replies, so one visitor can't fill the list. Changing a reply doesn't count.
const MAX_REPLIES = 1000;
const NEW_REPLIES_PER_HOUR = 10; // from one address

/** Text made safe to print inside HTML. Use it for anything a visitor typed. */
function e(?string $text): string
{
    return htmlspecialchars($text ?? '', ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
}

/** A posted form field as trimmed text ('' when missing, or when someone sends a list instead of text). */
function field(string $name): string
{
    $value = $_POST[$name] ?? '';
    return is_string($value) ? trim($value) : '';
}

function database(): PDO
{
    static $db = null;
    if ($db === null) {
        is_dir(DATA_DIR) || mkdir(DATA_DIR, 0700, true);
        $db = new PDO('sqlite:' . DATA_DIR . '/rsvp.sqlite', null, null, [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        ]);
        $db->exec("CREATE TABLE IF NOT EXISTS replies (
            id INTEGER PRIMARY KEY,
            token TEXT NOT NULL UNIQUE,
            name TEXT NOT NULL UNIQUE COLLATE NOCASE,
            answer TEXT NOT NULL,
            guests INTEGER NOT NULL DEFAULT 0,
            note TEXT NOT NULL DEFAULT '',
            updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
        )");
        // When each new reply came, and from which address, kept for an hour for the limit in save_reply().
        $db->exec('CREATE TABLE IF NOT EXISTS recent (address TEXT NOT NULL, at INTEGER NOT NULL)');
    }
    return $db;
}

function start_session(): void
{
    // Sessions live in .data rather than PHP's default /tmp, which is emptied when the app sleeps.
    $dir = DATA_DIR . '/sessions';
    is_dir($dir) || mkdir($dir, 0700, true);
    session_save_path($dir);
    session_start(['cookie_httponly' => true, 'cookie_samesite' => 'Lax', 'use_strict_mode' => true]);
}

/**
 * The thank-you message saved before the redirect, shown once. A session is only opened when the browser
 * already has one, and an empty one is removed, so plain visits leave no files behind in .data/sessions.
 */
function take_flash(): ?string
{
    if (!isset($_COOKIE[session_name()])) {
        return null;
    }
    start_session();
    $flash = $_SESSION['flash'] ?? null;
    unset($_SESSION['flash']);
    if (!$_SESSION) {
        session_destroy();
        setcookie(session_name(), '', ['expires' => 1, 'path' => '/', 'httponly' => true, 'samesite' => 'Lax']);
    }
    return is_string($flash) ? $flash : null;
}

// The form carries a token that only this visitor's browser has, in a cookie other sites can't read or send
// with their own forms, so another site can't send replies in their name.
function csrf_token(): string
{
    static $token = null;
    if ($token === null) {
        $cookie = $_COOKIE['csrf'] ?? null;
        $token = is_string($cookie) && preg_match('/^[a-f0-9]{64}$/', $cookie) ? $cookie : bin2hex(random_bytes(32));
        if ($token !== $cookie) {
            setcookie('csrf', $token, ['path' => '/', 'httponly' => true, 'samesite' => 'Lax']);
        }
    }
    return $token;
}

function csrf_ok(): bool
{
    $sent = $_POST['csrf'] ?? '';
    $cookie = $_COOKIE['csrf'] ?? '';
    return is_string($sent) && is_string($cookie) && strlen($cookie) === 64 && hash_equals($cookie, $sent);
}

/** The cookie that lets a browser change its own reply later. */
function visitor_token(): ?string
{
    $token = $_COOKIE['rsvp'] ?? null;
    return is_string($token) && preg_match('/^[a-f0-9]{32}$/', $token) ? $token : null;
}

/** @return array{DateTimeImmutable, DateTimeImmutable} */
function event_times(array $event): array
{
    $start = new DateTimeImmutable($event['starts'], new DateTimeZone($event['timezone']));
    return [$start, $start->modify('+' . (int) $event['hours'] . ' hours')];
}

/** 'open' until it starts, then 'now', then 'over'. Replies close when it starts. */
function event_state(DateTimeImmutable $start, DateTimeImmutable $end): string
{
    $now = new DateTimeImmutable('now', $start->getTimezone());
    return $now < $start ? 'open' : ($now < $end ? 'now' : 'over');
}

/** "7pm", or "7:30pm" when there are minutes. */
function clock(DateTimeImmutable $time): string
{
    return $time->format($time->format('i') === '00' ? 'ga' : 'g:ia');
}

function my_reply(): ?array
{
    $token = visitor_token();
    if ($token === null) {
        return null;
    }
    $query = database()->prepare('SELECT * FROM replies WHERE token = ?');
    $query->execute([$token]);
    return $query->fetch() ?: null;
}

/** Every reply, grouped by answer: ['yes' => [...], 'maybe' => [...], 'no' => [...]]. */
function replies_by_answer(): array
{
    $groups = array_fill_keys(array_keys(ANSWERS), []);
    foreach (database()->query('SELECT * FROM replies ORDER BY updated_at, id') as $reply) {
        $groups[$reply['answer']][] = $reply;
    }
    return $groups;
}

/** What's wrong with a reply, as [field => message]. Empty means it's fine. */
function check_reply(array $form, array $event, DateTimeImmutable $start): array
{
    $errors = [];
    if ($start <= new DateTimeImmutable('now', $start->getTimezone())) {
        return ['form' => 'Replies closed when the event started.'];
    }
    if ($form['name'] === '') {
        $errors['name'] = "Add your name so people know who's coming.";
    } elseif (mb_strlen($form['name']) > 60) {
        $errors['name'] = 'Keep your name under 60 characters.';
    }
    if (!array_key_exists($form['answer'], ANSWERS)) {
        $errors['answer'] = 'Pick yes, maybe or no.';
    }
    $guests = filter_var($form['guests'] === '' ? '0' : $form['guests'], FILTER_VALIDATE_INT, ['options' => ['min_range' => 0, 'max_range' => $event['max_guests']]]);
    if ($guests === false) {
        $errors['guests'] = "You can bring up to {$event['max_guests']} people.";
    }
    if (mb_strlen($form['note']) > 200) {
        $errors['note'] = 'Keep the note under 200 characters.';
    }
    return $errors;
}

/** Adds this browser's reply, or updates it if it already sent one. Returns errors like check_reply(). */
function save_reply(array $form): array
{
    $db = database();
    $token = visitor_token() ?? bin2hex(random_bytes(16));
    $taken = $db->prepare('SELECT token FROM replies WHERE name = ?');
    $taken->execute([$form['name']]);
    $owner = $taken->fetchColumn();
    if ($owner !== false && $owner !== $token) {
        return ['name' => 'Someone has already replied as ' . $form['name'] . '. Add a surname or an initial.'];
    }
    $known = $db->prepare('SELECT 1 FROM replies WHERE token = ?');
    $known->execute([$token]);
    if ($known->fetchColumn() === false) {
        if ((int) $db->query('SELECT COUNT(*) FROM replies')->fetchColumn() >= MAX_REPLIES) {
            return ['form' => "The guest list is full, so your reply wasn't saved."];
        }
        $address = $_SERVER['REMOTE_ADDR'] ?? '';
        $db->prepare('DELETE FROM recent WHERE at < ?')->execute([time() - 3600]);
        $recent = $db->prepare('SELECT COUNT(*) FROM recent WHERE address = ?');
        $recent->execute([$address]);
        if ((int) $recent->fetchColumn() >= NEW_REPLIES_PER_HOUR) {
            return ['form' => "That's a lot of replies from one place. Please try again in an hour."];
        }
        $db->prepare('INSERT INTO recent (address, at) VALUES (?, ?)')->execute([$address, time()]);
    }
    $guests = $form['answer'] === 'yes' ? (int) $form['guests'] : 0;
    $db->prepare('INSERT INTO replies (token, name, answer, guests, note) VALUES (?, ?, ?, ?, ?)
        ON CONFLICT (token) DO UPDATE SET name = excluded.name, answer = excluded.answer,
        guests = excluded.guests, note = excluded.note, updated_at = CURRENT_TIMESTAMP')
        ->execute([$token, $form['name'], $form['answer'], $guests, $form['note']]);
    setcookie('rsvp', $token, ['expires' => time() + 60 * 60 * 24 * 365, 'path' => '/', 'httponly' => true, 'samesite' => 'Lax']);
    return [];
}

/** Draws app/<template>.php inside app/layout.php. $vars become variables the template can use. */
function render(string $template, array $vars, int $status = 200): void
{
    http_response_code($status);
    extract($vars);
    ob_start();
    require __DIR__ . "/$template.php";
    $content = ob_get_clean();
    require __DIR__ . '/layout.php';
}

function show_event(array $event, DateTimeImmutable $start, DateTimeImmutable $end, ?array $form = null, array $errors = [], int $status = 200): void
{
    $mine = my_reply();
    $form ??= [
        'name' => $mine['name'] ?? '',
        'answer' => $mine['answer'] ?? '',
        'guests' => (string) ($mine['guests'] ?? 0),
        'note' => $mine['note'] ?? '',
    ];
    $flash = take_flash();
    csrf_token(); // sets its cookie now, before any of the page is sent
    $groups = replies_by_answer();
    render('event', [
        'title' => $event['title'],
        'event' => $event,
        'start' => $start,
        'end' => $end,
        'state' => event_state($start, $end),
        'groups' => $groups,
        'headcount' => count($groups['yes']) + array_sum(array_column($groups['yes'], 'guests')),
        'mine' => $mine,
        'form' => $form,
        'errors' => $errors,
        'flash' => $flash,
    ], $status);
}

/** The event as an .ics file, so guests can add it to their calendar. */
function send_calendar(array $event, DateTimeImmutable $start, DateTimeImmutable $end): void
{
    $utc = new DateTimeZone('UTC');
    $stamp = fn (DateTimeImmutable $time): string => $time->setTimezone($utc)->format('Ymd\THis\Z');
    $text = fn (string $value): string => str_replace(['\\', ';', ',', "\n"], ['\\\\', '\;', '\,', '\n'], $value);
    $host = preg_replace('/[^a-z0-9.:-]/i', '', $_SERVER['HTTP_HOST'] ?? 'localhost');
    $lines = [
        'BEGIN:VCALENDAR',
        'VERSION:2.0',
        'PRODID:-//noconfig//rsvp//EN',
        'BEGIN:VEVENT',
        'UID:' . sha1($event['title'] . $start->format('c')) . '@' . $host,
        'DTSTAMP:' . $stamp(new DateTimeImmutable()),
        'DTSTART:' . $stamp($start),
        'DTEND:' . $stamp($end),
        'SUMMARY:' . $text($event['title']),
        'LOCATION:' . $text($event['place']),
        'DESCRIPTION:' . $text($event['details']),
        'URL:https://' . $host . '/',
        'END:VEVENT',
        'END:VCALENDAR',
    ];
    header('Content-Type: text/calendar; charset=utf-8');
    header('Content-Disposition: attachment; filename="event.ics"');
    echo implode("\r\n", array_map('fold_line', $lines)), "\r\n";
}

/** Calendar lines longer than 75 bytes continue on the next line after a space (RFC 5545). */
function fold_line(string $line): string
{
    $parts = [];
    while (strlen($line) > 74) {
        $part = mb_strcut($line, 0, 74, 'UTF-8');
        $parts[] = $part;
        $line = ' ' . substr($line, strlen($part));
    }
    $parts[] = $line;
    return implode("\r\n", $parts);
}
