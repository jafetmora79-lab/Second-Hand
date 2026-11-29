# Second Hand: restoration bench hand-over

Repo `jafetmora79-lab/Second-Hand`, branch **`restoration-bench`** (latest: `47f88f1`). Godot **4.3**, Compatibility renderer,
web export. Play link (the `gh-pages` branch): https://jafetmora79-lab.github.io/Second-Hand/

## The goal

Turn the shop's restoration bench into a physical antique-restoration system, in six phases. Phases 1-5 are done and live.

| Phase | What | State |
|---|---|---|
| 1 | Surface-aware cleaning: only where the brush touches; turn the piece; progress kept through the doorbell and saves | done |
| 2 | Six first-person tools with pickup/idle/contact/put-down animation, on the surface, sounds, small effects | done |
| 3 | Condition: dirt, tarnish, rust/verdigris where they fit; patina and clue marks never touched; appraisal; pay once | done |
| 4 | Mechanical repairs, three prototypes: compass, pocket watch, music box | done |
| 4b | Extend repairs to the other antiques (dog bank, snow globe, bear, decoy, jug) | toy car, lantern, phone and camera done; the rest **not started** |
| 5 | Progression: tool catalogue (tools unlock operations), material costs, value by condition/authenticity/quality/damage/kind | done |
| 6 | Integration: discoveries feed the ledger, a collection encyclopedia, NPC dialogue (doorbell interruption already works) | **not started** |

## Where things are

- `scripts/dirt.gd` (class `Dirt`): grime layers on the surface. Per piece, a 32^3 grid with 6 facings per cell (front and back of a
  thin wall stay separate), in one R8 texture read by `shaders/dirt.gdshader` (an overlay; layers chain by `next_pass`). Layers:
  dirt, tarnish, corrosion. Item keys `grime`/`dirt`, `tarnish`/`tarnish_cells`, `corrosion`/`corrosion_cells`. Meshes with meta
  `no_dirt` are skipped; `bare` ones (paper dial, compass card) take dirt only. Call `Dirt.prepare(node)` right after `Models.build`.
- `scripts/condition.gd` (class `Condition`): which layers each kind has, patina text, appraisal (from what the player knows only:
  never leak a copy or unfound damage), value: `as_found x gain`, gain from layers removed x quality x damage + repair worth.
- `scripts/bench_tools.gd` (class `BenchTools`): the six tools (built from primitives, tip at the origin, +Y up the handle), the roll,
  states rest/pickup/idle/contact/putdown, kept on the surface (`_onto`) and out of the piece (`_clear`), sounds and specks.
- `scripts/mechanism.gd` (class `Mechanism`): the prototypes' works, attached right after `Models.build` (before `Dirt.prepare`). It
  fixes the Meshy geometry at build time (no asset changes): cuts the compass card onto its own pivot, cuts the watch's painted back
  and adds a hinged back over a procedural movement, adds the music box's ratchet/click/screw. `STEPS` per kind; state in
  `item["repair"]`; each target has a `view` (the side to turn toward the eye).
  The toy car's base plate is cut out of the underside at build time (`_cut_hatch` splits triangles along the edges); its steps
  depend on whether the spring is broken (`steps_of`), and `MULTI` names targets that are several places.
  The lantern is one mesh of loose pieces (`Mechanism.pieces`): its globe, guard and filler cap are taken off at build time.
  A hold, once begun on its mark, counts on while the mouse stays put (`Mechanism.still`), since parts move as they're worked.
- `scripts/main.gd`, bench section (search "restoration bench"): `start_restore`, `stop_restore`, `_scrub`, `_bench_frame`,
  `_tool_aim`, `select_tool`, `buy_tool`, `show_catalogue`, `_pay_materials`, `_show_repair`, `_restored(st, stay)`.
- The bench's controls: a left-drag on the piece works it, beside it (or the right button, or WASD) turns it; the guide card
  (`ShopUi.show_guide`, text from `main.bench_guide`) has turn buttons and "Show me" (`bench_show`). `tests/turning.gd`.
- `scripts/shop_ui.gd`: `show_tools`, `show_appraisal`, `show_repair`, `show_catalogue`. `scripts/ui_style.gd`: the font
  (VeilPixel, sizes 13/26/39/52; its fallback has tamed line metrics so text centres), `baseline_in`, `label_box`, button padding.
- Sounds: `tools/make_audio.py` (`python tools/make_audio.py tools` makes only the tool/mechanism sounds; add new ones at the END of
  `tools()` so existing sounds stay byte-identical).

## Tests (all pass at 47f88f1)

Godot: `C:/Users/Themo/Documents/godot43/Godot_v4.3-stable_win64_console.exe` (on Linux: the 4.3 stable headless binary).
`godot --headless --path . -s tests/<name>.gd`; "Parameter "m" is null" lines are harmless dummy-renderer noise.

- `bench.gd` (127 checks, ~13 min): cleaning, turning, doorbell, save/load, tools, condition. `repairs.gd` (259, ~4 min; it scrubs one piece for real and wipes the rest at once, FULL=1 scrubs all).
  `progression.gd` (21). `smoke`, `story`, `clue_reach`, `save`, `sound_check`, `windup`.
- Windowed (need a display; write `tools/shots/*.png`, which is git-ignored): `ui_align.gd` (text centring, must pass), `bench_shots`,
  `tool_shots`, `condition_shots`, `mech_shots`, `catalogue_shots`, `talk_shots`. In windowed shot scripts, disable input first
  (`g.set_process_unhandled_input(false)`, `g.ui.set_process_input(false)`), and give tests every tool
  (`g.tools_owned = BenchTools.KINDS.duplicate(); g.bench_tools.set_owned(g.tools_owned)`).
- Tests that save must call `delete_save()` (a leftover save makes `smoke` start on the continue screen and fail).
- Don't run two suites that save at once (they share `user://week.save`).

## Lessons (cost real time)

- Never search orientations in a script to reach a part: it looks like the piece spinning forever. Use the target's `view_of()`.
- Compare positions in the piece's own space (`node.to_local`): the piece turns on the bench between steps.
- A decal's mesh is built where it lies (its node sits at the origin): use its AABB centre, not its position.
- A piece not yet in the tree reports `is_visible_in_tree() == false`.
- Godot sizes text lines for every font in the fallback chain; FontVariation spacing on the fallback doesn't help (labels ignore it).
- Pixel fonts: only integer multiples of the grid stay crisp. The user wants VeilPixel kept.
- The in-app browser pane keeps a game tab playing music when hidden: close the tabs after a web check.

## Publishing the web build

1. `godot --headless --path . --export-release "Web" <dir>/index.html` (the pack is ~73 MB; it must stay under GitHub's 100 MB).
2. Check out `origin/gh-pages` in a separate worktree, copy `index.*` over, keep `.nojekyll`, commit, `git push origin HEAD:gh-pages`.
3. Wait until `index.pck`'s Content-Length on the site matches the new file.

## The user's rules

- Never generate or convert concept art; the user makes images (in ChatGPT, from prompts).
- Confirm Meshy credit costs before any paid call. No external AI APIs or paid services in the game.
- Commit only when asked; messages end with `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`. Push only when asked;
  never force-push; never touch other projects' main branches. Publishing the play link only when asked.
- Never claim something is fixed without rigorous visual verification in the game (screenshots), not only tests.
- Keep the low-poly pixel-texture look and the performance targets; web build must keep working.

## Next steps, in order

1. **Phase 4b**: repairs for the other antiques (suggested order: snow globe, dog bank, then
   bear, decoy and jug, which probably need a glue or filler tool), one at a time, same pattern as `mechanism.gd` (fix its geometry first, steps with
   real tools at real pivots, a `view` per target, `FIX` worth per kind, tests in `repairs.gd`, shots in `mech_shots.gd`). Needs
   the local machine (Blender for model repairs: see `tools/repair_antiques.py`; visual checks).
2. **Phase 6**: bench discoveries into the ledger's findings (once each), a collection encyclopedia (new script, saved with a
   default for old saves, a ShopUi page), NPC dialogue lines about restored pieces and exposed copies (`data/dialogue/*.json`).
   Can be done without Meshy/Blender; UI needs a visual check on a desktop.
3. Known small things: verdigris layer covers the whole model except `bare` parts; the screwdriver/tweezers/oiler do nothing on
   pieces without a mechanism; the ledger, menus and ending screens weren't re-checked after the text-centring change.
