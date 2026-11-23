# ChatBoards

ChatBoards is a Flutter message board backed by Firebase Authentication and
Cloud Firestore. It supports account registration and login, private user
profiles, live messages, and owner-only message editing and deletion.

## Firebase Setup

1. Install the FlutterFire CLI and run `flutterfire configure` from this
   project directory. Keep the generated `lib/firebase_options.dart` and
   platform configuration files in the project.
2. In Firebase Console, enable **Authentication → Email/Password**.
3. Create a Cloud Firestore database in the Firebase project.
4. Deploy the included rules with the Firebase CLI:

   ```sh
   firebase deploy --only firestore:rules
   ```

   The root `firebase.json` points Firestore deployment to `firestore.rules`.
5. The required Flutter packages (`firebase_core`, `firebase_auth`, and
   `cloud_firestore`) are declared in `pubspec.yaml`.

## Authentication Flow

`main.dart` starts at the custom splash screen. The splash screen initializes
Firebase with `DefaultFirebaseOptions.currentPlatform` before constructing
`AuthGate`. `AuthGate` listens to `FirebaseAuth.authStateChanges()`:

- Signed-out users see the login screen and can open registration.
- Registration creates the Firebase Auth account and then creates
  `users/{uid}` only if no profile exists.
- Signed-in users pass through `ProfileGate`. The live profile check blocks
  access to the board until all required profile fields exist. If the profile
  write failed, the user can complete and retry profile setup without
  re-registering.
- Signing out returns to login through the same auth-state stream.

Firebase Auth errors are translated into friendly messages. Profile write
errors are handled separately from account creation errors.

## Firestore User Profile Structure

Private profile documents use the authenticated UID as the document ID:

```text
users/{uid}
  uid: string
  firstName: string
  lastName: string
  role: string
  registrationDateTime: timestamp
```

`UserService.createProfileIfMissing` uses a transaction and never overwrites an
existing profile.

## Message Data Model

Public-to-authenticated-users message documents are stored in `messages`:

```text
messages/{messageId}
  authorUid: string
  authorName: string
  text: string
  createdAt: timestamp
  editedAt: timestamp | null
```

`AppUser` and `Message` are the typed models in `lib/models/`. Firestore
operations are kept in `AuthService`, `UserService`, and `BoardService`; the
widgets do not access Firestore directly.

## CRUD Implementation

- **Create:** `BoardService.postMessage` trims and rejects empty text and writes
  a server timestamp. The composer disables and guards duplicate submissions.
- **Read:** `BoardService.messageBoard` streams messages ordered by
  `createdAt`; the board shows loading, empty, and error states.
- **Update:** owners can open the edit dialog; updates trim and validate text
  and set `editedAt` to a server timestamp. The UI displays `(edited)`.
- **Delete:** owners can delete their own message after confirmation.
- **Real time:** Firestore snapshots update the board without a manual refresh.

Ownership controls in the UI are only a convenience. Firestore rules enforce
ownership on every write.

## Security Rules

`firestore.rules` denies all access to a user's profile except to that
authenticated user. Signed-in users can read messages, but can create messages
only with their own UID as `authorUid`. Updates preserve the original author,
name, and creation timestamp and may change only text and `editedAt`; deletes
are limited to the message owner. Unauthenticated reads and writes are denied.

## How to Run

```sh
flutter pub get
flutter run
```

Choose a platform configured by FlutterFire. Firebase must be initialized and
the app must be able to reach the configured Firebase project.

## How to Test

```sh
flutter test
flutter analyze
```

For end-to-end testing, use two signed-in accounts/devices to verify live
updates and ownership controls. Confirm rules denials with the Firebase
Emulator Suite or a controlled test project; never test denied operations
against production user data.

## Evidence Checklist

- [ ] Custom splash screen, Firebase loading indicator, and retry state
- [ ] Successful registration and duplicate-email validation
- [ ] Login success, login failure, and sign-out routing
- [ ] `users/{uid}` profile with required fields and server timestamp
- [ ] Create and read messages
- [ ] Edit and delete own messages
- [ ] Real-time message updates from a second device/account
- [ ] Signed-out access, forged author UID, and cross-user writes denied by rules
- [ ] Duplicate post taps create only one message
- [ ] Empty board, loading, offline, and stream error states
