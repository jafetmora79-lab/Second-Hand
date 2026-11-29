# Shop expansion

Work on branch `shop-expansion` (from `restoration-bench`), in the brief's order. This file records what is built and why.

| Stage | State |
|---|---|
| 1. The interruption softlock | built |
| 2. Caller scheduling | built |
| 3. Opening hours and after hours | built |
| 4. Secured expansion to the right | built, not yet play-tested |
| 5. Workstation moved there | built, not yet play-tested |
| 6. Restoration unlocks | not started |
| 7. Television | not started |
| 8. Front wall | not started |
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

## The wider shop and the barrier (`scripts/shop.gd`)

- The right wall stands `EXT` (1.75 m) further out: floor, ceiling, roof boards, walls, backing, beams, string lights, a light of its
  own, and outside the roof and gable. The right shelving unit, barrel, axe and side lantern moved with the wall. Shelf places are not
  saved (stock is seated afresh on load), so old saves need nothing.
- `BARRIER_Z`: from each end of the counter to the side wall, panelled cupboards with a brass-framed glass screen to 1.7 m; a barred,
  padlocked staff gate on the left run. The shelving units on the customers' side have locked glass doors.
- Nothing in the game moves by physics, so the barrier has no collision bodies; callers walk fixed routes that stay on their side
  (nearest point z -1.45, barrier at -0.45).
- Known, left for stage 8: columns of log ends where wall pieces meet (front wall, and the same on the wall behind you).

## The workstation

Against the right wall: plank top on square legs, three drawers and a cupboard, green mat, parts tray, jointed enamel work lamp with a
soft fill light, tool board and jars. Its places are all in `scripts/shop.gd` (`WORK_BENCH`, `WORK_EYE`, `WORK_SPOT`,
`WORK_TOOL_ROLL`, `WORK_TRAY`, `WORK_LAMP_BASE`, `WORK_LAMP_HEAD`); change them there. The piece, tools and camera keep their old
positions relative to each other.

Turn to the right and the view steps over to it (above the counter's arm); turn back and it returns. The view won't go there once a
caller is on the way in or at the counter. The look-around reaches a little further right (1.6 rad). The parts tray is dressing:
removed screws behave as before.

## Saves

New key `suspended`: the shelf index of the set-aside job (absent or -1 in older saves).

## Tests

- `tests/interrupt.gd`: a ring at ten moments of a job, the door through to leaving and resuming, giving up, a robber, save and load,
  the timing ranges, the three kinds of hours.
- `tests/visit_shots.gd` (windowed): screenshots to `tools/shots/visit_*.png`.
- `tests/workshop_shots.gd` (windowed): the walk to the bench and pieces on it, `tools/shots/work_*.png`.
- `tests/expansion_shots.gd` (windowed): the wider shop from inside, above and the lane, `tools/shots/exp_*.png`.
