# Frontier collection: handoff

Branch `art/frontier-collection`, cut from `5321309`. **Not merged.** No shared script, scene or setting of the game is changed
on this branch: the wiring is a separate patch (below).

Collection commit: `COMMIT_HASH`.

Five antiques (belt buckle, revolver, canteen, hip flask, lawman's badge), five variants each: four genuine and one
reproduction. 25 variants on 5 shared meshes.

## Integration (for the main development conversation)

The patch was made and tested against `911bd03` ("The opening looks up the valley to the mountain").

```
git merge art/frontier-collection                 # adds only new files
git apply docs/frontier/integration.patch         # 7 shared files, 32 lines added
cp assets/frontier/belt_buckle/icon.png    assets/ui/items/belt_buckle.png
cp assets/frontier/revolver/icon.png       assets/ui/items/revolver.png
cp assets/frontier/canteen/icon.png        assets/ui/items/canteen.png
cp assets/frontier/flask/icon.png          assets/ui/items/flask.png
cp assets/frontier/sheriff_badge/icon.png  assets/ui/items/sheriff_badge.png
godot --headless --path . --import
godot --headless --path . -s tests/frontier_check.gd
godot --headless --path . -s tests/clue_reach.gd
godot --headless --path . -s tests/smoke.gd
```

What the patch does:

| File | Change |
|---|---|
| `scripts/items.gd` | five kinds added to `KINDS`; `make()` hands frontier kinds to `FrontierItems`; `estimate()` uses the item's own `base` |
| `scripts/models.gd` | loads `assets/frontier/<kind>/<kind>.glb` and calls `FrontierSkins.apply` |
| `scripts/condition.gd` | `info()` returns the frontier kinds' layers |
| `scripts/expert.gd` | a clue may carry its own `insight` and `noticed` lines |
| `tools/item_icons.gd`, `tests/clue_reach.gd`, `tests/smoke.gd` | allow for kinds with four genuine variants |

On `911bd03` with the patch: `clue_reach`, `frontier_check` and `smoke` each reported 0 failures. `git apply --check` also
passed on the main folder as it stood then (with uncommitted changes in `main.gd` and `shop_ui.gd`). Other tests were not run.

Decide when wiring:

- **Frequency.** Sellers pick evenly among all kinds, so the five new ones take 5 of every 17 or so visits. Weight the pick in
  `main.gd` if that is too many.
- **Story.** Nothing here touches the Harlan affair.
- **Dialogue.** `FrontierItems.DIALOGUE` holds suggested seller lines per customer and kind; nothing reads it yet.

## Assets and ids

| Kind | Model (triangles) | Item ids (reproduction last) |
|---|---|---|
| `belt_buckle` | 2,571 | `buckle_silver_eagle`, `buckle_brass_longhorn`, `buckle_rodeo_champion`, `buckle_copper_horseshoe`, `buckle_tourist_replica` |
| `revolver` | 5,252 | `revolver_frontier_standard`, `revolver_silver_presentation`, `revolver_ranchers_companion`, `revolver_collectors_edition`, `revolver_western_replica` |
| `canteen` | 5,250 | `canteen_military_surplus`, `canteen_ranchers`, `canteen_mountain_expedition`, `canteen_copper_traveler`, `canteen_tourist_reproduction` |
| `flask` | 3,681 | `flask_longhorn_leather`, `flask_silver_gentleman`, `flask_mountain_hunter`, `flask_copper_traveler`, `flask_tourist_replica` |
| `sheriff_badge` | 1,425 | `badge_county_sheriff`, `badge_deputy_sheriff`, `badge_frontier_marshal`, `badge_commemorative`, `badge_souvenir_replica` |

- `assets/frontier/<kind>/`: `<kind>.glb` (no embedded pictures), textures, `icon.png`. Buckle: `<variant>_{body,face,back}.png`.
  Others: one 1024 px `<variant>.png` each. Imported textures come to about 4.5 MB, meshes 0.6 MB.
- `scripts/frontier/frontier_items.gd`: all item data (name, year, maker, description, authenticity, rarity weight, base value,
  clues, condition layers, dialogue).
- `scripts/frontier/frontier_skins.gd`: which textures and material settings each variant uses.
- Renders: `docs/frontier/<kind>_{face,mat,back,under}.png`, each beside the painted Meshy original.

## Values and condition

Genuine value as found = `base` × its clues' multipliers (the same rule as other pieces); damage clues appear on 55%.
Reproductions are worth the kind's `fake_value` and cleaning never raises it.

| Kind | Genuine, as found (cheapest damaged to dearest undamaged) | Reproduction |
|---|---|---|
| Buckle | $96 to $207 | $7 |
| Revolver | $158 to $348 | $14 |
| Canteen | $75 to $144 | $6 |
| Flask | $96 to $206 | $8 |
| Badge | $112 to $326 | $8 |

Cleaning at the bench raises a genuine piece further (about 15 to 25% in the trial). For comparison, the existing kinds' base
values run from $55 (jug) to $240 (pocket watch) before their clues' multipliers.

Restoration is the existing bench cleaning only (dirt, tarnish, corrosion). No new tools, repairs or moving parts; caps do not open.

## Corrections to the Meshy models

| Model | Corrected |
|---|---|
| Buckle | lumpy relief baked into the front replaced by a clean plate; the back, which repeated the front picture, made plain; hook stud added |
| Revolver | small open edges capped; laid flat, resting on its real low points; painted engraving removed so variants carry their own |
| Canteen | open edges capped (12 slivers remain); the dished underside is the original shape and is now painted as metal |
| Flask | relief decoration on the back removed; front relief kept as a separate part shown only on Longhorn Leather |
| Badge | shell with "SHERIFF" modelled into it and two stray posts replaced by a clean star plate of the same outline; pin and catch added; Meshy ball tips kept |

Originals, painted and unpainted, are untouched in `art_src/frontier/meshy/` (`art_src` is ignored by Godot).

## Outstanding

- **Silver Eagle buckle still shows a red "EAGLE ART TO BE SUPPLIED" panel.** Do not ship it without `eagle.png`
  (`docs/frontier/ART_REQUESTS.md`), or remove `buckle_silver_eagle` from `ITEMS`.
- Mountain Hunter flask shows mountains and pines; no wildlife until `elk.png` is supplied.
- Not played by hand, and no web build was made.
- Damage clues use the game's generic dent mesh, which reads as a dark spot on bright metal.
- Tests that walk `Items.COPIES` or the glass-case comparison have no frontier entries; only the three tests above were run.

## Rebuild

```
blender -b --factory-startup -P tools/frontier/render_art_sources.py
python tools/frontier/extract_art.py
blender -b --factory-startup -P tools/frontier/build_buckle.py
blender -b --factory-startup -P tools/frontier/build_models.py
python tools/frontier/buckle_textures.py
python tools/frontier/frontier_textures.py
godot --path . --resolution 640x520 -s tests/frontier_sheet.gd
python tools/frontier/compose_sheet.py
```

Python needs Pillow, numpy and scipy, and the Windows Georgia Bold font. Editable files: `art_src/frontier/blend/`.
