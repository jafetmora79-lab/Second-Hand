# Antique mechanical coherence (branch `polish/antique-mechanical-coherence`)

## What the game really shows

The catalog (`scripts/items.gd`) has twelve antiques, all drawn from `assets/items/*.glb`; the stand-in shapes in
`scripts/models.gd` are not used while those files exist. Spyglass, coffee grinder, kettle, barometer and carriage clock have
files in `assets/items/` but are not in the catalog and are left out of the web export, so they were not changed.

## Audit

Seen on the inspection mat and held up from six sides (`tests/catalog_shots.gd`). Moving parts: `scripts/living.gd` (hinges,
spinning parts, the watch's chain) and `scripts/mechanism.gd` (repairs).

| Antique | Moving or repairable parts | Defects found | Done |
|---|---|---|---|
| Music box | lid, key, cylinder; click screw, comb | crooked lid that missed the opening, two latches, loose hinge fittings, skewed walls, sheets across the inside, comb damage drawn on the cylinder | rebuilt |
| Pocket watch | cover, back, movement, chain | shards left beside the shut cover, flat grey disc for a back, chain one stiff piece, hands painted on | rebuilt |
| Compass | lid, hinge pin, needle | none structural | resting height |
| Lantern | glass, wick, wheel, filler cap | none structural | resting height |
| Folding camera | front on rails, shutter lever, shutter | none structural (the bellows already follow the front); no folding shut | resting height |
| Snow globe | snow, felt, stopper | none structural | resting height |
| Tin toy car | key, four wheels, base plate, spring | stands very slightly askew, as modelled | resting height |
| Candlestick telephone | earpiece, cord, mouthpiece, hook | none structural | resting height |
| Cast-iron dog bank | coin slot | none structural | resting height |
| Carved bear | surface | none structural | resting height |
| Duck decoy | glass eyes | none structural | resting height |
| Stoneware jug | cork, neck | none structural | resting height |

All antiques: they hung about 10 cm above the velvet mat. Each now rests on it by its real underside, and on shelves too
(`tests/rest_check.gd`).

"None structural" means none seen in those views; repairs were photographed step by step again only for the music box,
the watch and the camera, and the others are covered by `tests/repairs.gd`.

## Music box (`tools/build_music_box.py`)

Hollow body with walls, floor and lid panel of one thickness; a lid the body's size on two brass hinges, opening 105 degrees
about the hinge axis; a mortise lock (keyhole in the front, a slot in the rim, a keeper under the lid); bedplate on posts,
pinned cylinder and gear, comb, pinion, governor fly, and a key whose shaft runs through the side wall. Textures are cut from
the old model's atlas. It lies open on the mat, as before, so the comb can be examined at once.

## Pocket watch (`tools/build_pocket_watch.py`, `scripts/watch_chain.gd`)

Turned case, crystal, drawn dial, three hands, winding crown, bow, domed hunter cover on a hinge, and the engraved back that
the bench hinges open. The seconds hand catches and stalls until the watch is serviced, then beats evenly. The chain is 28
links simulated at a fixed 90 steps a second (position-based), drawn in one batch: it hangs from the bow, lags when the watch
is turned, keeps out of the case, rests on the mat, shelf or bench, brightens as the watch is cleaned, and sleeps when still
(`tests/chain_shots.gd`).

## Clues

Positions in `items.gd` moved for the new shapes (comb, inlay, tin movement, screws, crown, serial numbers). The crystal's
crack has a shaded edge so it shows over the pale dial. Prices, versions and repair steps are unchanged.

## Restoration

Cleaning was already progressive (per spot, where the tool touches), and the repair steps already move their parts. Added:
the watch's crown turns when wound, and its hands and chain show its state.

## Known limitations

- Turning and tapping work by touch; there is no pinch to zoom (zoom is the mouse wheel only).
- Not tried on a real phone. Frame rate was read only in headless desktop Chrome.
- The chain does not collide with the open cover or with itself, and can hang across the case back, over the hallmark.
- The open cover and the compass lid look very bright facing the banker's lamp.
- The music box's old files (`music_box.glb`) are still in the project, unused by the web export.

## Checks

Headless: smoke, layout, clue_reach, repairs, bench, save, progression, windup, turning, interrupt, story, sound_check,
rest_check. Windowed: catalog_shots, lid_shots, chain_shots, variant_clues, mech_shots. Screenshots go to `tools/shots/`.
