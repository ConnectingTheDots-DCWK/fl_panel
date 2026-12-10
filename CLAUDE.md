# Working on fl_panel

A docking layout for Flutter: a tree describing rectangles, a layout
algorithm, interaction and hit-testing, persistence. Standalone package; it
will be consumed as a git submodule by the apps that use it, `ripple_effect`
first, and it knows nothing about what a panel contains.

The module files beside the code are the reasoning; this one is the map.

## Environment

**`flutter` and `dart` are not on PATH.** The toolchain is pinned in `.fvmrc`
to 3.41.9 and reached through FVM. Either works:

```sh
fvm flutter test
export PATH="$HOME/fvm/versions/3.41.9/bin:$PATH"
```

```sh
pre-commit install --hook-type pre-commit --hook-type pre-push --hook-type commit-msg
pre-commit run --all-files  # sweep the tree
```

The hooks run format and analyze on any Dart change, and both test suites —
the package's and the example's — before a push. The example is not a sample;
it is the only thing that exercises the docking end to end.

## Verifying a change

```sh
bash tool/check.sh          # format, analyze, both test suites; CI runs the same
cd example && fvm flutter run -d linux                  # nothing replaces dragging things
```

## House style

Tests: local factory closures at the top of `main()`, `addTearDown(controller.dispose)`,
`reason:` on anything non-obvious, helpers declared before first use.

## The shape of it

Four layers, each a view onto the one below, and only the top two import
Flutter:

| | |
| --- | --- |
| `lib/src/model/` | The tree — `PanelWorkspace` → `PanelWindow` → `LayoutNode` (`SplitNode`, `SinglePanel`, `TabGroup`) → `PanelTab` — and `LayoutTree`, the edits on it as pure functions. `PanelJson` is the file format. |
| `lib/src/layout/` | `PanelSolver`: tree and bounds in, a rectangle per node and the dividers out; the inverse for one divider. `DockResolver`: a pointer position in, a legal drop out, over the `DockZones` the host hands the controller. |
| `lib/src/policy/` | `DockPolicy`, the two affinity levels. |
| `lib/src/controller/` | `PanelController`, a `ChangeNotifier` over an immutable `PanelWorkspace`: the verbs, the focused leaf, the drag session, the event stream, load and save. |
| `lib/src/widgets/` | `PanelHost`, one window of the layout as widgets; `PanelChrome`, the contract for everything drawn that is not content; `DefaultPanelChrome`, the three tab styles. |

`package:fl_panel/model.dart` exports the first three and nothing else, and
`test/flutter_free_test.dart` is the grep that keeps Flutter out of them. A
tree can be built, edited, solved and serialised headless.

Reasoning per area, beside the code:

| Change | Read |
|---|---|
| The tree, an edit, `dock`, focus, `open` | `lib/src/model/CLAUDE.md` |
| Strip scrolling, reveal, reorder, hit-testing | `lib/src/layout/CLAUDE.md` |
| Drags across hosts, events, `onSettled`, `close` | `lib/src/controller/CLAUDE.md` |
| `PanelHost`: the flat `Stack`, cross-host keys, solo | `lib/src/widgets/CLAUDE.md` |
| Chrome, tab styles, decorations, menus, localizations | `lib/src/widgets/menus/CLAUDE.md` |

## What is deliberately not here yet

Floating panels (`PanelWindow` reserves the `floating` slot in the file
format, empty), maximise/minimise kept in the layout (`solo` is the view half
of it, and saves nothing), pinning, overflow affordances on
a scrolled strip (edge fades, a ⌄ listing every tab), and any
`desktop_multi_window` integration.

The model is multi-window from the start —
`PanelWorkspace` holds windows, hosts of one controller drag between each
other, `PanelController.moveToWindow` moves a tab by code — but a second OS
window is a second engine with its own controller, where neither a drag nor a
`GlobalKey` can cross; wiring the two is the application's job when it comes.

## Releasing

Bump `version` in `pubspec.yaml`, turn `## Unreleased` into `## <version>` in
the CHANGELOG, merge, then run **Actions → publish** on the default branch. It
tags `v<version>`, cuts the GitHub release with that CHANGELOG section as its
notes, and publishes to pub.dev with GitHub's OIDC token, so no credential
lives anywhere. Pushing a `v*` tag, or creating a release in the UI, only
publishes. `.github/workflows/publish.yml` says why it dispatches itself on
the tag, and what pub.dev's admin page must allow for that.
