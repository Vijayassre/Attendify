# RSVP page

An RSVP page in plain PHP. Guests answer yes, maybe or no, say if they're bringing anyone, and can change their answer later from the same browser.

## Change these first

- The event at the top of `index.php`: title, date, place and details.
- `max_guests` in the same place. Set it to 0 if it's invitation only.
- The colours: the first lines of `style.css`.
- The page itself: `app/event.php`.

## How it fits together

Every request goes to `index.php` (`.htaccess` sends it there), which picks what to show and calls the functions in `app/rsvp.php`. `app/layout.php` wraps every page. Anything a guest typed is printed through `e()`, which escapes it, and the form carries a CSRF token so other sites can't post to it.

## Where the data lives

Replies are in SQLite at `.data/rsvp.sqlite`, through PDO. A browser that replies gets a cookie so it can change that reply later, and a name can only be used once. New replies are limited to `NEW_REPLIES_PER_HOUR` from one address and `MAX_REPLIES` in all (at the top of `app/rsvp.php`). The CSRF token is kept in a cookie; the thank-you message goes in a session in `.data/sessions`, which survives the app sleeping and is removed once shown. `/calendar` downloads the event as an `.ics` file.

noconfig runs PHP on Apache, so `.htaccess` works, and dotfiles such as `.env` and `.data/` are never served.

## How noconfig runs this

There's no config file. noconfig looks at your files and works it out:

- `package.json` scripts → `npm start` (or build, then serve the output)
- `server.js`, `index.ts` and friends → `node <file>` (TypeScript runs directly)
- `app.py` → Python, with `requirements.txt` installed first
- `index.php` → PHP's built-in server
- `main.go` or `go.mod` → `go build`, then your program
- `app.rb`, `config.ru` or a `Gemfile` → Ruby, with gems installed first
- `Main.java`, `pom.xml` or Gradle → Java
- otherwise `index.html` → served as a static site

Edit any file and the preview updates by itself. Put secrets in `.env`: they're hidden from anyone who views or remixes your project.
