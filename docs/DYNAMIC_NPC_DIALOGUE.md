# Worth a Fortune: dynamic NPC dialogue and the living town

How the callers talk, remember and change over the winter. This doc describes the system as built. It is for anyone adding lines or callers.

## The cast

These are the existing characters and models. No new characters were added.

| id | who | role | story over the winter |
|---|---|---|---|
| `trapper` | Old Amos | seller | Clearing his late brother Ned's cabin. Week 2: mending the roof (`roof`), then clearing the shed (`shed`). Week 3: he either `recommends` the shop (fair deals, no lowballs: his pieces are always genuine from then on) or keeps it `cool`. |
| `collector` | Miss Vale | seller | Week 1: the Harlan estate sale. Then doubts about the estate pieces (`doubts`). Once copies are exposed in town, she's worried someone is passing them (`worried`). Week 3: a `contact` who passes you leads, if you once showed her a copy honestly and she trusts you. Otherwise a `rival`. |
| `widow` | Mrs. Holt | seller | Memories of Edwin. Week 2: the house is cold and coal is dear (`cold`). When the Lindgrens move, her daughter wants her to move too (`moving`). Week 3: she leaves either grateful (`thanks`) or regretful (`regret`), depending on how you haggled over Edwin's things. |
| `kid` | Toby | seller | Saving for a $90 sled. Week 2: a rival trader, Tommy Briggs (`tommy`). He learns maker's marks if he watches you find one on his piece (`taught_marks`). He gets the `sled` once the shop has paid him $90. Week 3: either a real `find` (because he checked the mark) or `fooled` by Tommy. |
| `drifter` | the stranger | seller (sometimes the robber) | Guarded at first. When the pass closes he is `stranded`, then hunting for work (`job_hunt`). Week 3: either `employed` at the lodge, which means no more robberies, and he tells you his name is Cal; or `desperate`, which makes a robbery more likely. |
| `collector_b` | Mr. Pell | buyer | His catalogue of the valley. He places standing orders (a pocket watch, then a compass or a camera commission) and pays over the odds when you fill them. Week 3: a `patron` who speaks for the shop. If you ever show him a copy he becomes `wary`: he checks everything and pays a little less. |
| `decorator` | Jo, from the lodge | buyer | Furnishing the lodge before the season, then news from the guests once it opens. A special request for the winter festival display (a carved bear, then a decoy duck). Week 3: she either `recommends` you to her guests, or is `burned` if a copy you sold her is spotted by a guest two days later. |
| `robber` | the man in the balaclava | robber | He remembers the shop: the alarm (`alarm`) and whether you paid last time (`paid`). Event-aware threats. The town counts `robberies`, and others talk about it. |

## Files

- `data/dialogue/<id>.json`: every line, as `{id, cat, text, when, player, do, priority, repeat, cooldown, anim}`, plus the caller's `tactics` and `style`.
  - These files are generated. Edit `tools/dialogue/<id>.py` instead (written with `Book.L(...)`).
  - Then run `python tools/dialogue/build_all.py`.
- `scripts/dialogue/dialogue_manager.gd`: chooses the line for a moment.
  - The header documents every condition and effect.
- `scripts/dialogue/npc_memory.gd`: each caller's record.
  - Story stage, flags, heard lines, how the last visit ended, buyer orders.
  - Also how they feel about the shop, in words.
- `scripts/dialogue/town_events.gd`: the town's calendar and weather.
  - Both are fixed by the game seed and shared by everyone.
- `scripts/main.gd`: the moments where lines are said, story effects on the game, rent, and saving.
  - Its "what people say" section holds `_ctx`, `_line`, `_try_line`, `_apply`, the requests and `_story_tick`.
- `scripts/shop_ui.gd`: the speech box, the choices strip and the tactic buttons.
  - Speech box: pages, typewriter, Space, Enter or a click to finish or turn the page.
  - Choices strip: up to 3 numbered choices, keys 1 to 3, apart from the deal buttons.
  - Tactic buttons: in the haggle card and with a buyer's offer.

## How a line is chosen

For a caller and a moment, the manager considers the caller's lines in that category whose conditions hold. Moments are categories such as `greet`, `counter`, `them`, `offer` and `demand`.

1. Story beats and lines that answer the last visit (higher `priority`) come first.
2. Lines the player has never heard beat ones they have.
3. A heard line comes back only if it is `repeat` and its `cooldown` in days is over. It is never the line said last time in that moment.
4. If everything that fits was heard lately, the line heard longest ago that still fits is used.
   - This only applies in moments the game needs a line for.
   - It is never a story beat, so the caller still speaks in their own voice.
5. Only if a caller has nothing at all, a plain fallback is used. The simulation fails if that ever happens.

The dice are the dialogue's own, seeded from game seed, day, caller, moment and turn. A run is reproducible, and the shop's economy dice are never touched.

The conditions are: visits, day, week, trust, story stage, flags, today's events, events that have happened, weather, the piece's category and kind, clues found on it, how the last visit went, relationship, any record field, the town's tallies, patience, the price, a buyer's order in stock, and someone else's record.

## Stories

- Story stages only move forward (`NpcMemory.advance`), and flags are set once.
- Beats are gated by week or day and by what has happened. For example, Mrs. Holt's moving beat waits for the Lindgrens' move.
- Endings depend on how you treated the caller (fair deals, lowballs, trust) and on shared town state.
  - Miss Vale's worry needs a copy exposed somewhere in town.
  - The stranger's job and Jo's hiring line refer to the same flag.
- Characters mention each other only once they have met the shop (`others`). For example, Mrs. Holt mentions Amos's firewood only once his story has reached the roof.

## Talking and haggling

- **Choices:** up to three, shown under the seller's greeting or a buyer's visit. Each is asked once a visit.
  - One about them, one about the piece, one about the price.
  - They are never required: the deal buttons are always there.
  - Answers can move trust, set story flags or write a note in the ledger.
- **Seller arguments**, each once an encounter:
  - Point out the damage: only after you have found damage.
  - Ask its history.
  - "I need room for a profit."
  - Each caller reacts in their own way (their JSON `tactics`: `cut`, `trust`, `patience`). Miss Vale bristles at criticism of her pieces. Mrs. Holt loves being asked about Edwin. The stranger hates questions. A seller never goes below their floor.
- **Buyer arguments**, each once a piece:
  - Show the maker's mark: only if you found it on that piece.
  - Tell where it came from.
  - "Someone else is interested." This is risky: it costs patience and trust.

## The winter

- Rent is due every seventh day: $600, $750, then $900, and $900 every week after.
  - Failing any rent ends the game ("The Last Customer").
  - Day 21, the third rent, brings the town's verdict ("A Place in Town" or "Open for Business"), and the shop can stay open after it.
- The rent days bring both buyers, each willing to take several pieces.
- Town events, shifted a day or so by the seed:
  - the Harlan estate sale (days 3 to 5);
  - the lodge getting ready (8 to 14), then open (15 on);
  - the big storm (about 9 to 11), which closes the pass for three days more, with a power cut the day after;
  - a cabin broken into up the north road;
  - the Lindgrens moving (13 to 16);
  - the old mine reopening (16 on);
  - the winter festival (18 to 20);
  - "fake rumours", once two copies have been exposed in town.
- Events change the day:
  - the storm keeps a seller at home;
  - a closed pass makes a robbery likelier, and the stranger more desperate;
  - the festival's first day brings Jo to buy for the display;
  - the open lodge sends Jo by more often, and she starts buying toys for its games room (before that, nobody collects toys).

## Saving

Save version 2. A version 1 save carries on:

- each record gets the new memory fields, empty, with its old ones kept;
- the town gets its new tallies;
- a week that got past day 7 counts the first rent as paid.

Heard lines, stages, flags, orders and the last visit are all in the save, so nothing restarts.

## Tests

- `tests/story.gd` covers:
  - data validation;
  - choices, tactics and floors;
  - confronting a copy;
  - story beats gated and forward-only;
  - Toby's sled, the stranger's job, and Pell's orders (filled, refused for copies, and expired);
  - the rent schedule, the calendar and save migration;
  - pagination, and no fallbacks.
- `tests/sim_week.gd -- --days=21|30|60 --seeds=... --policies=cautious,average --quiet` plays whole winters with two bots that chat and argue. It checks:
  - the books every day, including rent;
  - no fallback lines;
  - no line said twice running;
  - and reports each caller's story stage and flags.
