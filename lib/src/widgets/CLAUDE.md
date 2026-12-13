# The host

`PanelHost`, one window of the layout as widgets, in `lib/src/widgets/`.
Root: `../../../CLAUDE.md`.

See also:
- `menus/CLAUDE.md` (mandatory for chrome, menus or wording): the chrome
  contract, the three tab styles, the menus and the localizations
- `../layout/CLAUDE.md` (optional): strips, hit-testing and reveal

## The one architectural decision

Docking's classic trap is content state surviving a move. Reparent a widget
from group A to group B and Flutter rebuilds it from scratch unless it wears a
`GlobalKey`, and `GlobalKey` reparenting has its own sharp edges — one frame,
one tree, a leak if the key outlives the content.

So `PanelHost` does not reparent. It renders **one flat `Stack`**: one
`Positioned` content child per tab, keyed on the tab's id and placed by the
solver's rectangles, with the chrome — strips, headers, dividers, the drop
preview — as sibling layers above. Moving a tab changes its rectangle and
nothing else. `test/panel_host_test.dart` *content keeps its state when its
tab moves groups* is the pin.

Inactive tabs are kept built under `Offstage` +
`TickerMode` unless `PanelTab.keepAlive` is false, in which case they are not
built at all and lose their state — the host says so for content too heavy to
hold.

The same reasoning is in `fl_nodes_v2`'s CLAUDE.md under the same heading,
reached from a different direction: isolation is available one layer up from
the render tree, and the widget layer should stay ordinary widgets.

**One move a `Stack` cannot express is a move to another host**, and that is
the one place a `GlobalKey` is used. Every tab's content is wrapped in a
`KeyedSubtree` whose key is the same in every host of the controller (an
`Expando` on the controller in `panel_host.dart`, pruned in any host's build
of every tab no longer in the workspace), so Flutter carries the element from
one host's `Stack` to the other's. Within a host the `Positioned` above it
never moves, so nothing is reparented there and the flat `Stack` still does
all the work: remove the `KeyedSubtree` and *content keeps its state when its
tab moves groups* still passes while *content keeps its state when its tab
moves to another host* (`test/cross_host_test.dart`) fails.

The sharp edges the paragraph above names are what three rules exist to
blunt, and the first two are checks rather than hopes, because a duplicate
`GlobalKey` corrupts the element tree in a release build where it would only
assert in a debug one:

- **A tab is in one place only.** `PanelWorkspace.duplicateTabId`;
  `PanelJson.decodeWorkspace` refuses such a file, `replaceWorkspace` and
  `setRoot` throw, and `open` refuses a tab that is already open — the
  verb for that is `focus`.
- **A window is shown by one host at a time.** Hosts register per
  `(controller, windowId)`; a second one still mounted **after** the frame is
  reported through `FlutterError.reportError`. After, not at `initState`: a
  host replaced in one rebuild is mounted before the old one is disposed,
  and *a host replaced in one rebuild is not two hosts* is the test that
  failed when the check ran at once.
- **A drop between hosts is one commit of both windows**, so no listener —
  and no frame — ever sees the tab in both or in neither.

## Solo is a view, not an edit

`PanelHost.solo` shows one leaf over the whole host — an editor's zen mode —
and it lives on the host, not in the tree, on purpose. Maximise written into
the model would be saved, would have to be undone on every close and dock
that touched the leaf, and would come back on the next launch whether the
user wanted it or not; a host parameter is gone the moment the app stops
passing it.

It costs nothing in state, because of the one architectural
decision above: under solo the leaf's rectangle is the host's bounds and
every other tab keeps its own solved rectangle, offstage, under the same key
— a rectangle is all that changes, so no content is rebuilt going in or
coming out.

What solo leaves out is everything that would act on a leaf nobody can see:
no other leaf's chrome, no divider, and **no drop** — `_hitAt` refuses a
solo host, since a preview over a hidden leaf would show the user nothing,
and the hidden leaves' rectangles are not where they appear to be.

`chrome: false` drops the solo leaf's own strip too, so the app moving
between tabs does it with `focus`, `nextTab` and `previousTab`. A `leafId`
the window does not hold falls back to the layout rather than to nothing:
the app is meant to pass the focused leaf, and for the frame after that leaf
closes, the old id is stale.

## Traps

**Dividers deliver the slop distance.** `DividerHandle` uses
`DragStartBehavior.down`; with the default `start`, the first eighteen pixels
of every drag are swallowed by the recognizer and the handle lags the pointer.

**The chrome must not need `Material`.** The close glyph was an `InkWell` and
threw "No Material widget found" in the first widget test. A host that is not
Material — or a test that pumps the host bare — has to work.

**The drop overlay is `IgnorePointer`.** It is painted above the strips at the
pointer, and the strip hit-test (`../layout/CLAUDE.md`) would otherwise find
it instead of them.
