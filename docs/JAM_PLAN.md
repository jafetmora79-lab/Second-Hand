# Worth a Fortune: rules check and plan to the deadline

Written 1 December 2026, checked against the official rules at https://opengame.io/rules and https://opengame.io/jam.
The rules page controls if the two disagree. Re-read both before submitting: the rules can change, and the version in force at
submission is the one that applies.

## The jam in one paragraph
OpenGame Game Jam #1. Entries close **18 December 2026, 11:59 pm Pacific** (server clock; an upload still running then is late).
Winners announced 30 December. One person per entry (no teams), up to two entries each. Desktop browser, mouse and keyboard, no
install, no sign-in. Judged by 29 judges on five equal criteria: **creativity and originality, depth, fun, performance, visual
fidelity**. Plays, likes and scores count for nothing. We enter **Simulation & management** (one genre; about 12% of entries) and the
**Best use of Meshy AI** sponsor track (judged on "3D models generated for the game"). Best Game Overall considers every entry. A game
can win one cash award plus sponsor prizes.

## Are we within the rules?

| Rule | Where we stand |
|---|---|
| Made during the jam (kickoff 17 Nov, 9 pm PT) | **Yes.** All 255 commits are dated 27 Nov to 1 Dec 2026; the first commit is new code with stand-in shapes. Keep the GitHub history public and untouched: it is our evidence if asked. |
| No pre-existing game, level, scene or game code | **Yes, with care.** Reused from Timberline: Meshy models (house kit, outdoor scenery, animals), its pixel snow texture and the VeilPixel font. Pre-jam *art, music, SFX and fonts* are allowed; levels/scenes built for another game are not. The shop and the outdoor view are assembled by this project's own code. In the jam description, don't call it "set in Timberline's world" or a follow-up to another game. |
| Individual entry | **Settled (1 Dec):** a solo entry by the owner, with Claude (code, font) and ChatGPT (images, prompts) credited. The page draft now says so. |
| Every asset yours or licensed | **Settled (1 Dec):** the VeilPixel font was made by Claude for the owner (ours); the Meshy models were made on the owner's paid Meshy plan (ours); ChatGPT images are the owner's under OpenAI's terms; sound and music are synthesised by our scripts. Meshy, Claude and ChatGPT are credited on the page. The owner is considering a new pixel font for this game (VeilPixel reads poorly at small sizes). |
| Desktop browser, mouse + keyboard, no install/sign-in | **Yes.** Phone support is extra and not judged. |
| Static files; index.html at root; < 25,000 files | **Yes**: 7 files, about 80 MB. |
| Godot settings: PWA off, extensions off, pck not encrypted | **Yes** (export_presets.cfg). Single-threaded, so no cross-origin isolation is needed. |
| No network needed; no ads, payments, crypto, tracking | **Yes.** The game makes no network calls. |
| Renders something within 30 s (hard rule) | **Yes.** The loading page draws immediately; the game's first frame comes after the download. |
| Fills and resizes at 1920x1080, 1366x768, 2560x1440, 3440x1440, 1024x640 | Title fills all of them (checked 3440x1440 and 1024x640). **At 1024x640 the in-game HUD text is very small** (fix below). In-game at 3440x1440 not yet checked. |
| Complete game, not a prototype | **Yes**: three weeks, rent, restoration, story, endings. Remove anything that reads as unfinished (see writing below). |
| Performance (warnings only): < 50 MB before first frame, < 10 s to playable, 45+ fps at 1080p, < 1.2 GB memory | About 52 MB transferred (just over). Time to playable is likely over 10 s on an ordinary connection (download, then about 7 s of warm-up behind the curtain). fps on an ordinary laptop not yet measured. These are warnings, but **Performance is one of the five judging criteria**. |

### What could get us disqualified (and the fix)
1. **Submitting as a team** → submit as one person (settled).
2. **An asset we can't show a right to** → settled; keep the credits on the page.
3. **Looking like a continuation of Timberline/The Veil** → describe it as its own game; the history proves it was made in the jam.
4. **Rewriting the git history** → never; the history is the proof the rules ask for.
5. **Missing the deadline or a failed upload** → deploy a preview through the OpenGame CLI early (by 10 Dec), fix what the automated review returns, final entry on 16 Dec.
6. **After winning**: the game must stay public for a year, and changes must be in good faith.

## How submission works (not GitHub Pages)
OpenGame hosts the game itself. The flow:
1. The owner signs in at opengame.io, claims a handle, opens "Get your prompt" (opengame.io/handle?next=/deploy).
2. Paste the prompt into Claude Code here. It exports, checks and uploads a **private preview** (Node 18.17+, `npm i -g @opengamehq/cli`).
3. Approve the sign-in and the deploy when asked (the owner's account and approvals).
4. Automated review playtests it; failures come back with notes. Then fill the details (genre: Simulation & management; sponsor
   track: Meshy AI; description) and enter.
5. Re-uploads are allowed until the close; the version live at the close is judged.

Also: the **Chroma Awards** accept jam entries until 7 January 2027 (submit.chromaawards.com, list OpenGame under Community Awards).
Categories include Interactive narrative, Puzzle & strategy, and a **Meshy Game of the Year** award. Free extra chances.

## What to improve, by what the judges score

**Fun: "the first minute and an hour later"** (judges play many entries; the first 3 minutes decide most of it)
- Time from opening the page to playing: trim the warm-up (warm only what the tutorial and day 1 need; warm the rest during day 1's
  quiet moments or at closing). Target under 10 s on a normal connection.
- Play the tutorial cold as a stranger would; cut any step that waits without saying why.
- Make sure the first sale or the first restoration lands a clear "this was worth it" moment (sound, cash, the till).

**Depth**: three weeks, rent, restoration, the Harlan story and endings are all there. Check that every ending is reachable and that
week 2 and 3 bring something new (new callers, pieces, the story turning).

**Performance**: measure on an ordinary laptop with integrated graphics in Chrome at 1920x1080 (target 45+ fps in the shop and at the
bench). No long frames after the curtain.

**Visual fidelity**: strong already. Keep the dim shop as is. Take the screenshots for the page from the live build.

**Creativity**: the appraisal of fakes, the porch camera and the real-sum cash register are the hooks; say so in the first line of
the description.

**Meshy track**: judged by Meshy's people. Show before/after: concept image → Meshy model → in the game, for 2 or 3 pieces (the cash
register, the music box with its moving lid, a customer). Say how the models were cut and rigged to move.

## Fixes found in this review (small, do first)
1. ~~Touchscreen laptops get the phone controls~~ **Done (1 Dec):** the touch layer now turns on only where the browser's main
   pointer is a finger (phones, tablets); a touchscreen laptop keeps the mouse and keyboard interface.
2. ~~Small desktop windows (1024x640)~~ **Done (1 Dec):** desktop windows under 700 px tall get the larger smallest text, on the
   desktop layout.
3. **Unfinished writing**: the owner's lines still to come (the "Offer something" lines, the two "Try it" results, Closing Time lines
   for day 2 onward). Anything in brackets or plainly temporary must be written or cut before 16 Dec.
4. **Jam page draft** (docs/JAM_SUBMISSION.md): replace "team's names" with credits; add the font and Meshy credits; the controls
   in the description, not only in the game.
5. Check in-game at 3440x1440 (ultrawide): HUD at the edges, nothing stretched.

## Testing and progression plan

| When | What |
|---|---|
| 1–3 Dec | Fix 5; decide on the new font. Owner: start the missing lines. |
| 3–9 Dec | **Full playthroughs** by a person: all three weeks, each ending, save and Continue mid-week, closing early, refusing callers, going broke. Note every stall, confusing moment and price that feels wrong (balance in `TASTES`, main.gd). Claude fixes as notes come in, each with screenshots. |
| 3–9 Dec | Browsers: Chrome, Edge, Firefox on Windows; Safari on a Mac if one is at hand. An ordinary laptop for fps. |
| by 10 Dec | **First upload to OpenGame as a private preview**; fix anything the automated review flags. |
| 10–13 Dec | Polish the first 5 minutes, trim the warm-up, the writing in, the jam page and screenshots, Meshy before/after pictures. |
| 14 Dec | Feature freeze. Only fixes from here. |
| 15 Dec | Last full playthrough on the uploaded build. |
| **16 Dec** | **Final entry.** 17–18 Dec are buffer only. |
| by 7 Jan | Chroma Awards cross-submission. |

## Sources
- Official rules: https://opengame.io/rules
- Jam page (prizes, criteria, judges, submission steps): https://opengame.io/jam
