# Privacly — Production Engineering Specification

## 1. Objective

Bring **Privacly** from local-mock prototype to a production-ready, Spark-free-tier Firebase Web application supporting:
1. Real **Google & GitHub OAuth** via `firebase_auth` (`signInWithPopup`) with optional **Firebase App Check**.
2. Real **5-Slot Cloud Hosting** (`/p/<slugId>`) backed by atomic `cloud_firestore` `WriteBatch` operations and hardened `firestore.rules`.
3. Instant, **XSS-proof static HTML public reader** (`web/p.html`) rewritten from `/p/**` in `firebase.json`.
4. Full **GDPR Erasure** (`Delete Account & All Policies`) with atomic Firestore cleanup and Firebase Auth re-authentication fallback.
5. Production **Generator Studio UX** (real OAuth sign-in modal, saved/unsaved dirty-state indicator, error propagation, `/legal` footer access).
6. Repeatable **CI/CD**, build-time config injection (zero committed secrets), and an interactive **Firebase Setup Wizard** (`scripts/setup-firebase.sh`).

Canonical domain terminology is defined in [GLOSSARY.md](../GLOSSARY.md).

---

## 2. Deep-Module Architecture & Seams

Following `codebase-design` principles, we concentrate Firebase and persistence complexity behind deep modules with small interfaces:

### Seam A: `PolicyHostingBackend` (`lib/core/services/hosting_backend.dart`)
- **Role**: External seam separating domain rules (`CloudHostingService`) from auth/database infrastructure.
- **Adapters**:
  1. `FirebaseHostingAdapter`: Real `FirebaseAuth` (Google/GitHub popups, auth state persistence, re-auth on `requires-recent-login`) + `FirebaseFirestore` atomic `WriteBatch` writes + cross-device project sync.
  2. `LocalHostingAdapter`: Persistent browser `localStorage` + VM in-memory fallback for automated tests and unconfigured local dev (explicitly surfaced as `isLiveCloudMode == false` so the UI never pretends local storage is live cloud hosting).
- **Interface**:
  - `bool get isLiveCloud`
  - `Future<AuthUser?> restoreCurrentUser()`
  - `Future<AuthUser> signInWithProvider(AuthProviderType provider)`
  - `Future<AuthUser> saveLegalConsent(AuthUser user, {required int currentProjectCount})`
  - `Future<void> signOut()`
  - `Future<List<HostedProject>> loadProjects(String uid)`
  - `Future<void> writeProject({required AuthUser user, required HostedProject project, required Map<String, dynamic> documentJson, required int totalProjectCount})`
  - `Future<void> deleteProject({required AuthUser user, required HostedProject project, required int remainingProjectCount})`
  - `Future<void> deleteAccountAndAllData({required AuthUser user, required List<HostedProject> projects})`
  - `Future<HostedProject?> fetchPublicProject(String slugId)`

### Deep Module: `CloudHostingService` (`lib/core/services/cloud_hosting_service.dart`)
- Owns all business invariants above `PolicyHostingBackend`:
  - Mandatory Liability Shield check before any publish.
  - Strict 5-slot quota (`slot_1`..`slot_5`) & lowest free slot allocation.
  - Permanent `PolicySlug` immutability on updates.
  - Structured `documentJson` generation via `LegalClauses.buildPublicDocumentJson(config)` before writing.
  - Clean typed `CloudHostingException` error messages.

### Deep Module: `LegalClauses` (`lib/core/constants/legal_clauses.dart`)
- Single source of truth for Privacy Policy & Terms & Conditions text.
- Exposes `buildPublicDocumentJson(PolicyConfig)` returning a compact, versioned JSON payload (`v: 1`) consumed verbatim by `web/p.html`:
  ```json
  {
    "v": 1,
    "appName": "Arcade Dash",
    "devName": "Indie Studio",
    "supportUrl": "https://...",
    "effectiveDate": "2026-12-25",
    "docType": "both",
    "style": {
      "theme": "system",
      "font": "sans",
      "layout": "card",
      "accent": "#2563EB",
      "logoUrl": "",
      "tagline": "",
      "footerNote": "",
      "toc": true
    },
    "privacy": { "title": "...", "subtitle": "...", "effectiveDate": "...", "sections": [...] },
    "terms": { "title": "...", "subtitle": "...", "effectiveDate": "...", "sections": [...] }
  }
  ```

---

## 3. Hardened Firestore Security Rules (`firestore.rules`)

1. **`/users/{uid}`**:
   - Owner-only read/write/delete.
   - Strict field allowlist (`uid`, `legalConsentAccepted`, `legalConsentAcceptedAt`, `legalConsentVersion`, `projectCount`, `updatedAt`).
   - `legalConsentAccepted == true` and `projectCount` in `0..5`.
2. **`/users/{uid}/slots/{slotDocId}`**:
   - Owner-only read/write/delete.
   - `slotDocId in ['slot_1', 'slot_2', 'slot_3', 'slot_4', 'slot_5']`.
   - `slotIndex` matches `slotDocId` (`slotDocId == 'slot_' + string(request.resource.data.slotIndex)`).
   - Valid slug regex `^[a-z0-9-]+$` (3–80 chars).
3. **`/policies/{slugId}`**:
   - `allow get: if true;` (public read for `web/p.html` & App Store/Google Play reviewers).
   - `allow list: if isSignedIn() && resource.data.ownerUid == request.auth.uid;`.
   - **`allow create`**:
     - Authenticated owner (`request.resource.data.ownerUid == request.auth.uid`).
     - Server-verified consent (`getAfter(/databases/$(database)/documents/users/$(request.auth.uid)).data.legalConsentAccepted == true`).
     - Valid slot (`1..5`) matching `getAfter(.../slots/slot_{slotIndex}).data.slugId == slugId`.
     - Size caps: `payload` 10–16,384 bytes, `documentJson` 20–65,536 bytes, `appName` 1–120 chars.
   - **`allow update`**:
     - **Anti-hijack**: `resource.data.ownerUid == request.auth.uid` AND `request.resource.data.ownerUid == request.auth.uid`.
     - **Immutable slug/slot**: `request.resource.data.slugId == resource.data.slugId` AND `request.resource.data.slotIndex == resource.data.slotIndex`.
     - Same consent, slot, and payload size checks as `create`.
   - **`allow delete`**: `isSignedIn() && resource.data.ownerUid == request.auth.uid`.

---

## 4. XSS-Proof Public Reader (`web/p.html`)

- Rewritten in `firebase.json`: `{ "source": "/p/**", "destination": "/p.html" }` before the `** -> /index.html` SPA catch-all.
- Reads runtime Firebase project ID from `web/p-config.js` (generated at build time from `FIREBASE_PROJECT_ID` / `FIREBASE_API_KEY`, defaulting cleanly if unconfigured).
- Extracts `slugId` from `window.location.pathname` (`/p/<slugId>`).
- Fetches `https://firestore.googleapis.com/v1/projects/{projectId}/databases/(default)/documents/policies/{slugId}`.
- Parses `fields.documentJson.stringValue` and renders:
  - Theme (`light` / `dark` / `system` via CSS variables + `prefers-color-scheme`), font (`sans` / `serif` / `mono`), layout (`card` / `flat`), accent color (regex-validated `#RRGGBB`), optional logo image (`https://` only), optional tagline, optional support URL (`https://` / `http://` only), optional Privacy/Terms tab toggle when `docType === 'both'`, optional clickable Table of Contents, numbered sections, paragraphs, bullets, SDK cards with `rel="noopener noreferrer"`, and developer-only copyright footer (zero Privacly branding).
  - **Strict XSS guarantee**: Uses ONLY `document.createElement`, `textContent`, and validated `https://`/`http://` `href`/`src` attributes. Zero `innerHTML` anywhere.

---

## 5. Studio Production UX Upgrades

- **Sign-In Modal**:
  - In live Firebase mode: clean Google & GitHub OAuth buttons + Mandatory Liability Shield checkbox (no fake email/handle inputs).
  - In unconfigured local preview mode: clear "Local Preview Mode (Firebase not configured)" banner so developers know `/p/` links are local-only until `--dart-define` Firebase keys are provided.
- **Dirty / Unsaved Changes Tracking**:
  - `GeneratorViewModel` exposes `hasUnsavedChanges` when editing an active Hosted Policy (`activeProjectSlugId != null` and current `config != activeHostedProject!.config`).
  - Export Dock shows `"Update /p/ Link •"` when dirty, `"Copy /p/ Link"` when synced, or `"Publish /p/ Link"` for new drafts, plus real `isPublishing` spinner state.
- **Legal Footer Link**:
  - Subtle `Terms & Liability Shield (/legal)` link accessible from the Studio top bar / footer.
- **Auth Restoration**:
  - `GeneratorViewModel` restores real Firebase Auth session asynchronously on startup and syncs the Publisher's 5 slots from Firestore.

---

## 6. Build-Time Injection, CI/CD & Interactive Setup Wizard

- **`scripts/build-web.sh`** (and PowerShell-friendly CI steps):
  - Generates `web/p-config.js` from `FIREBASE_PROJECT_ID` and `FIREBASE_API_KEY` (kept in `.gitignore`, never committed) and runs `flutter build web --release` with all `--dart-define` flags.
- **`firebase.json`**:
  - `/p/** -> /p.html`, `** -> /index.html`.
  - `Cross-Origin-Opener-Policy: same-origin-allow-popups` (required for Google/GitHub OAuth popups).
  - Proper `Cache-Control` (`immutable` for `/canvaskit/**`, `no-cache` for `index.html`, `p.html`, `p-config.js`, `flutter_bootstrap.js`).
- **GitHub Actions**:
  - `.github/workflows/ci.yml`: PR/push `flutter analyze` + `flutter test` + web build check.
  - `.github/workflows/deploy.yml`: Manual (`workflow_dispatch`) and `main` release deploy to Firebase Hosting + `firestore:rules` using GitHub Secrets (`FIREBASE_API_KEY`, `FIREBASE_AUTH_DOMAIN`, `FIREBASE_PROJECT_ID`, `FIREBASE_APP_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_APP_CHECK_SITE_KEY`, `FIREBASE_SERVICE_ACCOUNT`).
- **`scripts/setup-firebase.sh`**:
  - Built from the `/wizard` skill template (`bash -n` verified): guides the user stage-by-stage through Firebase project creation, Web app keys, Google + GitHub OAuth setup, Firestore database creation, optional App Check, `.env` + `.firebaserc` updates, and `gh secret set` for CI/CD.

---

## 7. Pre-Agreed TDD Test Seams

1. **Seam 1 (`CloudHostingService` + `LocalHostingAdapter`)**: 5-slot quota, slug immutability on update, consent gating, slot reuse after deletion, structured `documentJson` generation, and full GDPR erasure.
2. **Seam 2 (`LegalClauses` + `UrlCodecService`)**: Privacy/Terms generation, `buildPublicDocumentJson` schema integrity, XSS escaping, ZLib round-trips, and corrupted `?d=` rejection.
3. **Seam 3 (`GeneratorViewModel` & `ViewerViewModel`)**: Async session restore, `hasUnsavedChanges` dirty-state tracking, auth/consent gating, error surfacing, and `/view?d=` + `/p/<slug>` loading states.
4. **Seam 4 (`PrivaclyApp` Widget Integration)**: Desktop/mobile overflow checks, Sign-In modal OAuth UX, 5-slot manager, `/legal` route, and viewer error recovery.
