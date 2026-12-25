# Zero-Blur Lightweight Claymorphism and Bounded Micro-Motion

Status: accepted

Privacly's Studio must maintain 60 FPS scrolling, typing, clicking, and modal transitions even on low-end PCs running software or integrated-GPU CanvasKit. Multi-pass `MaskFilter.blur` inner strokes across dozens of chips, inputs, toggles, and cards—combined with unbounded spring/jelly physics (`JellyTransform` and 650ms surface wobble ripples)—force expensive per-frame re-rasterization and cause visible frame drops. We replace multi-pass blur shaders on repeating controls with GPU-cheap solid/gradient bevels and single lightweight shadows only on top-level cards/panels, isolate surfaces with `RepaintBoundary`, remove all spring/jelly/ripple physics in favor of ≤100ms micro-feedback (and instant under `prefers-reduced-motion`), and open dialogs via a 90ms fade-only `ClayDialog` route.

## Considered Options

- **Keep full blurred Claymorphism with an optional Lite Mode toggle**: Rejected because it maintains two parallel painting code paths and leaves low-end devices lagging by default or requires fragile GPU detection.
- **Flat 2D Material UI with zero shadows**: Rejected because it abandons Privacly's recognizable Warm Ivory / Ice Blue / Slate Blue soft-3D studio identity when bevel-based clay delivers the same performance floor.

## Consequences

- `ClayDecoration` never uses `MaskFilter.blur` on dense interactive controls (`ClayChip`, `ClayField`, `ClayToggle`, `ClaySegmented`, `ClayButton`); future UI controls must follow this zero-blur budget.
- Spring physics (`SpringSimulation`), `JellyTransform`, and wobble ripples are removed from `clay_motion.dart` rather than merely toggled off, preventing accidental reintroduction of continuous per-frame repaints.
- Modals open through `ClayDialog.show(...)` instead of Flutter's default zoom/fade `showDialog` so the Studio background is not re-composited under scale transforms.
