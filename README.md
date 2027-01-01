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

## API Testing Evidence

The Attendify REST API was tested using Hoppscotch to verify the functionality, reliability and security of the backend services. The tests cover participant registration, authentication, profile retrieval, workshop management, enrolment, attendance access control and session handling.

### Figure 4.1: Successful Participant Registration

![Figure 4.1](screenshots/api_testing/Figure_4.1_Registration_API.png)

This test demonstrates that a new participant can successfully register through the registration API. The server validates the submitted information and returns a successful registration response.

### Figure 4.2: Successful Participant Login

![Figure 4.2](screenshots/api_testing/Figure_4.2_Login_API.png)

This test verifies that registered participants can authenticate using valid login credentials. The API returns the participant information after successful authentication.

### Figure 4.3: Successful User Profile Retrieval

![Figure 4.3](screenshots/api_testing/Figure_4.3_Profile_API.png)

This test demonstrates that an authenticated participant can retrieve their profile information through the profile API.

### Figure 4.4: Successful Retrieval of Available Workshops

![Figure 4.4](screenshots/api_testing/Figure_4.4_Workshop_List_API.png)

This test verifies that the workshop listing API successfully retrieves and displays available workshop information from the database.

### Figure 4.5: Retrieval of Enrolled Workshops and Certificate Eligibility

![Figure 4.5](screenshots/api_testing/Figure_4.5_My_Workshops_API.png)

This test demonstrates that participants can retrieve their enrolled workshops, attendance status and certificate eligibility information.

### Figure 4.6: Rejection of Duplicate Workshop Enrolment

![Figure 4.6](screenshots/api_testing/Figure_4.6_Duplicate_Enrolment.png)

This test verifies the duplicate-enrolment validation rule. The API rejects a request when a participant attempts to enrol in a workshop they have already joined.

### Figure 4.7: Rejection of Unauthorised Attendance Verification

![Figure 4.7](screenshots/api_testing/Figure_4.7_Admin_Access_Control.png)

This test demonstrates role-based access control. A participant attempting to access the administrator-only attendance verification API receives a 403 Forbidden response.

### Figure 4.8: Successful User Logout

![Figure 4.8](screenshots/api_testing/Figure_4.8_Logout_API.png)

This test verifies that an authenticated user can successfully log out, ending their active session.

### Figure 4.9: Rejection of an Invalid Session

![Figure 4.9](screenshots/api_testing/Figure_4.9_Invalid_Session.png)

This test confirms that the API rejects requests containing an invalid session, preventing unauthenticated access to protected resources.

## UI State Testing Evidence

The Attendify application was tested under different UI conditions to verify its responsiveness and error handling.

### Figure 5.1: Loading Indicator While Retrieving Workshop Information

![Figure 5.1](screenshots/ui_testing/loading_state.png)

This screenshot demonstrates that the application displays a loading indicator while retrieving workshop information from the backend server.

### Figure 5.2: Network Error Handling When Server Connection Fails

![Figure 5.2](screenshots/ui_testing/network_error_state.png)

This screenshot demonstrates that the application displays an error message when the server cannot be reached due to a network connection failure.

### Figure 5.3: Empty State When No Workshop Enrolments Exist

![Figure 5.3](screenshots/ui_testing/empty_state.png)

This screenshot demonstrates that the application displays an appropriate message when a participant has not enrolled in any workshops.

## Deployment

**Live Application:** https://attendify.noconfig.online

**GitHub Repository:** https://github.com/Vijayassre/Attendify

## Demo Login Credentials

Use the following accounts to test Attendify.

| Role | Email | Password |
|---|---|---|
| Admin | admin@gmail.com | `Admin@12345` |
| Participant 1 | vj@gmail.com | `Part@12345` |
| Participant 2 | ssre@gmail.com | `Ssre@12345` |

**Note:** For demonstration and testing purposes only.

## Demonstration Video

The video below demonstrates the Attendify Workshop Attendance and Certificate Management System, including the participant and administrator workflows, API communication, and SQLite database operations.

**[Watch Attendify Demonstration Video](https://youtu.be/Jh-n_1pbTfU)**

## Security Notes

- The actual database configuration file is excluded from GitHub.
- The `.data/` directory is excluded from GitHub.
- The supplied SQLite database contains fictional test accounts and test records.
- Do not upload live credentials, private configuration files or active session tokens.
