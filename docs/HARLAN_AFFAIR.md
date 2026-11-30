# The Harlan affair

Branch `feature/harlan-affair`. A 21-day side story over the ordinary trade: most callers and days are unchanged.

## What is in it

- **Opening** (`scripts/intro.gd`): 30 s in the existing scenery, new games only, skippable (Esc, Space, Enter or the button).
  Nothing counts down until it ends.
- **Story controller** (`scripts/story.gd`): encounter tables with conditions, five story pieces, evidence, post, endings. It holds
  no nodes; its whole state is the save's `story` entry.
- **Callers**: story callers join the day's one queue (at most two a day), so there is never a second person at the door. Turned
  away twice, they stop calling; a piece turned away or not bought is sold elsewhere. Closing early postpones.
- **Ledger**: "Private notes" (evidence, send word to the sheriff, the conclusion) and "Post" (letters and newspapers, as pages
  that open and zoom; the finished artwork is in `assets/ui/documents/`, its sources in `docs/document_art/`).
- **Hints**: one at a time after the guided first customer; "Skip tips" turns them off for that save.
- **Pacing** (`scripts/visits.gd`): seconds between callers by the best kit delivered: none 8-18, cleaning 18-30, repair 25-45,
  advanced 35-60, precision 45-75. With tools but nothing to use them on, 8-18. Shut for a while, 45-75.

## The five pieces

| Piece | Brought by | Days | Detail | Evidence | Other route |
|---|---|---|---|---|---|
| Music box | Old Amos | 1-12 | plate on the back | provenance | the buyer, or Amos, reports it |
| Pocket watch | Mrs. Holt | 3-11 | serial on the back | substitution | Miss Vale's report (day 13+) |
| Compass | Old Amos | 5-14 | engraving underneath | burglary claim | Miss Vale's father's letter (day 11+) |
| Camera | Toby | 6-14 | photograph at the side | burglary claim | Toby's find (day 15+) |
| Carriage clock | Mrs. Holt | 10-18 | receipt under the base | Mercer | Mr. Holt's records (day 15+) |

A detail is found with the loupe while the piece is on the mat, or by cleaning a piece you own. Expert Insight never points at it.

## Endings (separate from the money endings)

All four kinds of evidence handed to Sheriff Reed: *An Honest Living*. Mercer's silence money: *Worth a Fortune*. The standing
arrangement: *Dirty Money*. Some involvement, nothing settled: *An Unfinished Story*. Otherwise: *The Quiet Life*.
One source in each of the four kinds counts as a made case.

## Balance figures to review (nothing else in the economy was changed)

Private offers are 2.5 x a piece's value, at most $600. Mercer pays $600 for silence, or $300 and then $75 each morning.
Against rents of $600 / $750 / $900 these are large, and the faster early pacing shortens days without adding callers.

## Not included

"Wait for next customer" button; extra story reactions; story dialogue in the choose-a-question system (story callers have their own
answers).

## Checks

`godot --headless --path . -s tests/<name>.gd` for: smoke menus stage7 turning progression repairs bench save layout interrupt story
windup clue_reach rest_check sound_check harlan. Pictures: `tests/harlan_shots.gd`, `tests/cast_check.gd` (windowed).

## Play-test list

1. New game: watch the opening through once, then again skipping it. Continue: no opening.
2. Day 1: Old Amos first; find the plate on the back of the music box with the loupe; check the ledger's Private notes.
3. Days 1-3 with no tools: callers should come quickly. Order the cleaning kit and feel the change.
4. Be mid-clean when someone rings: the view should stay at the bench.
5. Meet the sheriff, the stranger and Miss Vale; turn one away; close early on a story day.
6. Sell one piece to the stranger, keep one, refuse one.
7. Save at closing, quit, continue: pieces, notes and post as they were.
8. Day 18-21: take or refuse Mercer's offer; finish day 21; read the conclusion; keep trading to Amos's last visit.
