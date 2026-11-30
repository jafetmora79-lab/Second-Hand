# Frontier collection: handoff

Branch `art/frontier-collection` (cut from `5321309`). **Not merged.** The branch only adds files; the changes to shared
game scripts are in a separate patch.

Restoration expansion commit: `f837b14`. Official writing: `7331613` (take the branch tip).

Five antiques (belt buckle, revolver, canteen, hip flask, lawman's badge), five variants each (four genuine, one
reproduction), with inspection clues, condition, bench restoration, bench props and item data.

## Integration

The patch was made and tested against **`aabb316`** ("Play-test fixes: bench options on arrival, ...").

```
git merge art/frontier-collection
git apply docs/frontier/integration.patch
cp assets/frontier/belt_buckle/icon.png    assets/ui/items/belt_buckle.png
cp assets/frontier/revolver/icon.png       assets/ui/items/revolver.png
cp assets/frontier/canteen/icon.png        assets/ui/items/canteen.png
cp assets/frontier/flask/icon.png          assets/ui/items/flask.png
cp assets/frontier/sheriff_badge/icon.png  assets/ui/items/sheriff_badge.png
godot --headless --path . --import
godot --headless --path . -s tests/frontier_check.gd
godot --headless --path . -s tests/frontier_bench.gd
godot --headless --path . -s tests/frontier_dialogue.gd
godot --headless --path . -s tests/clue_reach.gd
godot --headless --path . -s tests/smoke.gd
```

| File | Change in the patch |
|---|---|
| `scripts/items.gd` | five kinds in `KINDS`; `make()` hands them to `FrontierItems`; `estimate()` uses the item's own `base` |
| `scripts/models.gd` | loads `assets/frontier/<kind>/<kind>.glb`, calls `FrontierSkins.apply` |
| `scripts/mechanism.gd` | `attach`, `ensure`, `steps_of`, `fixed_text` hand frontier kinds to `FrontierBench` |
| `scripts/restore.gd` | a step may name the `kit` it waits for |
| `scripts/condition.gd` | frontier layers; each finished task adds its share; a mendable fault doesn't hold back cleaning gains; mended faults leave the damage line |
| `scripts/expert.gd` | a clue may carry its own `insight` and `noticed` lines |
| `scripts/main.gd` | frontier lines at arrival, haggling, buyer request and offer; frontier bench messages; **both buyers now collect the `frontier` category** |
| `scripts/dialogue/dialogue_manager.gd` | merges `data/frontier/dialogue/<caller>.json` into each caller's lines; `restored` and `repaired` conditions; six new categories |
| `tools/item_icons.gd`, `tests/clue_reach.gd`, `tests/smoke.gd` | allow for kinds with four genuine variants |

No change to customer scheduling, saving, the storyline, menus, equipment prices or kit contents.

Decide when wiring:

- **Frequency.** Sellers pick evenly among kinds, so these five take 5 of every 17 or so visits. Weight the pick in `main.gd` if
  that is too many.
- **Buyer fix.** Before this patch version no buyer collected the `frontier` category, so these pieces could not be sold
  (except on rent day). An earlier patch must not be used.

## Items

| Kind | Triangles | Item ids (reproduction last) |
|---|---|---|
| `belt_buckle` | 2,515 | `buckle_silver_eagle`, `buckle_brass_longhorn`, `buckle_rodeo_champion`, `buckle_copper_horseshoe`, `buckle_tourist_replica` |
| `revolver` | 5,252 | `revolver_frontier_standard`, `revolver_silver_presentation`, `revolver_ranchers_companion`, `revolver_collectors_edition`, `revolver_western_replica` |
| `canteen` | 5,313 | `canteen_military_surplus`, `canteen_ranchers`, `canteen_mountain_expedition`, `canteen_copper_traveler`, `canteen_tourist_reproduction` |
| `flask` | 3,684 | `flask_longhorn_leather`, `flask_silver_gentleman`, `flask_mountain_hunter`, `flask_copper_traveler`, `flask_tourist_replica` |
| `sheriff_badge` | 1,425 | `badge_county_sheriff`, `badge_deputy_sheriff`, `badge_frontier_marshal`, `badge_commemorative`, `badge_souvenir_replica` |

Name, year, maker, description, authenticity, rarity weight, base value, clues: `scripts/frontier/frontier_items.gd`.

## Writing

The project owner supplies the writing. It is in data files, used word for word:

| File | Holds |
|---|---|
| `data/frontier/dialogue/<caller>.json` | 95 lines, in the game's dialogue format |
| `data/frontier/messages.json` | 18 restoration messages, and which task says which |
| `data/frontier/expert_insight.json` | a blank for every item and clue (**no Expert Insight lines have been supplied**) |

| Category | Said by | When |
|---|---|---|
| `frontier_intro` | sellers | arriving with that kind, in place of an ordinary greeting |
| `frontier_observe` | Old Amos, Mrs. Holt, Miss Vale, Toby | sometimes, in the place of an aside |
| `frontier_haggle` | sellers | the first low offer of the visit (before the counter line, which keeps the price; instead of the insult line) |
| `frontier_request` | Mr. Pell, Jo | arriving, if that kind is among the pieces you can show |
| `frontier_restored` | Mr. Pell, Jo | making an offer on a piece with every task done |
| `frontier_mended` | Mr. Pell | the same, if that canteen strap or flask seam was replaced |
| `frontier_remark` | Sheriff Reed | **never: preserved only** |

- Tutorial and story callers say only their own lines; an ordinary-priority greeting or aside is all that is replaced.
- Lines rotate through the game's dialogue memory: unheard first, never the same one twice running. Where a caller has one
  line for a kind, they fall back to their usual line rather than repeat it straight away.
- Reed is only ever in the shop for scheduled story events, which must not be interrupted. To use the three remarks, a
  non-story moment with Reed present and the badge on view would be needed; `sheriff` is deliberately not in
  `DialogueManager.NPCS`.
- The counterfeit message shows only if the player has found the copy out; otherwise the ordinary completion message does.
- "The wood grain is clearer" is used for every revolver grip, the reproduction's included, so the message gives nothing away.
- Taking a part off has no supplied message; the game's usual "Done: ..." line shows.

**Still developer-written, awaiting the owner:** item names, descriptions, clue texts, the "I noticed ..." phrases, task
names on the repair card, and the appraisal's "restored: ..." and mended-part texts (all in `frontier_items.gd` and
`frontier_bench.gd`). Earlier developer-written seller lines and Expert Insight lines were removed; with the insight file
blank, Expert Insight uses the game's own general lines.

## Restoration

Each piece rolls its own condition, independent of authenticity: dirt layers (always), cosmetic **marks** (65% each) and
**faults** (40% each where the piece can have them). Faults are also loupe clues and lower the price until mended.
Every piece starts with "Brush and wipe it clean" (dirt and tarnish, existing tools). Tasks are ordered by equipment, so one
that needs a later kit never holds back an available one; the card shows only the next task that can be done, otherwise the
game's "requires additional equipment" line.

| Task | Antiques | Kit | Tool | Material cost | Adds |
|---|---|---|---|---|---|
| Clean out the engraving | buckle, revolver, badge | cleaning | soft brush | | 2% |
| Clean the wooden grip | revolver | cleaning | cloth | | 2% |
| Clean the covering and straps | canteen | cleaning | soft brush | | 3% |
| Clean the leather | leather flasks | cleaning | soft brush | | 3% |
| Clean the decoration | canteen, flask | cleaning | soft brush | | 2% |
| Replace the bent hook stud | buckle | repair | screwdriver | $4 | repair |
| Replace the damaged cap | canteen, flask | repair | screwdriver | $4 | repair |
| Take the stains off the metal | canteen, badge | advanced | rust brush | | the corrosion layer |
| Polish the metal | buckle, revolver, flask, badge | advanced | cloth | $2 | 5% |
| Replace the torn strap | canteen | advanced | tweezers | $6 | repair |
| Stitch the burst seam | leather flasks | advanced | tweezers | $2 | repair |
| Set a turquoise | Silver Eagle only | precision | tweezers | $12 | repair |
| Replace the sprung pin | badge | precision | tweezers | $3 | repair |
| Ease the bent point back | badge | precision | tweezers | | repair |

The revolver is cosmetic work only: no moving parts, repairs or operation.

A repair adds back 80% of what its fault took off: `0.8 * (1 / mult - 1)`. Fault multipliers: stud and seam 0.88, cap 0.90,
strap, pin and bent point 0.85, stone 0.80. Gains are worked out from finished tasks, so nothing pays twice. Reproductions
never gain; their wrong stamps and tells are untouched. Mending a cheap or counterfeit piece loses the material cost, as
elsewhere in the game.

Behaviour: progress lives in `item["repair"]`, with `item["faults"]` and `item["marks"]`, so the game's existing save covers
it. Set aside for a caller, everything stays as it is. Put back on the shelf with a part off and no replacement fitted, the old
part goes back on. Nothing here moves the camera to the monitor.

On screen: damaged parts (crushed cap, bent stud, sprung pin, torn strap, empty setting, bent point, burst seam) show
wherever the piece is. During a task the old part turns or draws out, waits in the bench's existing parts tray, and the new one
goes in. Props (polish tin, thread spool, needle, awl, pliers) appear only for their task. The player uses the existing six
tools and the existing sounds.

## Values

Genuine value as found = `base` x clue multipliers x fault multipliers; the "dent" damage appears on 55%.

| Kind | Genuine, before faults (cheapest damaged to dearest undamaged) | Reproduction |
|---|---|---|
| Buckle | $96 to $207 | $7 |
| Revolver | $158 to $348 | $14 |
| Canteen | $75 to $144 | $6 |
| Flask | $96 to $206 | $8 |
| Badge | $112 to $326 | $8 |

## Assets

- `assets/frontier/<kind>/`: `<kind>.glb` (shared mesh; removable parts are named objects `Cap`, `Strap`, `Stud`, `Gem0/1`,
  `Bezel0/1`, `PinBar`, `PinMount`, `Emblem`), variant textures, `layer_*.png` (condition overlays, shared by a kind's
  variants), `icon.png`.
- `assets/frontier/bench/props.glb`: tin, spool, needle, awl, pliers.
- `scripts/frontier/`: `frontier_items.gd`, `frontier_skins.gd`, `frontier_bench.gd` (restoration and its animations).
- `art_src/frontier/` (ignored by Godot): untouched Meshy originals, editable `.blend` files, artwork, geometry data.
- `docs/frontier/`: comparison renders per antique, `restoration_states.png` (in game, three stages),
  `restoration_bench.png` (tasks under way), `blender_before_after.png`.

## Corrections to the Meshy models

| Model | Corrected |
|---|---|
| Buckle | baked-in relief replaced by a clean plate; mirrored back made plain; hook stud added; stud and stones separable |
| Revolver | small open edges capped; laid flat on its real low points; painted engraving removed so variants carry their own |
| Canteen | open edges capped (a few slivers remain); cap and strap separable; the dished underside is the original shape |
| Flask | back relief removed; front relief a separate part shown only on Longhorn Leather; cap separable |
| Badge | shell with modelled-in "SHERIFF" and stray posts replaced by a clean star plate of the same outline; pin and catch added; Meshy ball tips kept |

## Validation

Run headless in Godot 4.3 on `aabb316` with the patch, each with 0 failures:

| Test | What it covers |
|---|---|
| `frontier_bench` (new) | all 25 ids build with every fault; task order and places; kit-by-kit eligibility on one genuine piece per kind; every task of those five done with the real tools at reachable marks; costs charged once; no value from repeating a task; a reproduction restored without gaining; setting work aside mid-task; shelving with a part off; save and load |
| `frontier_check` (new) | 25 ids, years, textures, one mark per kind, clue rays on their intended spots, nothing crowded |
| `clue_reach` | every clue on every kind reachable by the loupe |
| `frontier_dialogue` (new) | 95 lines and the messages present; each line only from its caller, about its kind, at its moment; rotation; seller introductions in the shop; buyer request, restored and strap remarks; buyers collect the pieces |
| `smoke`, `story`, `harlan`, `repairs`, `bench`, `save`, `progression`, `interrupt` | the existing game |

- Web: a temporary build showing one antique of each kind, dirty and restored, ran in headless Chrome at 60 fps with no GL
  errors or warnings. It was a probe scene, not the played game.
- `git apply --check` passed against the main folder, including its uncommitted changes at the time.
- Tests ran with a separate save folder, so the real save was not used by them.


## Outstanding

- Not played by hand. The pictures and the scripted tests are the only checks of how the work feels.
- Optional artwork: `elk.png` (Mountain Hunter flask shows mountains and pines), a hand-painted horseshoe
  (`docs/frontier/ART_REQUESTS.md`).
- No new hand tools: stitching, stone setting and straightening use the tweezers, with props shown beside the work.
- The strap is swapped by a straight slide, and the chain links on the canteen's cap move with it.
- The "dent" damage uses the game's generic mark, which reads as a dark spot on bright metal.
- The badge's bent point is subtle seen straight from above.
- Customer interruption was tested by setting work aside as the game does, not by waiting for a caller in a played day.

## Rebuild

```
blender -b --factory-startup -P tools/frontier/render_art_sources.py
python tools/frontier/extract_art.py
blender -b --factory-startup -P tools/frontier/build_buckle.py
blender -b --factory-startup -P tools/frontier/build_models.py
blender -b --factory-startup -P tools/frontier/build_bench_props.py
python tools/frontier/buckle_textures.py
python tools/frontier/frontier_textures.py
python tools/frontier/condition_layers.py
python tools/frontier/render_restoration.py
godot --path . --resolution 640x520 -s tests/frontier_sheet.gd
python tools/frontier/compose_sheet.py
godot --path . --resolution 640x520 -s tests/frontier_states.gd      # with the patch applied
python tools/frontier/compose_states.py
```

Python needs Pillow, numpy and scipy, and the Windows Georgia Bold font.
