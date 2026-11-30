# Stage 7: bench HUD, inspection, loupe, Expert's Eye, cash register

## Equipment and the bench (`scripts/restore.gd`)

Only delivered kits count. A piece is offered on the bench when something can be done to it now: a condition layer whose tool
is there, or the next repair step with its tool (and the precision kit for watches and cameras). Repair steps keep their order,
so a missing tool holds back the steps after it. Nothing unavailable is shown as actionable or marked done. With nothing left,
the bench says "No further work is possible with your current equipment." and offers the catalogue.

## Bench screen

Day and till, small; a slim task strip (current task, steps done, the step's own button, Show me); delivered tools in a bar
along the bottom; the appraisal folded behind a tab (I); Put it back. Keys: 1-6 tools, F flip, R reset, H show me, Q counter.
Hours buttons and the ledger button are hidden at work. A caller still shows at the top.

## Inspecting

Drag to turn, wheel to zoom, R reset, E or a click for lids and keys. A soft fill light comes up while a piece is held.

- **Loupe** (`scripts/loupe.gd`): Z or the right button. A second small camera draws the real surface enlarged (2x to 5x, the
  wheel; Shift + wheel moves the piece nearer or farther) inside a brass rim. It renders only while the loupe is up. A detail
  under it can be read from any distance.
- **Expert's Eye** (V; `scripts/expert.gd`, `scripts/eye_overlay.gd`): the surroundings dim, the room's sound drops, and up to
  three marks sit on details not yet found that face you. A thought appears near a mark; with none in view it suggests where to
  look. Words come from the clue's kind only and give no verdict or value. Points carry a `source`, so observations about
  customers can be added later.
- Found details go into the notes with a kind of evidence and a short notice. Found damage and found tells can be argued when
  haggling with a seller ("I noticed ..."), once each. The caller replies with their existing line for damage pointed out.

## Cash register (`tools/build_register.py`)

Replaces the box-built till on the right of the counter. When you buy or sell, the crank turns, the window shows the sum and
the drawer slides out and shuts.

## Limitations

- The loupe adds a second render of the scene while it is up; not measured on slow hardware.
- Expert's Eye marks only clues the item already has; a genuine piece with none unfound shows none.
- Touch: the loupe and eye have buttons, but there is no pinch to zoom.

## Checks

`tests/stage7.gd` (headless; `-- shots` windowed for screenshots) with the earlier headless tests.
