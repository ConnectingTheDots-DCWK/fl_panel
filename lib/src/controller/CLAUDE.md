# The controller

`PanelController`, its verbs, drags and events, in `lib/src/controller/`.
Root: `../../../CLAUDE.md`.

See also:
- `../model/CLAUDE.md` (mandatory): the edits the verbs make, and the focus
  and `open` rules
- `../widgets/CLAUDE.md` (optional): the hosts a drag moves between

## A drag belongs to the workspace, not to a host

Several `PanelHost`s may share one controller, one per window, and a drag that
starts in one may end in any of them. `_hitAt` hit-tests the whole view once
and walks the path: every host wears a translucent `MetaData(_HostSlot)`, and
**the first `_HostSlot` on the path is the host drawn on top at that point** —
so a drawer laid over the dock takes the drop where it covers it, a host
nested in another's tab takes it over itself, and a host under
`IgnorePointer` or `Offstage` is passed over for free.

A `TabSlot` or
`StripSlot` counts only when it comes before that host's slot on the path,
which is what makes the strip its own. The hit and that host's last layout go
to `updateDrag(…, windowId:)`; the resolver then runs `LayoutTree.dockAcross`
over both trees, the candidate carries both results, and the host whose
window is `DockDrag.targetWindowId` draws the preview.

`dockAcross` and `dock` share `_lift`, which takes the content out of its
tree; what stays in `dock` are the no-ops that only exist because the content
lands in the tree it left. So a leaf keeps its id and a tab out of an editor
area makes an editor area in either window, and `moveToWindow` is
`dockAcross` too. Which windows may trade content is the host's call, not the
tree's: `DockPolicy.canMoveBetween`, asked per tab before anything else and
never for a move within one window.

**The gesture stays with the host it started in.** A pan recognizer keeps its
pointer route after its widget stops being hit-testable, so a source host made
`IgnorePointer` or slid offscreen mid-drag still delivers the drop — that is
the drawer recipe, and `example/lib/main.dart` `_drawer` is it. A source host
that is **removed** takes the recognizer with it, and a disposed recognizer
reports neither an end nor a cancel: the drop stayed shaded with nothing left
to finish it until `_cancelOrphanedDrag`, which cancels after the frame
(the tree is locked while it is torn down) and only if it is still the same
drag. `PanelController.dispose` clears the drag so that late cancel is a
no-op on a controller torn down in the same frame.

A window with no tree is still a drop target — a drawer emptied by dragging
everything out has to take something back — so the empty host wears its slot
too, and any hit over it lands as the window's root.

## Traps

**`onSettled` is the persistence hook, and live frames do not fire it.** A
drop, a close, a divider *release*, an `updateTab` settle; the frames of a
drag do not; `activate` and `focusLeaf` do not either, because which tab is
active is persisted but not worth a write per click. A host that saves on
`onSettled` gets one write per gesture.

**Events come from one diff.** `PanelController.events` reports
`TabOpened`/`TabClosed`/`TabMoved` by comparing every tab's placement before
and after a commit, so no verb can forget to report and `load` reports what
it replaced. `TabActivated`, `LeafFocused`, `TabUpdated` and `LayoutReplaced`
are sent by the verbs themselves. The stream is synchronous: a listener sees
the event before the frame that draws its consequence, which is what lets a
host drop a session in the same tick its tab disappears.

**`close` is async because of the guard.** `closeGuard` may show a dialog; the
× fires and forgets, the verbs await, and the group verbs ask per tab in
order so a refusal keeps one tab and closes the rest.
