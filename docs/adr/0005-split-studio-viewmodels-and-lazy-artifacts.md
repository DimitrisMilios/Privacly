# Split Studio ViewModels With Debounced Preview and Lazy Export Artifacts

Status: accepted

Previously, a single 766-line `GeneratorViewModel` owned authoring state, validation, document generation, URL compression, auth, and 5-slot hosting—and every keystroke synchronously rebuilt both Legal Documents, Markdown, standalone HTML, ZLib-encoded URLs (twice), wrote to `localStorage`, and notified root-level `context.watch` listeners across the entire Studio. We split Studio state into four single-responsibility `ChangeNotifier` ViewModels (`PolicyEditorViewModel`, `DocumentPreviewViewModel`, `PublisherHostingViewModel`, `StudioShellViewModel`) coordinated via pure-Dart constructor-injected listeners in `MultiProvider`, debounce live `Legal Document` preview (~150ms) and draft persistence (~400ms), compute Markdown, standalone HTML, and `Stateless Link` payloads lazily on demand, and require Views to bind exclusively through surgical `Selector`s.

## Considered Options

- **Keep a single `GeneratorViewModel` facade with internal delegates**: Rejected because it preserves a god-class API surface and makes coarse `context.watch` leaks easy to reintroduce.
- **Migrate from `provider` to Riverpod or BLoC**: Rejected to avoid unnecessary dependency churn when four focused `ChangeNotifier` ViewModels with `Selector` deliver strict MVVM boundaries and minimal bundle size.

## Consequences

- `GeneratorViewModel` is removed; Studio routes construct the four ViewModels in `MultiProvider`, and tests exercise each ViewModel in isolation without widget trees.
- Shared enums and result value objects (`ActiveDocTab`, `PolicyPreset`, `PreviewFormat`, `ActionResult`) live in `lib/models/`, eliminating cross-imports between Studio and Public Viewer modules.
- Typing in any configurator input performs zero HTML/Markdown/ZLib work on the keystroke frame and only repaints the focused field until the preview debounce fires.
