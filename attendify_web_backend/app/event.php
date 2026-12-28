<article class="invite" aria-labelledby="title">
  <div class="date" aria-hidden="true">
    <span class="month"><?= e($start->format('M')) ?></span>
    <span class="day"><?= e($start->format('j')) ?></span>
    <span class="weekday"><?= e($start->format('D')) ?></span>
  </div>
  <div class="about">
    <h1 id="title"><?= e($event['title']) ?></h1>
    <p class="when"><?= e($start->format('l j F Y')) ?>, <?= e(clock($start)) ?> to <?= e(clock($end)) ?></p>
    <p class="where"><?= e($event['place']) ?></p>
    <p class="details"><?= e($event['details']) ?></p>
    <p><a class="calendar" href="/calendar">Add to your calendar</a></p>
  </div>
</article>

<?php if ($flash): ?>
  <p class="notice" role="status"><?= e($flash) ?></p>
<?php endif ?>

<section class="reply" aria-labelledby="reply-title">
<?php if ($state === 'open'): ?>
  <h2 id="reply-title"><?= $mine ? 'Change your reply' : 'Are you coming?' ?></h2>
  <?php if (isset($errors['form'])): ?>
    <p class="notice problem" role="alert"><?= e($errors['form']) ?></p>
  <?php endif ?>
  <form method="post" action="/" novalidate>
    <input type="hidden" name="csrf" value="<?= e(csrf_token()) ?>">

    <div class="field">
      <label for="name">Your name</label>
      <input id="name" name="name" value="<?= e($form['name']) ?>" maxlength="60" autocomplete="name" required
        <?= isset($errors['name']) ? 'aria-invalid="true" aria-describedby="name-error"' : '' ?>>
      <?php if (isset($errors['name'])): ?><p class="error" id="name-error"><?= e($errors['name']) ?></p><?php endif ?>
    </div>

    <fieldset class="field answers" <?= isset($errors['answer']) ? 'aria-describedby="answer-error"' : '' ?>>
      <legend>Your answer</legend>
      <?php foreach (['yes' => "Yes, I'll be there", 'maybe' => 'Maybe', 'no' => "No, I can't"] as $value => $label): ?>
        <label class="answer">
          <input type="radio" name="answer" value="<?= $value ?>" <?= $form['answer'] === $value ? 'checked' : '' ?> required>
          <span><?= e($label) ?></span>
        </label>
      <?php endforeach ?>
      <?php if (isset($errors['answer'])): ?><p class="error" id="answer-error"><?= e($errors['answer']) ?></p><?php endif ?>
    </fieldset>

    <div class="field">
      <label for="guests">Bringing anyone? <span class="hint">counts only if you're coming</span></label>
      <select id="guests" name="guests" <?= isset($errors['guests']) ? 'aria-invalid="true" aria-describedby="guests-error"' : '' ?>>
        <?php for ($n = 0; $n <= $event['max_guests']; $n++): ?>
          <option value="<?= $n ?>" <?= $form['guests'] === (string) $n ? 'selected' : '' ?>><?= $n === 0 ? 'Just me' : "Me and $n more" ?></option>
        <?php endfor ?>
      </select>
      <?php if (isset($errors['guests'])): ?><p class="error" id="guests-error"><?= e($errors['guests']) ?></p><?php endif ?>
    </div>

    <div class="field">
      <label for="note">Note <span class="hint">optional, everyone can see it</span></label>
      <textarea id="note" name="note" rows="2" maxlength="200"
        <?= isset($errors['note']) ? 'aria-invalid="true" aria-describedby="note-error"' : '' ?>><?= e($form['note']) ?></textarea>
      <?php if (isset($errors['note'])): ?><p class="error" id="note-error"><?= e($errors['note']) ?></p><?php endif ?>
    </div>

    <button type="submit"><?= $mine ? 'Update my reply' : 'Send my reply' ?></button>
  </form>
<?php else: ?>
  <h2 id="reply-title"><?= $state === 'now' ? 'Happening now' : 'This has finished' ?></h2>
  <p>Replies closed when it started.</p>
<?php endif ?>
</section>

<section class="guests" id="replies" aria-labelledby="replies-title">
  <h2 id="replies-title"><?= $headcount === 1 ? '1 person coming' : "$headcount people coming" ?></h2>
  <?php if (!array_filter($groups)): ?>
    <p class="empty">No replies yet. Send this page to the people you're inviting.</p>
  <?php endif ?>
  <?php foreach ($groups as $answer => $replies): ?>
    <?php if ($replies): ?>
      <h3><?= e(ANSWERS[$answer]) ?> <span class="hint"><?= count($replies) ?></span></h3>
      <ul class="people <?= $answer ?>">
        <?php foreach ($replies as $reply): ?>
          <li>
            <span class="who"><?= e($reply['name']) ?><?= $reply['guests'] ? ' <span class="plus">+' . $reply['guests'] . '</span>' : '' ?></span>
            <?php if ($reply['note'] !== ''): ?><span class="said"><?= e($reply['note']) ?></span><?php endif ?>
          </li>
        <?php endforeach ?>
      </ul>
    <?php endif ?>
  <?php endforeach ?>
</section>
