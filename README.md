# Attendify

**Workshop Attendance and Certificate Management System**

Attendify is a workshop management application that allows participants to enrol in workshops, track attendance and access eligible certificates. Administrators can manage workshops and verify participant attendance.

## Technologies

- Flutter and Dart
- PHP REST API
- SQLite
- PDO (PHP Data Objects)

## Project Structure

```text
Attendify/
├── attendify_app/             # Flutter application
├── attendify_web_backend/     # PHP backend and web deployment files
├── database/                  # Test database backup
├── .gitignore
└── README.md
```

## Main Features

- Participant and administrator authentication
- Workshop management and enrolment
- Attendance verification
- Certificate eligibility checking
- PDF certificate downloads

## System Requirements

- Flutter SDK
- Dart SDK
- PHP with PDO SQLite extension enabled
- SQLite support
- Android Studio or Visual Studio Code

## PHP Backend Setup

### 1. Clone the Repository

```bash
git clone https://github.com/Vijayassre/Attendify.git
cd Attendify
```

### 2. Configure the Database

Navigate to:

```text
attendify_web_backend/api/config/
```

Copy the example configuration file:

```text
database.example.php
```

Rename the copied file to:

```text
database.php
```

The database configuration automatically creates the `.data` directory when required.

### 3. Prepare the Test Database

Create the following directory inside `attendify_web_backend`:

```text
.data/
```

Copy the supplied test database backup from:

```text
database/workshop_backup_2026-12-28.sqlite
```

Place it inside `.data/` and rename it to:

```text
workshop.sqlite
```

The resulting structure should be:

```text
attendify_web_backend/
├── .data/
│   └── workshop.sqlite
├── api/
│   └── config/
│       ├── database.php
│       ├── database.example.php
│       └── session.php
```

The `.data` directory is intended for local database storage and should not be uploaded to GitHub.

### 4. Start the PHP Development Server

From the repository root, run:

```bash
php -S localhost:8000 -t attendify_web_backend
```

The backend will be available at:

```text
http://localhost:8000
```

API endpoints are accessed through the `/api/` directory.

## Flutter Application Setup

Navigate to the Flutter project:

```bash
cd attendify_app
```

Install dependencies:

```bash
flutter pub get
```

Run the application:

```bash
flutter run
```

For local testing, configure the Flutter application's API base URL to point to the locally running PHP server. When testing from an Android emulator, use the emulator's host-machine address rather than `localhost`.

## Database Structure

The application uses three main database tables:

- `users` – Stores participant and administrator account information.
- `workshops` – Stores workshop information and details.
- `workshop_participants` – Stores workshop enrolment, attendance and certificate information.

A test database backup is provided in the `database/` directory.

## Deployment

**Live Application:** https://attendify.noconfig.online

**GitHub Repository:** https://github.com/Vijayassre/Attendify

## Security Notes

- The actual database configuration file is excluded from GitHub.
- The `.data/` directory is excluded from GitHub.
- The supplied SQLite database contains fictional test accounts and test records.
- Do not upload live credentials, private configuration files or active session tokens.