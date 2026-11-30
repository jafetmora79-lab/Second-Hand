# Frontier collection: handoff

Branch `art/frontier-collection` (cut from `5321309`). **Merged into `feature/harlan-affair` on 2026-11-30**, patch applied
(the integration steps below are the record of how). The branch itself only adds files; the changes to shared
game scripts are in a separate patch.

Restoration expansion commit: `f837b14`. Official writing: `7331613`. Final polish and developer testing: `0f21ee3`.
Pinholes, torn strap, editable writing: `a8db0c7` (take the branch tip).

Five antiques (belt buckle, revolver, canteen, hip flask, lawman's badge), five variants each (four genuine, one
reproduction), with inspection clues, condition, bench restoration, bench props and item data.

## Integration

The patch was made and tested against main-line **`4c7dc8d`** ("Level porch, clean walk through the door, ..."), which
this branch has merged. The check below also passes on the newer `26b0623` ("A red stitched mat on the counter, ..."),
which has not been merged here or tested with these changes.

First, to see whether the patch still fits the branch you mean to merge into (a throw-away worktree; nothing is changed):

```powershell
powershell -ExecutionPolicy Bypass -File tools\frontier\apply_integration.ps1 -Check feature/harlan-affair
```

It applies three-way, so lines that have moved or whose neighbours changed are still placed; real overlaps are listed by file.
When you do want it in:

```powershell
git merge art/frontier-collection
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\frontier\apply_integration.ps1 -Apply
```

`-Apply` applies the patch and copies the five ledger icons into `assets/ui/items/`. It commits nothing. Then:

```
godot --headless --path . --import
godot --headless --path . -s tests/frontier_check.gd
godot --headless --path . -s tests/frontier_bench.gd
godot --headless --path . -s tests/frontier_dialogue.gd
godot --headless --path . -s tests/frontier_dev_test.gd
godot --headless --path . -s tests/clue_reach.gd
godot --headless --path . -s tests/smoke.gd
```

| File | Change in the patch |
|---|---|
| `scripts/items.gd` | five kinds in `KINDS`; `kind_info()` and `make()` hand them to `FrontierItems`; `estimate()` uses the item's own `base` |
| `scripts/models.gd` | loads `assets/frontier/<kind>/<kind>.glb`, calls `FrontierSkins.apply` |
| `scripts/mechanism.gd` | `attach`, `ensure`, `steps_of`, `fixed_text` hand frontier kinds to `FrontierBench` |
| `scripts/restore.gd` | a step may name the `kit` it waits for |
| `scripts/condition.gd` | frontier layers; each finished task adds its share; a mendable fault doesn't hold back cleaning gains; mended faults leave the damage line |
| `scripts/expert.gd` | a clue may carry its own `insight` and `noticed` lines |
| `scripts/main.gd` | frontier lines at arrival, haggling, buyer request and offer; frontier bench and completion messages; **both buyers now collect the `frontier` category**; developer testing hooks (below) |
| `export_presets.cfg` | leaves `scripts/frontier/dev/*` out of exports |
| `scripts/dialogue/dialogue_manager.gd` | merges `data/frontier/dialogue/<caller>.json` into each caller's lines; `restored` and `repaired` conditions; six new categories |
| `tools/item_icons.gd`, `tests/clue_reach.gd`, `tests/smoke.gd` | allow for kinds with four genuine variants |

No change to customer scheduling, the save format, the storyline, menus, equipment prices or kit contents.

Likely conflicts with the main session: `main.gd` and `export_presets.cfg`. In `main.gd` the testing hooks are a
`FRONTIER_DEV` constant, a `test_session` flag, a few lines in `_ready`, an early return in `_write_save`, `delete_save`,
`finish_day` and `_end_day`, and one `visitor.has("test_item")` branch in `_arrived`. All are inert unless a testing
session is running. One line elsewhere in `main.gd` now takes a requested kind's name from `Items.kind_info`.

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

Year, authenticity, rarity weight, base value, clue places and effects: `scripts/frontier/frontier_items.gd`. Their words:
`data/frontier/writing.json`.

## Writing

The project owner supplies the writing. It is in data files, used word for word:

| File | Holds |
|---|---|
| `data/frontier/dialogue/<caller>.json` | 95 lines, in the game's dialogue format |
| `data/frontier/messages.json` | 18 restoration messages, and which task says which |
| `data/frontier/expert_insight.json` | the 25 supplied Expert Insight lines, and which line each item's clue carries |
| `data/frontier/writing.json` | the developer's placeholder text, for the owner to rewrite |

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

**Still developer-written, awaiting the owner:** everything in `data/frontier/writing.json`: family names, variant names,
makers, descriptions, clue texts, the "I noticed ..." phrases, the clue and appraisal wording for each fault, repair task
names and materials, and the appraisal's restoration wording. It moved there from the scripts word for word (the game's text
was compared before and after). Edit the words between the quotes; no script needs touching. Pieces already in a saved game
keep the words they arrived with.

In game the five are called by family name (Belt buckle, Canteen, Hip flask, Old revolver, Lawman's badge); the variant
names show only in the developer panel, and descriptions and makers are not shown yet. `docs/FRONTIER_WRITING_REVIEW.md`
lists all 25 variants with their text, where each clue is, what can be seen there, facts to verify and places where text
and picture disagree. Regenerate it after editing (see Rebuild).

## Expert Insight

The 25 supplied lines are in `data/frontier/expert_insight.json`, word for word. **19 are switched on**, across 61 clue
places; each sits on a clue with something visible to look at, and none says whether a piece is genuine or what it is
worth. The skill's mechanics are unchanged: the game asks a clue for its line, and a clue without one gets the game's
general line.

**6 are switched off** because no variant shows what they talk about:

| Family | Line | Missing |
|---|---|---|
| Canteen | That covering may have been replaced at some point. | a replaced covering |
| Canteen | The markings near the neck deserve a closer look. | markings near the neck (stamps are on the back) |
| Canteen | I wonder whether the strap and the body are from the same period. | a visible difference in period |
| Canteen | There's something interesting about the finish beneath the covering. | a clue on that finish |
| Badge | Notice how the finish has worn around the points. | a clue about wear at the points |
| Revolver | I'd like to establish whether the decorative work belongs to the same period as the rest of the piece. | decoration of another period |

To switch one on, add the visible detail, set `enabled` and name it under `items`.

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

A lasting dent is a decal on the metal. A finished piece shows the supplied completion message (a found-out reproduction,
the counterfeit message and what was under the grime).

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
- `assets/textures/antiques/frontier/dent.png`: the dent decal.
- `docs/frontier/`: comparison renders per antique, `restoration_states.png` (in game, three stages),
  `restoration_bench.png` (tasks under way), `blender_before_after.png`.

## Developer testing

For debug builds only. `main.gd` adds the panel only when `OS.is_debug_build()` and the script exists, and the export
preset leaves `scripts/frontier/dev/` out.

Start straight in a testing session (the ready-to-play copy):

```powershell
& "C:\Users\Themo\Documents\godot43\Godot_v4.3-stable_win64.exe" --path "C:\Users\Themo\Documents\SecondHand-frontier-dev" -- --frontier-test
```

Without `-- --frontier-test` the game starts as usual; **F8** opens the panel and **Enter Testing Mode** starts a session
(a day in progress is left unsaved). Run it outside the Godot editor: in the editor F8 stops the game.

| Control | Does |
|---|---|
| Antique Family, Variant | picks one of the 25 |
| Condition | Pristine condition, Light wear, Moderate wear, Heavy wear, Maximum supported damage |
| Damage | tick or untick each fault, dirt mark and the lasting dent the variant can carry; authenticity never changes |
| Inspection State | clues not yet found, or all found |
| Place on Appraisal Mat | a seller walks in with the piece; inspect and haggle as in play |
| Place on Workbench, Place on Display Shelf, Add to Test Inventory | the last also lists it in the ledger; never two of one variant |
| Unlock Test Equipment | every kit, for this session |
| Restoration Task, Start Restoration, Start at Selected Task | the last marks earlier tasks done so you do the chosen one by hand |
| Preview Before, Preview After, Close Preview | a copy at the bench; the real piece is untouched |
| Reset Current Task, Reset Restoration | a part's removal and fitting reset together |
| Interrupt Restoration, Resume Restoration | as when a caller is answered |
| Customer, Spawn Seller, Spawn Buyer, Ring Doorbell, Customer Arrives During Restoration, Clear Test Customer | the game's own callers and doorbell |
| Dialogue, Test Dialogue, Next Dialogue Line | cycles the supplied lines for the family; if the chosen caller has none of that type, every caller's |
| Clear Test Scenario | reloads a fresh session |
| Exit Testing Mode | back to the ordinary game and main menu |

A session starts with $5,000, nobody due and no tutorial. Saving and deleting the save are off and the day cannot end, so
money, equipment, pieces, reputation, story and endings are untouched. Changes made in Settings are kept, as usual.

## Corrections to the Meshy models

| Model | Corrected |
|---|---|
| Buckle | baked-in relief replaced by a clean plate; mirrored back made plain; hook stud added; stud and stones separable |
| Revolver | small open edges capped; laid flat on its real low points; painted engraving removed so variants carry their own |
| Canteen | open edges capped; cap and strap separable; the deep hollow underneath brought to a shallow flat foot and painted as metal |
| Flask | back relief removed; front relief a separate part shown only on Longhorn Leather; cap separable |
| Badge | shell with modelled-in "SHERIFF" and stray posts replaced by a clean star plate of the same outline; pin and catch added; Meshy ball tips kept |

## Final polish

All 25 variants were viewed from seven sides (`tests/frontier_audit.gd`) and checked for see-through pixels over 26 views.

| Area | Correction |
|---|---|
| Open meshes | rims of damaged and removable parts closed; buckle slivers filled and a floor added under its rim groove |
| Pinholes | every frontier surface is drawn from both sides, so the few slivers folded the wrong way no longer show through: **0 see-through pixels** for all five, intact and damaged. (`--culled` shows what the meshes alone would leave: at most a few hundred pixels) |
| Canteen | flat foot, without the black shading the old hollow left in its paint; the strap is torn right through, its frayed ends apart, as its clue says |
| Badge | ball tips closed; pin split into whole bar and mount; bent point creased |
| Reproductions | colours, stripes, blots, seams and flaking toned down; less gloss |
| Grime | lighter, so stamps stay readable on the appraisal mat |
| Dents | a decal on the surface instead of a floating dark spot |
| Marshal badge | two plain discs are now small stars |

Restoration results that read better: the torn strap against the new one, the straightened badge point (larger bend, side
view while working) and the dirt layers coming off.

## Validation

Run headless in Godot 4.3 on `4c7dc8d` with the patch, each with 0 failures:

| Test | What it covers |
|---|---|
| `frontier_dev_test` (new) | the panel and its labels; all 25 at every condition; shelf, inventory, bench, task start, preview, interrupt and resume; callers; dialogue; no save written or removed, no day end; clean exit; Expert Insight data |
| `frontier_bench` | all 25 ids build with every fault; task order, eligibility, real tools, costs, value; set aside, shelving, save and load |
| `frontier_check` | 25 ids, years, textures, marks, clue rays on their spots, two-sided surfaces, no missing writing, the strap severed |
| `frontier_dialogue` | supplied lines and messages, who says them and when; no Expert Insight line beyond the supplied ones |
| `clue_reach` | every clue reachable by the loupe |
| `smoke`, `story`, `harlan`, `repairs`, `bench`, `save`, `progression`, `interrupt` | the existing game |

- Release web export (checked at `0f21ee3`, not repeated since): no file from `scripts/frontier/dev/` in the pack (about 40.2 MB). In headless Chrome with F8 pressed,
  the title menu stayed as it was, 60 fps, no GL errors or warnings. The probe did not play a day.
- `apply_integration.ps1 -Check feature/harlan-affair` passes; `-Apply` was tried in a throw-away worktree of this branch.
- Tests ran with the dev copy's separate save folder.

Review pictures (not in the repository): `C:\Users\Themo\Documents\SecondHand-frontier-review\`. `1_variants_*` shows each
family restored and damaged, front and rear; `2_clues_*` every clue; `3_replacements.png` parts being fitted;
`audit_*` the all-side views. The older pictures in `docs/frontier/` predate these corrections.

## Outstanding

- Not played by hand. The pictures and the scripted tests are the only checks of how the work feels.
- At maximum damage the pieces look dark on the shelf and bench until cleaned.
- Optional artwork: `elk.png` (Mountain Hunter flask shows mountains and pines), a hand-painted horseshoe
  (`docs/frontier/ART_REQUESTS.md`).
- No new hand tools: stitching, stone setting and straightening use the tweezers, with props shown beside the work.
- The strap is swapped by a straight slide, and the chain links on the canteen's cap move with it.
- Dents are painted decals; the metal is not reshaped.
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
godot --path . --resolution 1280x720 -s tests/frontier_review.gd -- --out=<folder>/pictures
python tools/frontier/compose_review.py <folder>
godot --headless --path . -s tools/frontier/dump_writing.gd           # with the patch applied, after editing writing.json
python tools/frontier/writing_review.py                               # docs/FRONTIER_WRITING_REVIEW.md
godot --path . --resolution 480x400 -s tests/frontier_audit.gd -- --out=<folder>/audit      # add --holes [--culled] for the see-through check
```

Python needs Pillow, numpy and scipy, and the Windows Georgia Bold font.
