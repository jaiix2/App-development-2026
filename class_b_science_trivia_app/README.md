# Science & Nature Trivia APp

**A Flutter quiz application powered by Open Trivia Database and Firebase.**

A mobile trivia app that allows users to sign in, answer Science & Nature questions, track their scores, and securely save their completed attempts to Cloud Firestore.

## Overview

This project was developed using Flutter and Dart as part of a Mobile Application Development assignment. The goal was to build a working trivia application that connects to an external API while using Firebase Authentication and Cloud Firestore for user accounts and score storage.

The app also focuses on error handling, data validation, and making sure quiz results are properly saved and verified.

## Features

- **User Authentication:** Secure sign-in using Firebase Email/Password Authentication.
- **Live Trivia Questions:** Retrieves five medium-difficulty Science & Nature True/False questions from Open Trivia Database.
- **Interactive Quiz:** Displays one question at a time with immediate feedback and progress tracking.
- **Score Tracking:** Calculates the final score and allows users to review their answers.
- **Cloud Storage:** Saves completed quiz attempts to Cloud Firestore.
- **Server Verification:** Confirms saved attempts through a direct server read.
- **Error Handling:** Handles network failures, invalid API responses, and Firebase errors.
- **Retry & Recovery:** Allows users to retry verification without creating duplicate submissions.
- **Replay:** Starts a new quiz with a new round ID after successful verification.

## Technologies Used

| Technology | Purpose |
|---|---|
| Flutter & Dart | Application development |
| Firebase Authentication | User sign-in |
| Cloud Firestore | Cloud score storage |
| Open Trivia Database | Trivia question API |
| HTTP & JSON | API requests and data processing |

## How It Works

1. Users sign in using their Firebase account.
2. The app requests five Science & Nature questions from Open Trivia Database.
3. Users answer each question and receive immediate feedback.
4. After completing the quiz, users can review their answers and final score.
5. The score is submitted to Cloud Firestore under the authenticated user's account.
6. The app verifies the saved document directly from the server.
7. Once verified, users can start another round.

## Project Structure

```text
lib/
├── models/
│   ├── quiz_attempt.dart
│   └── trivia_question.dart
├── screens/
│   ├── quiz_screen.dart
│   └── review_screen.dart
├── services/
│   ├── auth_service.dart
│   ├── firestore_service.dart
│   └── trivia_service.dart
├── firebase_options.dart
└── main.dart
```

## Installation & Setup

**Requirements:** Flutter SDK, Dart, Android emulator or physical Android device, and a configured Firebase project.

1. Clone the repository and open the Flutter project folder.
2. Install dependencies:

   ```bash
   flutter pub get
   ```

3. Configure Firebase for the project:

   ```bash
   flutterfire configure
   ```

4. Enable Email/Password Authentication and configure Cloud Firestore with the appropriate security rules.

5. Run the application:

   ```bash
   flutter run
   ```

An internet connection is required to retrieve trivia questions and verify saved scores.

## Testing

The application includes testing for:

- Successful and unsuccessful authentication
- API loading, decoding, and invalid responses
- Correct and incorrect answers
- Score calculation and replay
- Cloud score submission and verification
- Recovery from verification failures
- Firestore access restrictions and invalid data handling

During development, I also tested a scenario where a score was successfully saved but the verification request was intentionally denied. The app preserved the original attempt and successfully verified it after retrying.

## Security & Data Handling

Quiz attempts are stored using the following Firestore structure:

```text
users/{authenticatedUid}/attempts/{roundId}
```

Each attempt includes the quiz category, question count, correct answers, schema version, and server timestamp.

Firestore security rules are designed to restrict access to the authenticated owner and prevent modifications to completed attempts.

## Development Notes

This project demonstrates API integration, Firebase Authentication, cloud database operations, and handling errors throughout the application.

The main focus was not only building a playable quiz but also making sure completed attempts could be saved, recovered, and verified without accidentally creating duplicate records.

---

**Developed with Flutter & Firebase | Mobile Application Development**