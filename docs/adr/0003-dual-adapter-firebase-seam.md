# Dual-Adapter Firebase Seam for Open-Source Hosting and Testing

Status: accepted

Privacly is an open-source repository that must never commit production Firebase credentials, yet must run real Google/GitHub OAuth and Cloud Firestore in production while remaining fast to test on the Dart VM without Firebase Emulators. We place a single narrow seam (`PolicyHostingBackend`) between `CloudHostingService` and storage/auth infrastructure, satisfied by two adapters: `FirebaseHostingAdapter` (real `firebase_core`, `firebase_auth`, `cloud_firestore` atomic `WriteBatch`, optional App Check) when compile-time `--dart-define` config is present, and `LocalHostingAdapter` (localStorage / in-memory) for tests and unconfigured local previews.

## Consequences

- Production builds require `--dart-define=FIREBASE_API_KEY=...` (and sibling Firebase Web values), enforced by CI and populated via `scripts/setup-firebase.sh`.
- Unit and widget tests exercise all 5-slot quota, consent, immutability, and erasure invariants through the exact same public interface without mocking internal Firestore types.
