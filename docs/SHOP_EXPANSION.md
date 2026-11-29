# Shop expansion

Work on branch `shop-expansion` (from `restoration-bench`), in the brief's order. This file records what is built and why.

| Stage | State |
|---|---|
| 1. The interruption softlock | built |
| 2. Caller scheduling | built |
| 3. Opening hours and after hours | built |
| 4. Secured expansion to the right | built, not yet play-tested |
| 5. Workstation moved there | built, not yet play-tested |
| 5.5. Architecture, camera and workstation polish | approved |
| 5.6. Workstation and glass visuals | built, waiting for approval |
| 6. Restoration unlocks | replaced by equipment orders, not yet play-tested |
| 7. Television | done in 5.5 |
| 8. Front wall | done in 5.5 |
| 9. Economy balance | not started |
| 10. Full regression, web and Windows builds | not started |

## The softlock: cause

A caller rang during a job, you let them in, their words played, and no buttons ever came.

`_bench_offer` (the bench's "bring a piece down" choices) ran in any state, including while a caller was walking in. If the view was
toward the bench as they walked (the mouse left over "Let them in", at the right edge, drifts the view right), it showed the bench's
choices then. When the caller reached the counter and their buttons came up, the next frame it saw "bench choices shown, but the bench
isn't free" and called `ui.hide_actions()`, which removed whatever was on screen: the caller's buttons. Nothing brought them back.

Fix: the on-screen choices have an owner (`ShopUi.actions_owner`: door, robbery, seller, buyer, present, restore, bench). The bench
shows its choices only when the bench is free and nothing else owns the choices, and takes down only its own. Delayed replies are
tied to the visit they belong to (`main.gd _later`), so one visit's timer can't act on the next.

## A ring during a job

The bell doesn't move you. The stroke in progress stops, what's been cleaned is kept, and a notice shows with the seconds they'll
wait. Check the monitor when ready (C, the notice, or just look at it): the job is set aside exactly as it stands (open covers stay
open), the bench's controls go, and the door's buttons come up. Once they've gone, "Resume the ..." takes the job up again. The
set-aside job is saved.

## Timing (`scripts/visits.gd`, `PACE`, seconds)

| Setting | Value | Meaning |
|---|---|---|
| `first` | 10-15 | opening to the first ring |
| `gap` | 45-75 | one caller gone to the next ring |
| `quiet` | 90-120 | an occasional longer gap |
| `quiet_chance` | 0.15 | how often |
| `wait` | 45-60 | how long a caller waits on the step |
| `resume` | 40 | least time to the next ring after taking a job back up |
| `tutorial` | 4 | the guided first caller |

There is one countdown, running only while nobody is being seen to, so callers never stack. These are the brief's figures. **They
have not been checked against how long a person takes over a restoration**; that needs a play session.

## Hours

- **Open**: callers come as scheduled.
- **Closed a while**: the countdown still runs; whoever would have come finds the door shut and is gone for the day. The guided first
  caller and a rent day's buyers come back later instead. Turning the sign on a waiting caller sends them away.
- **Closed for the day**: nobody else comes. Work as long as you like, then **Finish the day**. When the day's last caller has gone,
  the shop closes itself the same way: the day no longer ends on its own. Rent is charged at the day's end, as before.

Closing for the day drops the callers still due that day.

## The building (`scripts/shop.gd`, `scripts/log_wall.gd`)

7.75 x 5 m inside the wall middles (x -3.0..4.75, z -4.0..1.0), unchanged by 5.5.

- **Walls** are built whole by `LogWall`: unbroken log courses 0.268 m apart over a dark core, wall faces 0.1 m either side of the
  middle, logs crossing 0.27 m past the corners outside. Plank wainscot on the side and rear walls. A stone footing runs round the
  outside. The two posts that hid joints in the front wall are gone; corner posts stay (a slim one behind the bench).
- **Openings** are single constants used for the hole, the frame and the glass: `DOOR_OPENING` (x -2.66..-1.74, to 2.38 m),
  `FRONT_WINDOW` (x 0.4..2.6, y 0.87..2.23; it moved 0.1 m right), `SIDE_WINDOW` (right wall, z -0.12..0.64, y 1.64..2.16,
  glazing bar and iron bars outside).
- **Shelving**: the left unit is where it was; the second moved to the front wall right of the window (`SHELF_FRONT`, 2.1 m tall),
  in view from the till, with locked glass doors and its own light. 24 shelf places as before; they aren't saved.
- **Ceiling**: beams have a bracket and brace at each end.

## Security and the passage

- The counter's **right arm is cut off at z 0.05** (`ARM_CUT`; the imported shell by `tools/strip_counter.py`, the cabinetry behind it
  in `_u_cabinetry`), leaving 0.85 m between it and the wall behind you. A cash register stands on what is left of it.
- The security line is unchanged: cupboards with brass-framed glass from each end of the counter to the side walls, the staff gate on
  the left run.
- Nothing moves by physics, so there are no collision bodies (nothing to disturb the inspection rays). `tests/layout.gd` checks the
  distances instead: callers come no nearer than z -1.45 (the line is at -0.45); the walk to the bench keeps 0.42 m from everything.

## The workstation and getting to it

Against the right wall, top x 3.78..4.63, z -0.33..0.86 (0.85 x 1.19 m): drawers and cupboard, green mat, parts tray, jointed work
lamp with a soft fill light, tool board under the high window, jars either side. It could not be made longer: the security line is at
one end and the wall behind you at the other. Places: `WORK_BENCH`, `WORK_EYE`, `WORK_SPOT`, `WORK_TOOL_ROLL`, `WORK_TRAY`,
`WORK_LAMP_BASE`, `WORK_LAMP_HEAD`, and the walk `STATION_PATH`.

- Looking right moves you nowhere. It offers **Work at the bench (E)**; **Q** (or the button) takes you back, putting down any job.
- The walk takes 1.4 s at eye height, out through the gap: (0, 0.35) - (0.62, 0.47) - (1.62, 0.47) - (3.06, 0.35).
- At the bench the edges of the screen still turn your head (to 0.9 rad either side).
- A ring leaves you there until you check the door (C); answering walks you back to the monitor.

## The television (`scripts/crt_set.gd`)

The ragged screen baked into the model is cut out when it loads; a stepped bezel, a dark tube and a domed 4:3 glass are built into
the opening. Same camera feed and shader, with a moment of snow as it comes on.

## Visuals (5.6)

- **Tools**: six GLBs in `assets/handtools/` with one 128 px atlas, all made by `tools/make_workshop_tools.py`
  (`blender -b -P tools/make_workshop_tools.py`, then reimport). 240-560 triangles each. Origin at the working tip, +Y up the handle;
  the part names are the ones `scripts/bench_tools.gd` animates. The tweezers' arms pivot at the back and close when pressed.
- **Surfaces** (`scripts/finish.gd`): aged brass, bevelled blocks, bench scratches and stains, the stitched mat, painted metal, the
  tool board. **Glass** is one sheet per pane (`shaders/pane.gdshader`); the counter's own rails are toned in `glass_case.gdshader`.

## Restoration equipment (`scripts/craft.gd`)

Bought from the catalogue at the workbench ("Restoration Supplies", Mountain County Hardware & Supply Co.), paid at once, delivered at
the start of a later day. Prices, days and prerequisites are in `Craft.KITS`.

| Kit | Price | Days | Needs | Brings |
|---|---|---|---|---|
| Basic Cleaning | $45 | 1 | | soft brush, cloth |
| Mechanical Repair | $85 | 2 | cleaning delivered | screwdriver, precision oiler, repair supplies |
| Advanced Restoration | $150 | 2 | mechanical delivered | tweezers, rust brush |
| Precision Restoration | $250 | 3 | advanced delivered | watch and camera works, a collector's commission |

The bench, roll, board and tray show only what has arrived; a parcel sits on the bench that day. A new tool shows a short instruction
on the bench's guide until it has been used. Old Amos's lessons and the practice bear are gone.

**Balance** (calculated, not played): average value added to a genuine piece, less materials, with the kits up to: cleaning +$39,
mechanical +$38, advanced +$64, precision +$79. No repair can be finished with the screwdriver but without the advanced kit's tools, so
the mechanical kit alone adds nothing. Restoration value comes from the piece's state, so redoing work pays nothing.

## Outdoors

`scripts/outside.gd`: behind the shop only, for the shots from the lane, more of the Meshy pine, and on the open left side two pines
and a nearer mountain. Each pan in or out casts one kind of visitor beside the shop at random (`cast_pan`): one or two deer,
one or two rabbits, or a raven, walking their patch (`scripts/wanderer.gd`). The raven flies with its own wings and tucked legs
(`scripts/raven_flight.gd`), also when it passes the window. The loading screen picture is taken with one deer.

## Saves

New key `suspended`: the shelf index of the set-aside job (absent or -1 in older saves).

New key `craft`: kits delivered, orders on their way, money spent, tools tried. A save from the lessons gets the kits of its level;
one from before them keeps every tool it had and may work on watches and cameras. Nobody pays again.

## Download size

The web download is about 38 MB compressed (the pack 30 MB, the engine 8 MB), from about 84 MB. The target is under 50 MB.

- 3D art textures of 512 px and up import as lossy (0.9 for items, 0.85 elsewhere); textures outside `assets/items` are capped at 1024 px.
- Models import without shadow meshes or tangents (none has a normal map); only outdoor models keep generated LODs.
- Unused kit and shop pieces are left out by `exclude_filter` in `export_presets.cfg`. Remove a piece from that list before using it.
- New art should follow the same import settings. `tests/size_shots.gd` (windowed, `-- before` / `-- after`) gives views to compare.

## Tests

- `tests/interrupt.gd`: a ring at ten moments of a job, the door through to leaving and resuming, giving up, a robber, save and load,
  the timing ranges, the three kinds of hours.
- `tests/visit_shots.gd` (windowed): screenshots to `tools/shots/visit_*.png`.
- `tests/progression.gd`: ordering, deliveries, the bench's contents, precision work, new and older saves.
- `tests/supplies_shots.gd` (windowed): the catalogue, orders and the bench filling up, `tools/shots/supply_*.png`.
- `tests/layout.gd`: the walk, the passage, the security line, furniture and shelf places, E and Q.
- `tests/polish_shots.gd` (windowed): the views asked for in 5.5, `tools/shots/p_*.png`.
- `tests/visual_shots.gd` (windowed): cabinet glass, workstation, tools and tools at work, `tools/shots/v_*.png`.
- `tests/workshop_shots.gd` (windowed): the walk to the bench and pieces on it, `tools/shots/work_*.png`.
- `tests/expansion_shots.gd` (windowed): the wider shop from inside, above and the lane, `tools/shots/exp_*.png`.
