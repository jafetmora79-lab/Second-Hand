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

## Controls
| Where | Control | Does |
|---|---|---|
| Shop | left-drag on scenery / WASD, arrows | look around (screen-edge panning removed) |
| Shop | C / Q / E | porch monitor / counter / workbench |
| Inspection | left-drag; right-click; Z; V; wheel | turn; moving part; glass; Expert Insight; nearer |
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
