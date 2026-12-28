<?php
// RSVP: one event, one page. Guests say whether they're coming, and everyone can see who is.
// Start here: change the event below. The page is app/event.php, the look is style.css.

declare(strict_types=1);

$event = [
    'title' => 'Board games night',
    // Any date PHP understands: '2027-03-06 19:00' for a fixed day, or 'saturday 19:00' for the coming Saturday.
    'starts' => 'saturday 19:00',
    'hours' => 4,
    'timezone' => 'Europe/London',
    'place' => 'Upstairs at The Crown',
    'details' => 'Bring a game if you have one. Food from 7, first game at half past.',
    // How many extra people one reply may bring along.
    'max_guests' => 3,
];

require __DIR__ . '/app/rsvp.php';

$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
$path = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/';
[$start, $end] = event_times($event);

if ($path === '/' && $method === 'POST') {
    $form = [
        'name' => field('name'),
        'answer' => field('answer'),
        'guests' => field('guests'),
        'note' => field('note'),
    ];
    $errors = csrf_ok()
        ? check_reply($form, $event, $start)
        : ['form' => "The form had expired, so your reply wasn't saved. Please send it again."];
    if (!$errors) {
        $errors = save_reply($form);
    }
    if (!$errors) {
        start_session();
        $_SESSION['flash'] = $form['answer'] === 'no' ? 'Thanks for letting us know.' : 'Thanks, your reply is saved.';
        header('Location: /#replies', true, 303);
        exit;
    }
    show_event($event, $start, $end, $form, $errors, 422);
} elseif ($path === '/' && ($method === 'GET' || $method === 'HEAD')) {
    show_event($event, $start, $end);
} elseif ($path === '/calendar') {
    send_calendar($event, $start, $end);
} else {
    render('missing', ['title' => 'Not found'], 404);
}
