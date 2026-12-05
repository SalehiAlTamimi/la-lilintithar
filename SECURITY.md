# Security

La Lilintithar is a Flutter app backed by Firebase Authentication and Cloud Firestore. Report a vulnerability by email to sa121212ha@gmail.com. Please include the screen or collection, what a signed-in user can do, and whether it needs an admin account.

## In the client

`lib/firebase_options.dart`, `android/app/google-services.json`, and `ios/Runner/GoogleService-Info.plist` are the normal public Firebase client config. They are not service-account keys. Restrict each API key by app id in Google Cloud, and do not commit a Firebase Admin SDK JSON, a keystore, or an `.env` file.

Advertising images are base64 strings on the Firestore `ads` collection. The app does not upload them to Cloud Storage.

## Rules

Firestore rules in `firestore.rules` are the server-side check. Publishing them is a console or CLI step; merging this repo does not deploy them. See the pull request that introduced a rules change for the publish command and the morning checklist.
