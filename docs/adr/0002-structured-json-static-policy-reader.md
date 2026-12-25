# Structured JSON Storage With Vanilla Static Reader for `/p/` Pages

Status: accepted

App Store and Google Play reviewers and mobile end-users need hosted `/p/<slugId>` pages to load instantaneously as clean, semantic HTML without downloading Flutter Web's ~2 MB CanvasKit bundle, while staying on Firebase Spark Hosting with zero backend servers. We rewrite `/p/**` to a lightweight `web/p.html` page that reads `/policies/{slugId}` from Firestore REST and builds the DOM exclusively via `document.createElement` and `textContent` from structured JSON (`documentJson`), never `innerHTML`.

## Considered Options

- **Flutter Web SPA for `/p/<slugId>`**: Rejected as the primary public path because CanvasKit adds multi-second startup latency, hurts native Print/Ctrl+F ergonomics, and looks less native to App Review teams.
- **Store raw HTML in Firestore and render via `innerHTML`**: Rejected because a hostile client writing directly to Firestore could inject `<script>` or event-handler XSS payloads onto Privacly's origin.
- **Duplicate legal template generation in JavaScript**: Rejected to prevent clause drift between the Dart Studio preview and the public `/p/` page.

## Consequences

- Dart remains the single source of truth for legal text generation; on publish, the Studio serializes structured `documentJson` (sections, paragraphs, bullets, validated links, template style) alongside the compressed `payload`.
- `web/p.html` has zero XSS surface by construction and validates that every rendered link uses `https://` or `http://`.
- `/view?d=...` remains served by Flutter Web for stateless zero-backend links.
