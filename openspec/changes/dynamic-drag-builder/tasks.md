# Tasks: dynamic-drag-builder

Ordered by dependency. Each is a verifiable unit. Done = tested + green.

- [x] 1. Build `DragCanvas` widget — empty state (real copy), drop zone,
      landing animation. No IR yet; prove the surface reads honest.
- [x] 2. Make palette tiles `Draggable<DragKind>`; canvas a `DragTarget`.
      Wire drop → construct valid typed IR node (correct cells/edges/ids),
      append to root NStack, `Eval.init`, re-render through `PreviewCanvas`.
- [x] 3. Interactive-by-default: dropped `NButton` binds a counter cell
      (`AIncr`) so the live preview is interactive the moment it builds.
- [x] 4. Wire `DragCanvas` into `BuilderScreen` as the default center
      content (drag mode); "Advanced" toggle reveals the existing three-panel
      IDE. Persist the flag in state.
- [x] 5. Tests: drag-drop appends valid IR, ids unique, empty state renders
      real copy, no regression (`drag_canvas_test.dart`, 5 tests, all green).
