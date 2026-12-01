# Gameplay and presentation polish pass

Branch `fix/gameplay-presentation-polish`, started from `9679ea5` (feature/harlan-affair). Not merged; waiting for the owner's review.

## Tutorial (first morning)
look around → porch monitor → workbench and catalogue → "Equipment arrives by mail" → back to the counter → door → let Old Amos in →
pick up the music box → turn → open → wind → magnifying glass → a detail → Expert Insight → appraisal notes → negotiation → "You're
ready to run the shop."

* No ticks, completion sound or confirm buttons. Anything done early is passed over.
* Notes that only explain (winding, the detail, the notes, the last line) move on by themselves after 4.5–25 s on screen.
* Held back until Old Amos has gone: refusing or declining him, and closing the shop. "Skip tutorial" still asks first.
* The first customer is scheduled as you reach the counter; the walk up the path still takes its normal time before the bell.

## Addendum: the three appraisal techniques
| Way (`scripts/inspect_rules.gd`) | To note it | Gold flecks |
|---|---|---|
| normal | click it | no |
| magnifier | glass raised, click it under the glass | no |
| insight | Expert Insight on, click it | yes |
| combined | glass raised with Insight on (or Insight showed that spot earlier), click it | yes |

* Pointing, turning and the wheel note nothing. The wheel only changes the glass's strength; the piece frames itself.
* Winding and listening still find what is heard; bench findings are as before.
* Genuine and copied marks take the same technique, and genuine pieces glint too, so the technique gives nothing away.
* Old saves keep their found details; the way is read from the table, so nothing new is stored except the spots Insight has shown.
* Every clue of every version is listed in `docs/CLUE_AUDIT.md`; `tests/clues.gd` tried each reachable one with and without each tool.
* Tutorial: plain damage (only if this music box has any) → the small mark with the glass → Insight → the highlighted detail. The
  music box has no combined detail, so that way is not demonstrated in the tutorial.

**For the owner to check:** the classifications are judgement calls (the table is one line per clue). Some existing clue words describe
touch or weight ("far too light", "cold") but are read here by looking; the models were not changed.

## Addendum: catalogue, keycaps, tutorial arrows
* Cause of the stray arrow: the tutorial pointed at "Back to the counter" while it was faded out behind the open catalogue. Arrows now
  go only to a button that is visible, enabled, on the page in front and on screen (`TutorialSteps.usable`).
* Order: open → read (about 7 s, or until you order) → "Close the catalogue when you're ready." → "Head back to the counter." The
  tutorial is silent while the mail-order slip or receipt is up.
* "Place order" opens a mail-order slip; "Confirm order" (live after 0.35 s) checks funds and prerequisites again and pays once; the
  receipt closes itself after 3.5 s. Prices and delivery days are unchanged.
* Kit pictures: `tools/render_kits.gd` from the bench's tool models; the precision kit (no models) and the typewriter keycaps:
  `tools/make_keycap_art.py`. `scripts/key_cap.gd` draws every key and presses it while held.
* Before: the owner's screenshot (long list, red "On its way", arrow at nothing). After: run `tests/catalogue.gd` windowed
  (`tools/shots/cat_*.png`).

## Rebalance: finding is easy, reading takes the right tool
* **Floating plate:** the music box is modelled with its lid open, so the Harlan dedication plate was laid on the lid but stayed with
  the box. `scripts/clue_mount.gd` now gives each detail to the part it lies on; artwork, aim, flecks and the close look follow it.
* The three-line brass block is gone. The dedication is an aged brass plate lettered with its own words; the watch serial, compass
  presentation and carriage clock maker are engraved artwork (`tools/make_engravings.py`). (The brief called it a manufacturer's
  plate; it is the story's dedication plate. The maker's mark is struck into the wood underneath, as before.)
* Before/after renders: `tests/plate_shots.gd` (PREFIX=before|after).
* The pointer says "Examine", or "Look closer" with the Z key, within a forgiving distance of a detail in sight; a detail for a
  dealer's eye says nothing until Insight is on (or has shown it). Nothing is noted without a click.
* Every version carries at least one detail for Insight and one for the glass (`tests/mount.gd`). Genuine and copy use the same ways.
* Insight says "I should examine the other side.", "Some details may need a closer look.", "There's nothing else unusual here." or
  "I've examined everything I can find."

**For the owner (since changed below):** the music box has no combined detail, so the tutorial skips "Take a closer look at the highlighted detail."
Five antiques have only one detail they are sure to carry (carved bear, lantern, camera, snow globe, jug); that detail is now
"combined" so Insight has a use on them, which hides their maker's mark until Insight is used. A second detail on each (artwork and a
note) would let the mark go back to the glass alone.

## Final balancing: a second detail on the five
* The bear's signature, the lantern's stamp, the camera's lettering, the globe's plate and the jug's crown are the glass alone again
  (the bear's and lantern's were plain-sight before this and the last pass; they now say "Look closer").
* Each of the five has one new detail for Expert Insight, drawn on the model (`tools/make_wear_art.py`; the globe's cottage is
  painted over its own surfaces). The words are the owner's and follow what is drawn, not whether the piece is genuine:

| Antique | Drawn "hand-made / used" (versions) | Drawn "uniform / unworn" (versions) |
|---|---|---|
| Carved bear | 0, 2, 3 | 1 (machine cuts), 4 (resin) |
| Lantern | 0, 2, 4 | 1 (spot welds), 3 (plastic globe) |
| Folding camera | 0, 1, 2, 4 | 3 (vinyl bellows) |
| Snow globe | 0, 2 | 1 (paper plate), 3 (glitter), 4 (dime store) |
| Stoneware jug | 0, 2, 4 | 1 (tea stain), 3 (modern glaze) |

  So a copy given away only by its mark can look well made. These notes move no estimate, don't narrow it, and can't be bargained
  with. Pieces already on a saved shelf don't gain them.
* Before/after renders: `tests/craft_shots.gd`.
* Only the pocket watch's mismatched serials still needs both tools. The first time such a detail has been shown by Insight, two
  sentences appear beside it, once per week of play (kept in the save). The opening tutorial is unchanged.
* **For the owner:** the brief places the snow globe's marking underneath the base; the genuine plate is on the front, and was left
  there. The new details are small pixel artwork and read faintly on the lantern's burner and the jug's even glaze. Appraisal
  durations have not been measured by a person.

## Controls
| Where | Control | Does |
|---|---|---|
| Shop | left-drag on scenery / WASD, arrows | look around (screen-edge panning removed) |
| Shop | C / Q / E | porch monitor / counter / workbench |
| Inspection | left-drag; click; right-click; Z; V | turn; examine a detail; moving part; glass; Expert Insight |
| Inspection | wheel (glass raised) | glass strength |
| Inspection | the two emblems at the left | Expert Insight and the glass by mouse |
| Inspection | click or Space during a discovery | end the close look |
| Bench | tool button or key; left on the piece; left beside it; 0 | take a tool; use it; turn; put it down |
| Bench | the small sign by the mouse | says whether the left button will use the tool or turn the piece |

## Appraisal sheet
400 wide, 26 px text, scrolling notes, damage gathered under "Condition", "Hide" folds the notes. Only "Make an offer" and "Put it down".

## Expert Insight and discoveries
New brass eye and loupe emblems (`tools/make_insight_art.py`). Gold flecks rise from every unread detail in sight, in place of the
square markers. On a new find the view turns to the detail and narrows (the camera does not move, so it cannot clip), then returns;
condition and mechanism finds get a shorter, gentler glance; details heard or found at the bench get the subtitle only. The owner's
lines are used for their clues (`Expert.INSIGHT`, `Expert.observed`); everything else shows existing text. See
`docs/OBSERVATIONS_TODO.md`.

**For the owner to check:** the approved line says "One of the teeth is missing", while the comb's note says two teeth are missing.
"Years of handling, by the looks of it." has no matching clue and is not used.

## Sound
`tools/make_polish_audio.py`: clue, doubtful clue, concentration, pencil, clink, and six syllables for each of 15 callers (synthesised
locally). The old arpeggio, buzz and shared syllable bank are gone. Settings has a separate "Voices" volume.

| Caller | Pitch (Hz) | Letters per syllable | Character |
|---|---|---|---|
| Old Amos | 88 | 6 | rasp, slow |
| Miss Vale | 196 | 5 | clear |
| Mrs. Holt | 178 | 5 | breathy, soft |
| Toby | 262 | 3 | quick |
| Stranger | 102 | 4 | muffled |
| Mr. Pell | 132 | 5 | nasal |
| Jo | 214 | 4 | bright |
| Sheriff Reed | 96 | 5 | steady |
| Victor Mercer | 118 | 5 | smooth |
| Hiker | 134 | 4 | breathy |
| Peddler | 150 | 3 | lively, nasal |
| Craftswoman | 170 | 4 | firm |
| Old woman | 200 | 6 | trembling |
| Young man | 150 | 3 | rough |
| Robber | 80 | 3 | muffled, abrupt |

## Dialogue
The approved lines for the five ordinary callers are in their files (`tools/apply_passer_dialogue.py`). Returning lines follow how the
last visit ended and aren't repeated for six days. **There is no shop expansion in this version**, so the bigger-shop lines are in the
data but wait on a `shop_expanded` event that nothing raises yet.

## Pacing (seconds between callers)
none 3–7, cleaning 8–15, mechanical 15–25, advanced 25–40, precision 35–60, nothing to work on 4–8, first of the day 4–8, occasional
quiet spell 60–90. The number of callers in a day is unchanged, so daily trade and the rent challenge are not.

## First-customer freeze
Cause: the antique was built, textured and first drawn all in one frame when it appeared. It is now prepared over several frames
while the customer walks in. Worst frame between "Let them in" and the first line, on the development PC:

| | before | after |
|---|---|---|
| Browser (headless Chrome) | 2008 ms | 115 ms |
| Windows | 232 ms | 102–108 ms |

## Saves
Old weeks load. New fields (`marks`, `lessons`) and the voice volume setting have defaults.

## Not done or not verified
* No play-test by a person; voices and sounds have not been listened to.
* Portrait phone screens: nothing gets stuck off screen except the folded notes (touch their edge), but text is too small to read.
* 1600×900 and 1920×1080 were not re-screenshotted in this pass.
* Frame stability, workbench entry and later arrivals were not timed; no lower-end hardware.
* The workbench cursor sign has not been looked at on screen.
* No Windows export was made.

# Workbench pass

## How the bench works now
* **Choosing:** one "Select an antique" button. The view goes to a cabinet or the counter case; point at a piece for its name, `<` / `>`
  change display, click to fetch it (the cabinet's doors open and shut round it). Pieces with nothing to do glint now and then and
  say "Fully restored." or "Nothing more to restore with your current equipment."
* **Tools:** click one on the bench to take it up; click another to swap; Esc lays it down (before it pauses). Only delivered tools.
* **Mouse:** left uses the tool; a short right click works a part (and counts for the repair step that asks for it); holding the right
  button on the piece and dragging turns it. The wheel does nothing at the bench.
* **Finishing:** when nothing more can be done with what you have, the tool goes down, the piece is shown with its old and new value,
  and it goes back to its shelf.
* **Condition:** a piece is dirty from the first time it is seen on the counter; the bench adds nothing.
* **Lamp:** click the work lamp's shade.
* **Mats:** rebuilt in Blender (`tools/make_mats.py`).
* **First sitting:** a guided restoration the first time there is both a piece and the equipment for it.
* **Pacing (seconds):** first of a day 3–8; nothing to work on 8–18; cleaning 15–25; mechanical 22–35; advanced 30–45;
  precision 40–60. "Work" means something the delivered tools can do.

## Checks
`tests/workshop.gd` (headless or windowed, screenshots `tools/shots/ws_*`), `tests/workshop_more_shots.gd` (windowed, `wb_*`).

## Not done or not verified
* No play-test by a person; sounds not listened to; the web build was checked for the bench before it was published.
* Wheel zoom: no wheel handling existed in the bench code before this pass either; a check now proves the wheel changes nothing.
  If something still looks like zooming in the browser, it needs to be seen there.
* The tools' working animations are the existing ones.
* Cabinet views are dim behind the glass. Shelves now fill from the sides first so the doors don't hide a piece; a full middle
  place still sits behind where the doors meet.

# Counter playthings
For fidgeting only; none of it changes the game.
* **Cash register** (`tools/build_register.py`; body from Meshy, `art_src/register/`, 15 credits): past the lamp on the counter. Its twenty keys are a ten-key adding machine's and work real sums; the window shows the money
  in the till, or the sum, until it has been left three seconds or something is bought or sold. The drawer slides out and in,
  NS (no sale) and the crank ring it open; every sale rings it as before.
* **Closer look:** hold Z about the shop to zoom toward what the mouse is over (not while examining, nor at the bench).
* **Banker's lamp:** the green glass glows while it is on (`tools/make_lamp_glow.py`), and its switch now works in a real week.
* The other lights inside the shop are still off after the day's opening shot (left so on purpose).

# Closing time
The end-of-day page follows the owner's mockup (`art_src/closing/`): icons cut by `tools/make_closing_art.py`, the picture by
`tools/render_closing_night.gd`. The endings keep the plain page. The door and resume notices now widen with their words.

# Trade and cleaning
* From day 2 about six callers sell and three buy; a buyer with nothing to look at waits for the next seller.
* Townspeople who came to sell may be offered a piece they like (`TASTES` in scripts/main.gd). Their lines are placeholders.
* A layer of dirt, tarnish or rust down to 5% finishes itself.
* While appraising, "Try it" (or winding the key) shows whether a piece works and finds the faults that using it shows.

# After the first outside play-test
* The door shows only the buzzer, and a line for someone who has been in before.
* Dirt is only asked for on open surfaces; a layer finishes itself at 12%. The Clean bar counts what the tools can do; Repair has its own.
* V at the bench lights what is left and rings the place to mend.
* Callers and antiques are drawn once, out of sight, while the title is up; fitted marks are kept.
