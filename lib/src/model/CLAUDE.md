# The model and its edits

The tree, the edits on it and the rules every layout obeys, in
`lib/src/model/`. Root: `../../../CLAUDE.md`.

See also:
- `../layout/CLAUDE.md` (optional): how strips, hits and drops reach `dock`
- `../controller/CLAUDE.md` (optional): drags across windows, and what the
  controller reports

## The decisions

Each of these was argued once, in the design session that started the
package, and is recorded here so it is not argued again by accident.

**A tab holds an identity, never a widget.** `PanelTab` is a `contentId`,
JSON metadata, the forms it may take, and its minimums. The host's
`contentBuilder` turns the id into a widget. Three things rest on this: the
tree serialises without asking anybody; a tab moving between windows —
separate engines under multi-window, nothing can carry a widget across — is a
tree edit and a rebuild from identity; and the host keeps ownership of what a
tab *is*.

**Splits are n-ary and flattened, not binary.** A `SplitNode` holds any
number of children along one axis, and `LayoutTree.normalise` splices a child
split on its parent's axis into the parent. A strictly binary tree draws
`((A|B)|C)` and `(A|(B|C))` identically and resizes them differently, and which
one a user has is an accident of the order they docked things in. Flattening
gives every layout exactly one tree: a saved file round-trips to what the user
recognises, and tests compare trees by equality. The user's original sketch
was `Split(direction, ratio, first, second)`; this is that with the ratio
generalised to one extent per child.

**Extents are weights, and `fixed` is a preference.** `PanelExtent.flex`
children share what is left after `fixed` ones take their pixels. Weights
persist and pixels do not, so a file is indifferent to DPI and window size.
Content minimums (`PanelTab.minWidth`/`minHeight`) are the only hard
constraint: a fixed child is held at its pixels while the minimums allow and
gives them back when they do not, and when even the minimums do not fit,
everything scales down together rather than one child going to zero. A leaf's
minimum is the largest among its tabs, not the active tab's, because switching
tabs must never move a divider.

**A persistent group is the editor area, and the last one stays.**
`TabGroup.persistent` keeps a group in the tree with no tabs in it — the one
place in the model an empty leaf is allowed. Every IDE has it: documents
come and go, but the area they open into is part of the layout, and closing
the last one must leave an empty area rather than hand its rectangle to the
neighbours. The rule is **window-wide**, which is why `normalise` has a pass
over the whole tree after the recursive one: an empty persistent group is
removed as soon as the tree keeps another persistent group, and a tab
dragged out of a persistent group makes a persistent group. So an editor
area split in two is two editor areas, either folds away when it empties
while the other remains, and only the last ever stands empty — the first
draft kept every empty one, and a user who had split the area was left with
a surface they could not close. `removeTab` empties, `join` keeps the flag,
an empty one cannot be dragged, `LeafNode.activeTab` is nullable for it,
and the host draws `emptyLeafBuilder` where its content would be. The first
host to need it was ripple_effect, whose "Nothing open" placeholder is what
the editor area shows with nothing in it.

**Focus is a policy question too.** `DockPolicy.canBeFocusedLeaf(leaf)` says
which leaves may be the window's focused leaf. It is on the dock policy
rather than a flag on a tab because it is the same kind of host knowledge
as who may share a strip with whom: an IDE's tool panels never take focus,
so clicking in the file tree does not move where the next document opens,
and the accent — which is what tells the user where it will open — stays on
the editor group. `focusLeaf` and `activate` consult it; the controller's
`focusedLeaf` falls back to the first leaf that does take focus. The
window's recorded id is left alone, so a policy that changes at runtime
does not lose it.

**`PanelTab.closable` is a model fact, not a chrome option.** A file tree, a
console, an IDE's tool windows: content the application always shows has no
close glyph and `close` refuses it without consulting the guard, so the
group verbs skip it. A chrome option alone would have left the middle click
and the verbs closing what the × could not.

**`SinglePanel` and `TabGroup` are distinct types, and a group of one stays a
group.** The affinities are about which *form* a content may take, and both
shapes exist in real products — Blender's areas are single panels with a
header, VS Code's editor groups keep their strip at one tab. Nothing collapses
a group to a panel by itself; only a drop that asks for the `single` form makes
one. A single panel joined by a tab becomes a group *under the same id*, and a
moved leaf keeps its id, so anything keyed on a leaf follows it.

**Every edit ends in `normalise`, and `dock` returns null for a no-op.** No
caller ever sees a split of one, an empty group that is not persistent, or a
same-axis nesting.
`LayoutTree.dock` answers null when the tree or the policy refuses the move
*and* when the move would change nothing — a tab dropped on the centre of its
own group, a panel dropped beside itself. The resolver uses that null to decide
what lights up, so the rules live in one place and a drag never has to fail.
**"Change nothing" is judged by what the user would see**, not by equality:
the same axes, order, tabs, shown tab and forms, with ids and extents left
out. Equality was the first rule and let two no-ops light up — the one tab of
a group put down beside the neighbour it was already beside, which comes back
as a new leaf with a new id, and an editor area split beside itself, whose
emptied half folds away. The resolver's fallback to a leaf's other form
follows from it: tried only when the policy refuses the preferred form, never
when the preferred form was a no-op, or a panel already in place lights up as
itself turned into a group.

**Two affinity levels, one policy object.** Level one is the surface matrix,
answered per tab from `PanelTab.allowedForms`: may this content be a single panel, a
tab, or either. Level two is the host's entirely: `DockPolicy.canJoin` and
`canSplit` are handed both sides of a proposed move, metadata included, and
answer with a bool. The base class allows everything.

**A window has a focused leaf, and it is model state.** `PanelWindow.focusedLeafId`
is where `open` puts new content, what `nextTab`/`closeActive` act on, and
whose strip draws the full accent. It moves on activation, on a pointer down
in a panel, and on `focusLeaf`; it persists, because "the group I was in" is
part of the layout a user expects back; and `focusedLeaf` falls back to the
first leaf when the id is gone, so nothing has to keep it valid. Changing it
is not a settle — nor is activating a tab — because neither is worth a write
per click.

**`open` with no target falls back.** The focused leaf first; when it or
the policy refuses — a single panel whose content may not be tabbed, a group
of the wrong kind — the first leaf that accepts, then a new leaf along the
right edge. The demo hit this on its first click: Files was the focused leaf
and Files takes no tabs.

**Reordering counts indices with the tab still in place.** A strip hit says
"between chips 1 and 2" as the user sees them; `dock` removes the tab first and
shifts the index down when the tab sat before it. Dropping a tab into its own
slot, or the slot right after it, is the no-op it looks like.
