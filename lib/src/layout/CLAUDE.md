# Strips, hits and drops

How a pointer becomes a hit, a strip scrolls and reveals, and a reorder is
counted, in `lib/src/layout/` and the strip it serves. Root:
`../../../CLAUDE.md`.

See also:
- `../model/CLAUDE.md` (mandatory): what `dock` refuses, and why a no-op is
  judged by what the user would see
- `../widgets/CLAUDE.md` (optional): the host that draws the result

## The decisions

**Chips shrink to a floor, then the strip scrolls.** One behaviour, not a
mode: every chip is `(strip − gaps) / n` clamped to
`[tabMinWidth, tabMaxWidth]`, and once that clamps low the row is wider than
the strip and scrolls. Uniform widths are what make this simple — the reveal
offset is `index × (width + gap)`, no text is measured, and strip hit-testing
would be arithmetic if it were not already `MetaData`. The strip never
scrolls by pointer drag: a drag on a strip already means "move this tab", and
the scroll view's horizontal recogniser would win that arena every time
(it accepts at `kTouchSlop`, a pan at `kPanSlop`). The wheel scrolls it — a
vertical wheel over a horizontal strip, as browsers do — and so does a reveal.

**Reveal is a request with a nonce, answered in two places.** `focus(tabId)`
activates, focuses the leaf, and sets `PanelController.reveal`. The strip
that holds the tab scrolls its chip into view (`TabStrip._scheduleReveal`,
from layout, because the offset depends on the chip width just computed);
with `keyboard: true` the host gives the tab's `FocusScopeNode` the focus and,
if the scope never held it, steps into the first focusable descendant with
`nextFocus()` — a scope that never had focus otherwise keeps it for itself.
Both remember the nonce they answered, so a rebuild does not re-scroll.
Activation alone also reveals: a strip watches `group.active` and scrolls to
a newly active chip whether the change came from a click or a verb.

**A strip being reordered is drawn from the drop's tree.** While a tab is over
its own strip, the candidate already holds the tree after the drop, so the host
hands the chrome that group in `StripScope.group` and draws no shading — the
chips are the preview, and they slide to their new slots (`_SlidingChip`,
keyed by tab, so the dragged chip's recognizer moves with it). Two things keep
it from oscillating. The host remembers the order it drew (`_shownReorder`) and
`_unshift` turns a hit on those chips back into an index counted with the tab
in its old place, with either half of the dragged chip meaning "here"; and the
slide is a painted offset with `transformHitTests: false`, so a hit sees every
chip at the slot it has taken rather than where it is drawn mid-slide.
**A neighbour is passed early**: `_chipHit` uses halves everywhere except
beside the dragged tab in its own strip, where the pointer only has to be
`DockZones.reorderReach` (a quarter) into the neighbour from the dragged
tab's side. The midpoint was the first rule and felt sluggish under a hand;
the reach is symmetric, so going back needs a quarter the other way and the
band between is what stops a flicker. A
reorder keeps the shown tab shown — the strip mid-drag is that tree, and a
highlight that jumped would name content the panel is not showing.

## Traps

**Two pointer deltas can land in one frame.** A mouse reports faster than the
screen paints. `PanelController.resize` solves the *current* tree for the
host's bounds on every call rather than reading pixels off the host's last
frame — with the stale layout, the second delta was measured against the same
pixels as the first and the divider lost twenty pixels on every grab. The
test *dragging a divider resizes and settles once* is what caught it.

**Strip hit-testing goes through `MetaData`, not geometry.** The host knows
every leaf's rectangle but not where one chip ends and the next begins —
that depends on text. Each chip wears `MetaData(TabSlot(leafId, index))` and
the strip's tail `StripSlot`; `PanelHost._hitAt` hit-tests the view at the
pointer and walks the path for them, using the entry's local position to pick
before or after. Everything below the strips is geometry: `LayoutResult.leafAt`.
