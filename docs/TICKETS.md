# Privacly — Production Implementation Tickets

Ordered vertical slices aligned with [docs/SPEC.md](./SPEC.md). Each ticket is implemented test-first at the pre-agreed TDD seams.

---

## PRIV-001: Harden Firestore Security Rules & Hosting Config
- **Scope**:
  - Update `firestore.rules` to split `allow create` vs `allow update` on `/policies/{slugId}`, block slug hijacking (`resource.data.ownerUid == request.auth.uid`), enforce immutable `slugId`/`slotIndex` on update, verify `users/{uid}.legalConsentAccepted == true` server-side via `getAfter`, verify `slotDocId == 'slot_' + string(slotIndex)`, and validate `documentJson` (≤ 64 KB) + `payload` (≤ 16 KB).
  - Update `firebase.json` with `/p/** -> /p.html` rewrite, `Cross-Origin-Opener-Policy: same-origin-allow-popups`, and optimal cache headers.
  - Update `.gitignore` to ignore generated `web/p-config.js` and `.env`.
- **Acceptance**: Rules syntax valid; `firebase.json` valid JSON with `/p/**` preceding `**`.

## PRIV-002: Structured `documentJson` Builder in `LegalClauses` (TDD Seam 2)
- **Scope**:
  - Add `LegalDocument.toStructuredJson()` and `LegalClauses.buildPublicDocumentJson(PolicyConfig)`.
  - Ensure only safe `https://`/`http://` URLs are emitted for `supportUrl`, `logoUrl`, and SDK links.
- **Tests**: Unit tests verifying JSON structure for `privacyPolicy`, `termsAndConditions`, and `both`, plus stripping of `javascript:` URLs.

## PRIV-003: Deep `PolicyHostingBackend` Seam + `LocalHostingAdapter` + `FirebaseHostingAdapter` (TDD Seam 1)
- **Scope**:
  - Add `firebase_core`, `firebase_auth`, `cloud_firestore` to `pubspec.yaml`.
  - Initialize Firebase cleanly in `lib/main.dart` only when `FirebaseEnvConfig.hasLiveWebConfig` is true.
  - Create `lib/core/services/hosting_backend.dart`, `local_hosting_adapter.dart`, and `firebase_hosting_adapter.dart` (Google/GitHub `signInWithPopup`, atomic `WriteBatch` for publish/delete/erasure, `requires-recent-login` re-auth handling, cross-device Firestore project listing, and public `/policies/{slugId}` fetch).
  - Refactor `CloudHostingService` to delegate persistence/auth exclusively to `PolicyHostingBackend` while enforcing all domain invariants.
- **Tests**: Vertical-slice TDD tests at Seam 1 covering consent gating, 5-slot cap, slug immutability, slot reuse after deletion, `documentJson` storage, and full GDPR erasure.

## PRIV-004: XSS-Proof Static Public Reader (`web/p.html` + `web/p-config.js` template)
- **Scope**:
  - Author `web/p.html`: lightweight zero-dependency vanilla HTML/CSS/JS reader that loads `/policies/{slugId}` from Firestore REST, renders `documentJson` strictly using `document.createElement` + `textContent` (zero `innerHTML`), supports Light/Dark/System themes, Sans/Serif/Mono fonts, Framed Card vs Minimal Flat layout, accent color, logo, tagline, Privacy/Terms tab switching, jump-to-section TOC, Print-friendly CSS, and clean 404/error state.
  - Add `scripts/build-web.sh` (and `web/p-config.example.js`) to generate `web/p-config.js` at build time without committing keys.
- **Verification**: Real browser test verifying DOM structure, tab switching, theme rendering, and XSS payload escaping (`<script>` rendered literally as text).

## PRIV-005: Studio Production UX & `GeneratorViewModel` Upgrades (TDD Seams 3 & 4)
- **Scope**:
  - Update `GeneratorViewModel` with async session restore (`restoreSession()`), `isLiveCloudMode`, `hasUnsavedChanges` dirty tracking on active `/p/<slug>` slots, and surfaced publish/auth errors.
  - Upgrade `auth_projects_modal.dart`: clean OAuth Google/GitHub sign-in in live Firebase mode (no fake email/handle fields) + clear Local Preview notice when Firebase isn't configured; real busy/error indicators.
  - Upgrade `export_dock.dart` and `generator_screen.dart`: live `Update /p/ Link` vs `Copy /p/ Link` vs `Publish /p/ Link` state with dirty dot, busy state during publish, and accessible `/legal` link in the Studio chrome.
- **Tests**: ViewModel & widget tests at Seams 3 & 4 covering dirty-state lifecycle, async auth restore, error surfacing, desktop/mobile overflow, and `/legal` navigation.

## PRIV-006: CI/CD Workflows, Interactive Setup Wizard & Production README
- **Scope**:
  - Add `.github/workflows/ci.yml` (analyze, test, web build) and `.github/workflows/deploy.yml` (build with `--dart-define` + `web/p-config.js` generation + Firebase Hosting & Firestore rules deploy).
  - Author `scripts/setup-firebase.sh` from `/wizard` template (verified with `bash -n`).
  - Write production `README.md` with architecture overview, local dev instructions, setup wizard link, and open-source license/legal notice.

## PRIV-007: Full Verification & Parallel Standards + Spec Code Review
- **Scope**:
  - Run `flutter analyze`, `flutter test`, `flutter build web --release`, and `bash -n scripts/setup-firebase.sh`.
  - Run the two-axis `code-review` skill (parallel **Standards** + **Spec** subagents against `22768cf...HEAD`), fix any real findings, and re-verify cleanly.
