# Worth a Fortune: handoff to the next Claude

Written 1 December 2026. This is the current handoff; older documents in `docs/` are background and may be out of date.
Read this, then `README.md` and `docs/POLISH_PASS.md`. Check anything here against the code before relying on it.

## The project
- **Worth a Fortune: Antique Shop Simulator**, a Godot 4.3 (Compatibility renderer) browser game: an antique shop in Pinecrest, winter 1956.
- Folder on the owner's PC: `C:\Users\Themo\Documents\SecondHand`
- Repository: https://github.com/jafetmora79-lab/Second-Hand (old name, kept)
- Live play link: https://jafetmora79-lab.github.io/Second-Hand/ (served from `gh-pages`)
- OpenGame Game Jam #1 (Simulation & management; Best use of Meshy AI). **Deadline 18 December 2026, aim to submit on the 16th.**

## State at handoff
- `main`, `feature/harlan-affair` and `fix/gameplay-presentation-polish` are kept at the same commit: the one that brought this
  handoff, the helper tools and the "Antique Shop Simulator" title sign. The live link was last published from `3b651a5`
  (`gh-pages` commit `efee04b`), before that sign: check `gh-pages` to see whether it has been published since.
- Work has been committed on `fix/gameplay-presentation-polish`, then fast-forwarded to `feature/harlan-affair`, and `main` when the
  owner asked.
- The title sign: replace `art_src/title/worth_a_fortune.webp`, run `python tools/make_logo.py` and `python tools/make_web_shell.py`
  (it needs `tools/shots/title_a.png`, from `tests/title_shot.gd`), then import.
- `git status` shows many modified `*.import` files: line-ending noise from reimporting. **Never commit them** (stage files by name).
  Do commit the `.import` file of a genuinely new asset. Never commit `.claude/`.
- Other worktrees exist (`SecondHand-frontier`, `SecondHand-frontier-dev`, `SecondHand-integrate`, and `gh-pages` checkouts in old
  temp folders). Leave them alone.

## The owner's rules (keep to them)
- **Commit and push only when asked. Publish the play link only when asked.** Never force-push. Never touch other projects' main branches.
- Never generate or convert concept art. The owner makes images (with ChatGPT); you may write the prompt.
- **Say the Meshy credit cost and get a yes before any paid call.** About 651 credits remained on 30 November (check first).
- No external AI APIs or paid services in the game.
- **Never call something fixed without screenshots from the game**, not only tests. Check the web build's screenshots before publishing.
- The owner does the play-testing: no long simulations. Show screenshots and let them judge; they want speed, and dislike long waits
  and long silences.
- Creative writing (character lines) is the owner's. Use approved lines; mark any new wording as a placeholder and ask for theirs.
- All background game runs are silent (`--audio-driver Dummy`; Chrome `--mute-audio`). Close any browser tab running the game as soon
  as you're done, including the app's Browser pane (a hidden tab there has twice been the "music in the background").
- The developer testing mode (`scripts/frontier/dev`) must never be in the web build.
- Keep the low-poly, pixel-textured look, the VeilPixel font, and the web build working.
- The shop is deliberately dim: the owner chose not to "fix" it (see Gotchas).

## Tools on this PC
- Godot: `C:/Users/Themo/Documents/godot43/Godot_v4.3-stable_win64_console.exe`
- Blender: `C:/Program Files/Blender Foundation/Blender 5.2/blender.exe` (`-b -P tools/<script>.py`)
- Python with Pillow; Node; Chrome.

## Working
**Tests** (headless, silent, in parallel): `bash tools/run_tests.sh smoke layout bench`
Main suites: `workshop tutorial tutorial_early catalogue clues mount passer_lines smoke menus stage7 turning progression repairs bench
save layout interrupt story harlan windup rest_check clue_reach sound_check documents frontier_dialogue frontier_check till offer
try_it playnotes endings`. All passed when each area was last changed. A full run takes about ten minutes; run it in the background.
`tests/case_view.gd` must be run in a real window (its on-screen check fails headless).

**Screenshots:** run a test windowed (drop `--headless`, add `--resolution 1280x720`, set `APPDATA` to a temp folder so the owner's save
isn't touched); images go to `tools/shots/`. Several `tests/*_shots.gd` already exist: **before creating a test file, check the name
isn't taken** (this went wrong twice).

**New or changed assets:** `<godot> --headless --audio-driver Dummy --path . --import`.

**Web build and check**
1. `<godot> --headless --audio-driver Dummy --path . --export-release "Web" <tempdir>/index.html`; `index.pck` must contain no
   `scripts/frontier/dev`.
2. `python -m http.server <port> --bind 127.0.0.1` in that folder, and headless Chrome with `--headless=new --mute-audio
   --remote-debugging-port=9533 --window-size=1280,720 --use-angle=d3d11 --user-data-dir=<temp>`.
3. `node tools/web_drive.mjs out.png go:http://127.0.0.1:<port>/index.html wait:30 ...`. To start from a prepared week, put the save made
   by `tools/make_test_save.gd` beside the page as `_test.save`, then: `go:… wait:30 putsave go:… wait:30`.
4. Click points at 1264x625: Continue (315,333); Work at the bench (631,586); Select an antique (1110,581); music box in the cabinet
   (848,370); work lamp (453,160); soft brush (757,480). Take a screenshot before trusting them.
5. Stop your server and Chrome afterwards (their "failed" background task notice is then expected).

**Publish** (only when asked): use a `gh-pages` worktree (one is at
`C:/Users/Themo/AppData/Local/Temp/claude/d1a50fdd67ee70fa/b1e6113d-bfcf-4eaf-828a-6dea88ae97fd/scratchpad/pages`; if it's gone,
`git worktree add <temp>/pages origin/gh-pages`). Fetch, `checkout --detach origin/gh-pages`, copy only `index.*`, add, commit, push
`HEAD:gh-pages`, then poll until the md5 of the live `index.pck` matches (usually under a minute). Run the git steps with
`GIT_TERMINAL_PROMPT=0` and time limits: one publish once stalled silently.

## What was done lately
Workbench rework (choose from the displays, tools picked up by hand, guided first restoration, auto-finish), counter playthings (Meshy
cash register that does sums, banker's lamp, hold Z to look closer), Closing Time and ending pages, title sign, more buyers and
"Offer something", "Try it" while appraising, and the first outside play-test's notes (door text, easier cleaning, Clean and Repair
bars, V shows the dirt, less lag). Details in `docs/POLISH_PASS.md`.

## Open
- **Play-test by a person:** lag in their browser, ease of cleaning and V, the 6-sellers/3-buyers balance and offer prices (`TASTES`
  in `scripts/main.gd`), all three weeks and the endings, sounds and music (never listened to by Claude), the shelf views.
- **Owner's writing still to come:** the "Offer something" lines (in brackets in the game), the two "Try it" results
  (`Condition.working`), Closing Time lines for day 2 onward, the details in `docs/OBSERVATIONS_TODO.md`.
- **Jam page:** edit `docs/JAM_SUBMISSION.md`; pictures, team names, any AI-use disclosure the rules ask for, and the font's licence.
- Small: cash register is partly out of view on squarer screens until you look right; small text is hard to read around 900x600.

## Gotchas
- After the day's opening or closing shot, `Shop.light_front` takes layer 1 off most lights and they stay at 15%: the shop looks dim.
  The owner prefers it. Only lights with the meta `own` (the two switchable lamps, helper lights) are exempt. A new light needs that
  meta or it will go dark in a real week while looking fine in tests that skip the shot.
- Tests that set `cinematics = false` and `title_menu = false` don't go through the opening shot or the warm-up (`_warm_up`).
- A Button that changes its text can keep its old width (the door notice is resized by hand in `update_status`).
- `visitor["offered"]` belongs to the dialogue choices; the shelf offer uses `visitor["shelf_offer"]`.
- Saving: `save_now` writes only the morning's week; `save_game` (when `cinematics` is on) writes it as it stands.
- Scripts keep CRLF line endings; scripted edits should preserve them.
- The Meshy originals the game no longer uses (whole models later split into `_parts`, `*_base_color.png`, the cut kettle, spyglass,
  coffee grinder and barometer, the unused HK kit pieces) left the repo after `fbe7f5f`. On the owner's PC they are in `archive/meshy_originals/`
  (ignored by git and Godot); anywhere else, `git checkout fbe7f5f -- <path>` brings one back. `tools/split_items.py` needs them to re-split.
- The in-app "Wheel zoom at the bench" report was never reproduced; the bench ignores the wheel.
- Camera ownership (`_view`, in order): monitor (`monitor_view`, only by a deliberate click, C, Counter or the notice) > catalogue/bench
  browsing > bench > customer (`talk_focus`, set when they arrive or speak) > Z zoom. The doorbell turns nothing. `_encounter_over`
  clears the flags; free look comes back by itself (`_look_room`).
- One clock: `game_hour` (8 to 20) drives the hands, the sky (`_push_light`) and the save ("hour", "night"). Nothing tweens `day_time`.
  It holds during the tour and menus, never runs back, and the evening runs `NIGHT_RATE` times faster after the last caller.
- Tutorial: each step's `allow` list is enforced (`Tutorial.allows`, ALWAYS keeps pause/settings/skip). Steps finish only on a real
  event (`TutorialSteps.observe` marks); only informational steps (`continue`/`linger`) move on without an action. The note is fixed on
  the left (`Tutorial.note_rect`); the held piece is framed to the right of it and the look tools sit beside it. Buttons have stable
  names (`Act_<words>`, `Order_<id>`, `CloseCatalogue`) that the pointer targets.
- Mechanisms: no "Try it" button. Winding the key (`Living.wound`) or turning a watch's crown (`Living.operated`), or right-clicking a
  piece with nothing to turn, tests it once (`_tried_it`); the notes show "Mechanical condition". A found mechanical fault gives the
  "mechanism" negotiation tactic. Flask and canteen caps have no part geometry, so they cannot be tested by hand.
- Ten tools (kits: cleaning = brush, cloth; mechanical = screwdriver, oiler, pliers; advanced = corrosion brush, needle and thread,
  adhesive; precision = tweezers, opening tool). Models: `tools/make_workshop_tools.py` (Blender). Where they live: `BenchTools`
  (ROLL_KINDS beside the mat, PEGGED on the pegboard hooks, BACK_ROW lying at the back, IN_TRAY the needle). A task whose `"tool"` is
  `""` is done by hand: hold the left button on the glowing mark with nothing in hand (`_hand_down`). Tool assignments are audited by
  `tests/tool_audit.gd`. Each tool has a first-use card (`Craft.CARDS`, pictures in `assets/ui/toolcards/` made by
  `tools/render_tool_cards.gd`); `craft.seen` (saved) remembers which have been used. Steps already satisfied by what the player did
  (an opened music box lid) complete themselves (`Mechanism.bench_update`).

## Answering the owner
Plain, short, honest about what wasn't checked. Send screenshots to them (they often follow from another device). End a turn that needs
a decision with one clear question.
