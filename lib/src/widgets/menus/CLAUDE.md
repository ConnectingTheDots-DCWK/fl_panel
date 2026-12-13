# The chrome, its menus and its words

Everything drawn that is not content, the context menus and the words the
host says: `chrome.dart`, `default_chrome.dart` and `panel_localizations.dart`
beside this directory, and the menus in `lib/src/widgets/menus/`. Root:
`../../../../CLAUDE.md`.

See also:
- `../CLAUDE.md` (optional): the host the chrome is drawn in

## The chrome

`PanelChrome` is the contract: `buildStrip`, `buildHeader`, `buildDivider`,
`buildDropPreview`, plus the two heights. Each is handed a scope — the
resolved theme, the callbacks, the decorations, whether the leaf is focused,
and for a strip the group, a host-owned `ScrollController` and the pending
reveal. **The one rule custom chrome must keep** is `StripScope.tabSlot(index,
child)` around every chip and `stripSlot` around the strip: those apply the
`MetaData` the drop hit-test finds, and chips outside them are not drop
targets. `test/chrome_test.dart` *custom chrome* pins that a bare chrome that
does only this still docks.

`DefaultPanelChrome` draws the three `PanelTabStyle`s from one `TabChip`:

- **attached** — a `DecoratedBox`: flush, hairline right border, accent line
  on top of the active chip (`indicatorColor` when the group is focused,
  `unfocusedIndicatorColor` when not), full height so the active chip paints
  over the strip's bottom hairline and joins its content.
- **blended** — a `CustomPaint` with `BlendedChipPainter`: the Chrome shape,
  an open path from bottom-left to bottom-right whose sides leave the floor
  through a quarter circle of `shoulder` and whose top corners have
  `radius`. The bottom is not drawn, so the active chip and the content are
  one surface; the strip floor is a step darker (`surfaceContainerHigh`) so
  the chip reads as cut out of it. Short separators between *inactive*
  neighbours only. The shoulder is a fillet: the curve is thin at the very
  edge, which is right and which the first test got wrong.
- **floating** — a rounded `DecoratedBox` inset by `inset` with `gap` between
  pills; the active one filled, bordered with the indicator when focused; a
  hairline under the whole strip.

Geometry per style is a `PanelTabStyleSpec` with defaults in
`PanelTabStyleSpec.of`; `PanelTheme.tabStyleSpec` overrides them. A window may
mix styles: `PanelHost.tabStyleOf(group)` picks per group and the host
resolves one theme per style used, since the floor colour differs.

`PanelDecorations` is what an application hangs on the default chrome without
replacing it — `tabLeading`, `tabTrailing` (which *replaces* the close glyph,
the way an unsaved dot does; middle click and the verbs still close),
`wrapTab` (around the whole chip, inside the drop slot — a tooltip or a
tutorial's spotlight target), `stripTrailing`, `headerTrailing` — and `titleScroll`, which is not a widget
but the one behaviour there: given a `PanelTitleScroll`, a title too long for
its chip or header scrolls to show the rest once the pointer has rested on it
(`scrolling_title.dart`, not exported).

Off by default, since motion is the
host's to choose; at rest it costs a `MouseRegion`, the title is measured once
when the delay runs out, and leaving puts it back ellipsised at once.

A right
click is not a decoration: it is `PanelMenus`, whose `build` returning nothing
is how a host opens a menu of its own instead.

**The context menus are `fl_nodes_v2`'s shape, on purpose.** `PanelMenuEntry`
is `NodeMenuEntry` renamed — label, icon, shortcut hint, `onSelected` (null
greys the row), children for a submenu, separators tidied at the end — so an
application hosting both packages draws both menus alike, and so what a
menu offers can be asserted as data (`PanelMenus.defaultEntries` is pure).
`PanelMenuHost` is the node editor's menu host with the same load-bearing
detail: the `MenuAnchor` is a zero-sized box at the click, never the host
around it, or every click on the host would count as inside the menu.
Four targets: a chip, a strip's background, a header, a divider; the chrome
reports them through `ChromeCallbacks.onStripSecondaryTap`,
`onHeaderSecondaryTap` and `DividerScope.onSecondaryTap`. A custom chrome
that wants menus reports the same three. The menus need an `Overlay` above
the host — any app widget — so a bare host passes `contextMenus: null`. The chrome never
requires a `Material` ancestor.

## The words

**What the host says goes through `PanelLocalizations`**
(`lib/src/widgets/panel_localizations.dart`), Flutter's `MaterialLocalizations`
pattern: an abstract class, `DefaultPanelLocalizations` in English, and
`PanelLocalizations.of(context)` falling back to the default when no delegate
is in scope — so a bare host, or a test that pumps one, needs nothing.
`PanelMenus.defaultEntries` stays pure: the words travel on
`PanelMenuRequest.localizations`, which `PanelHost` fills where it builds the
request, and a request built by hand is English.

Three rules hold it together:

- **A string the host can already set is the host's**, and stays out of the
  class: tab titles (`titleOf`), every entry a builder adds.
- **Keys are named by meaning, not by the English.** `closeTabsAfter` says
  "Close to the right" in English and whatever direction is *after* in a
  right-to-left language; `swapSides(axis)` and `dockSide(side)` take the
  value rather than baking one sentence per case.
- **A built-in menu entry is found by `PanelMenuEntryId`, never by its
  label**, and `copyWith` keeps the id. A builder matching `'Close'` breaks
  silently the day the host translates it.

A host translates by **extending** `DefaultPanelLocalizations`, never by
implementing the abstract class, and the doc says so: a new string in a minor
version then falls back to English rather than breaking the host's build. So
adding a getter is a minor change only because the default implements it —
every new one lands in `DefaultPanelLocalizations` in the same commit.

**Not yet:** the close glyph has no tooltip and no semantics label at all,
which is an accessibility gap rather than a translation; when it gets one, the
words go here.
