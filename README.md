# Privacly

**Privacly** is a free, open-source Privacy Policy and Terms & Conditions generator and instant URL host built for indie App Store & Google Play developers.

- **Tactile Claymorphism Studio (`/`)**: Configure App Store & Google Play legal policies with quick-start presets, 18 curated third-party SDKs (auto-linked to official privacy URLs), custom SDKs, device permissions, GDPR/CCPA/COPPA/Account Deletion blocks, and full template styling.
- **Natural, Zero-Branding Public Pages (`/p/<slugId>`)**: Rewritten to a lightweight vanilla `web/p.html` reader (~8 KB) that fetches structured JSON from Cloud Firestore and renders semantic HTML exclusively via `textContent` (zero `innerHTML`, 100% XSS-proof, instant mobile load, print-friendly).
- **Stateless Zero-Backend Links (`/view?d=...`)**: ZLib + Base64Url encoded policies that require no login and no database.
- **100% Firebase Spark Free-Tier Compatible**: Fixed 5-slot quota (`slot_1`–`slot_5`) enforced mathematically in [firestore.rules](firestore.rules) with zero Cloud Functions, real Google & GitHub OAuth popups, mandatory Liability Shield (`/legal`), and one-click GDPR account & policy erasure.

---

## Architecture & Documentation

- **Domain Glossary**: [GLOSSARY.md](GLOSSARY.md)
- **Production Specification**: [docs/SPEC.md](docs/SPEC.md)
- **Implementation Tickets**: [docs/TICKETS.md](docs/TICKETS.md)
- **Architecture Decision Records**: [docs/adr/](docs/adr/)

---

## Local Development

### 1. Local Preview Mode (No Firebase Required)
Run immediately without any credentials (Studio uses `LocalHostingAdapter` in your browser's `localStorage`; `/view?d=...` and `.html` downloads work identically):

```bash
flutter pub get
flutter run -d chrome
```

### 2. Live Firebase Production Setup (Interactive Wizard)
Run the interactive setup wizard to provision your Firebase Spark project, enable Google & GitHub OAuth, create Firestore, write `.env` + `.firebaserc`, set GitHub Actions secrets, and deploy:

```bash
bash scripts/setup-firebase.sh
```

### 3. Production Build & Deploy
All Firebase credentials are injected at build time (never committed to Git):

```bash
bash scripts/build-web.sh
firebase deploy --only firestore:rules,hosting
```

For automated deploys via `.github/workflows/deploy.yml`, trigger manually via `workflow_dispatch` or set the GitHub repository variable `AUTO_DEPLOY_ENABLED=true` (configured automatically in Stage 5 of `scripts/setup-firebase.sh`).

---

## Verification

```bash
flutter analyze --fatal-infos
flutter test
bash -n scripts/build-web.sh && bash -n scripts/setup-firebase.sh
```

---

## Legal Notice

Privacly is an open-source software utility and passive technical hosting conduit—**not a law firm and not legal advice**. See `/legal` inside the app for full terms, warranties disclaimer, and zero-tracking privacy notice.
