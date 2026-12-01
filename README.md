# Worth a Fortune

*Antique Shop Simulator.* (Formerly Second Hand; the repository and the play link keep the old name.)

**Play it in your browser: https://jafetmora79-lab.github.io/Second-Hand/**

A small 3D game about an antique shop in the snowed-in mountain town of Pinecrest, winter 1956. Townsfolk and passers-by ring the bell;
you check them on the porch camera and let them in; you turn what they bring in your hands, hunt for the maker's marks, the damage and
the tells of a fake, try whether it works, and haggle. Clean and repair your stock at the workbench, sell it to the right buyer, and have
the rent ready every seventh day.

Made for the OpenGame Game Jam #1 (Simulation & management, Best use of Meshy AI). Godot 4.3, Compatibility renderer, single-threaded
web export. The web download is about 44 MB.

## Controls
| Where | Action | Keys |
|---|---|---|
| Shop | Look about | Drag with the left button, or WASD / arrows |
| Shop | Look closer | Hold **Z** over what you want to see |
| Shop | Porch camera / back to the counter | **C** / **Q** |
| Shop | Walk to the workbench | **E** |
| Shop | Lamps, cash register | Click them |
| Appraising | Turn the piece | Hold the left button and drag |
| Appraising | Work a lid, cover or key | Right-click it, or **E** |
| Appraising | Magnifying glass / Expert Insight | **Z** / **V** |
| Workbench | Choose a piece, pick up a tool | "Select an antique", then click the tool |
| Workbench | Clean | Hold the left button on the piece and rub |
| Workbench | Turn the piece | Hold the right button on it and drag |
| Workbench | Show where the dirt is | **V** (**H** turns that side to you) |
| Anywhere | Pause / ledger / music | **Esc** / **L** / **M** |

## How it was made
- Most models were made with Meshy from concept images; some pieces (among them the music box, the pocket watch and the cash register's
  moving keys and drawer) are rebuilt or modelled in Blender by the scripts in `tools/`.
- Sound and music are synthesised by the project's own scripts (`tools/make_audio.py`).
- Code: Godot 4.3 and GDScript.

## Run
- Desktop: open the project in Godot 4.3 and press Play.
- Web: `godot --headless --export-release "Web" build/web/index.html`, then `python tools/serve_web.py` and open http://localhost:8060.
- Publish: export as above, then push the contents of `build/web` (plus an empty `.nojekyll`) to the `gh-pages` branch.
- Tests: `bash tools/run_tests.sh <names>`, or `godot --headless --path . -s tests/<name>.gd` (for example `smoke`, `layout`, `bench`, `repairs`, `save`, `story`, `tutorial`,
  `workshop`, `till`, `offer`, `try_it`, `playnotes`, `endings`).

## Notes
- `docs/HANDOFF.md`: start here to work on the project
- `docs/DESIGN.md`: design and schedule
- `docs/POLISH_PASS.md`: the latest changes and what is still unverified
- `docs/JAM_SUBMISSION.md`: draft of the jam page
- `docs/SHOP_EXPANSION.md`, `docs/ANTIQUE_COHERENCE.md`: the wider shop, restoration, saves, and the antiques' moving parts
