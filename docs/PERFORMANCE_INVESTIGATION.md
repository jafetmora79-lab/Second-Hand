# Worth a Fortune startup investigation

Source commit `49272fde4c5ac3db1e63e494986573e044e00f80` on `perf/tiered-web`. Of 20 remote branches this was the newest complete gameplay source and included the safe-warmup and gameplay-polish lines. The later gh-pages tip was an export with a documented rollback of the tiered loader. The supplied build uses the ordinary single-pack Web preset. All work is on `perf/startup-architecture`.

## Results

Godot 4.3 stable, GL Compatibility, Linux x86-64, two CPU equivalents, 640×360 window, desktop Mesa llvmpipe and Chromium 156 SwiftShader. These are individual wall-clock samples on a shared software-rendered machine. First and repeat launches used imported assets. OS file cache was not flushed. Hardware GPU, mobile and remote hosting were not measured.

| Observation | Source | Experimental |
|---|---:|---:|
| Desktop first uncovered, rendered menu | 54.72 s | 5.62 s |
| Desktop repeat, same profile | 78.56 s | 4.10 s |
| Desktop static memory at menu | 110.6 MiB | 25.2 MiB |
| Browser navigation to clickable menu, fresh localhost session | Exceeded 240 s in contended run | 4.42 s |
| Browser repeat launch | Unmeasured | 2.46 s |
| New Game click to intro, desktop interaction run | 0.03 s | 18.10 s |
| Same run, engine start to menu | 83.89 s | 4.00 s |
| Return from game to title | 77.98 s | 0.40 s |
| Continue click to open shop | 20.66 s | 40.92 s |
| First scheduled caller dispatch to door after Continue | 51.46 s | 35.15 s |
| Dispatch to item on mat after Continue | 65.80 s | 50.50 s |
| Mean / worst frame, door admission to item | 420 / 901 ms | 451 / 755 ms |
| Inspect action through next desktop frame | 234 ms | 330 ms |
| Walk to workbench, targeted headless test | 1.00 s | 1.00 s |
| Web PCK | 43,026,864 bytes | 43,102,944 bytes |
| Web WASM | 35,376,909 bytes | 35,376,909 bytes |

The five-second target held in one fresh browser run. Under heavier contention the experimental browser took 11.08 s fresh and 7.64 s on repeat. First and repeat transferred the payload in these samples. In the 4.42 s run, WASM transferred from 0.55 to 1.43 s, PCK from 0.55 to 1.90 s, and Godot reported title readiness 2.17 s after its clock started. These clocks overlap. Browser Settings accepted a click and Escape, then New Game took 11.02 s from click to tutorial assets ready. The desktop measurements show a substantial saving across launch and New Game together, although Continue costs more after clicking. The frame-time measurements do not establish smooth gameplay.

## What cost time

The original project had no autoload chain. Its entry scene built the shop, feed, HUD, sound, bench, touch controls and title camera before warm-up. A baseline desktop trace spent 813 ms in Shop.build, 19.89 s preparing 15 people and 32.32 s preparing 34 antiques. Antique first-draw frame waits alone totalled 29.69 s. These waits include renderer, CPU and scheduling time. The measurements cannot isolate shader compilation alone. In a separate desktop first launch the scene resource load took 1.46 s, instantiation 2 ms and attachment including synchronous ready callbacks 2.20 s. The experimental equivalents were 185 ms, 1 ms and 502 ms.

The always-updating 64×64 preparation viewport shared the shop's 3D world. Switching the extra view off in an A/B sample reduced reported draw calls from 1,102 to 502 and primitives from 1,284,536 to 1,057,253. Reported texture memory was 73.3 versus 72.7 MiB. Frame durations in that sample were noisy. A stationary inspection counted 1,069 mesh instances, 106 distinct material resources across 1,073 surface uses, nine transparent uses, 14 lights, zero shadow-enabled lights and zero CollisionShape3D nodes at that point. Item colliders are created separately. Glass, shadows, scenery, camera visibility and gameplay resolution were preserved.

The resource audit found 86 GLBs and 318 PNGs in the imported checkout. The largest scanned mesh file was adventurer at 30,354 triangles with one material. Trapper had 20,222 with one material. Several source atlases were 2,048 square. Eighty image-byte duplicate groups included embedded GLB images and their extracted PNGs. That does not establish duplicate exported texture cost. No identical geometry groups across separate files were found by the buffer/accessor comparison. The export already excludes source art, unused kit, legacy models and test assets. Scratch 512-square samples reduced the widow face PNG from 637,112 to 219,405 bytes and the carriage-clock atlas from 3,824,231 to 307,379 bytes. Existing import limits already reduce some textures. Those trials were kept out of the build to preserve face and clue detail.

## Changes and rollback

Use git revert on the experimental branch. For multiple dependent changes work newest first.

| Commit | Effect of reverting |
|---|---|
| a294852 | Removes the standalone test ZIP |
| 1d40773 | Removes the transition and cursor guards |
| 741a860 | Restores broader New Game warm-up and the previous admission scheduling |
| 845c050 | Restores lossless title background import |
| 4dfdc49 | Restores the second draw of each forced variant |
| 98fdc5c | Restores the previous HTML progress animation and readiness fallback |
| be2b92c | Restores continuous preparation viewport rendering and the covered camera pass |
| b9016ff | Restores the original gameplay scene as the project menu entry |

The independent title uses the existing menu, font, title music, settings, read-only week reader and static shop artwork. The original save path and encoding are retained. New Game prepares the tutorial caller and music box. Desktop lookahead uses the next three scheduled callers, up to six retained resource paths and one outstanding read. Speculative work pauses at the bench, during interactions and on slow frames. Single-threaded web avoids speculative synchronous reads during play. Actual antiques are rolled at the original admission point and their clue construction is spread across walking frames. Individual engine calls still have variable cost. Continue keeps the broader warm-up for arbitrary saved inventory. The single-pack build adds no streaming dependency. Gameplay randomness and scheduler selection logic were preserved.

## Verification and local testing

Smoke, Harlan, tutorial, workshop, progression and save suites passed. The interactive title harness exercised New Game, return, Continue, arrival and inspection. The menus suite failed its inspection-hint visibility assertion and the story validator rejected five tactic_mechanism dialogue entries on both revisions. Godot also emitted teardown warnings on both. Testing ended at the owner's request. A standalone Linux export and warm browser baseline were not verified. Later callers, save coverage across every story state, browser memory and smooth hardware-GPU play remain unverified.

Extract `docs/builds/startup-architecture-web.zip` into a separate directory. Run `python3 -m http.server 8000 --bind 127.0.0.1` there and open `http://127.0.0.1:8000/index.html?perf`. Use a fresh browser profile for cold tests. The console distinguishes title readiness and tutorial asset preparation. The test ZIP SHA-256 is `c54a5ac10c2d813001a30a9cfc4909c3750555f77b4e232bd3e1df198d3c86ce`.

For desktop, import the branch with Godot 4.3 and launch the project. Run `godot --path . --resolution 640x360 -s tests/title_profile.gd` for menu milestones and `godot --path . --resolution 640x360 -s tests/shop_profile.gd` for scenery. Use an empty throwaway data directory for entry testing, e.g. `XDG_DATA_HOME="$(mktemp -d)" WAF_DISPOSABLE_PROFILE=1 godot --path . -s tests/title_entry.gd -- --perf`. To reproduce the baseline, copy the measurement scripts into a separate checkout of the source SHA. No stable release deployment is required.
