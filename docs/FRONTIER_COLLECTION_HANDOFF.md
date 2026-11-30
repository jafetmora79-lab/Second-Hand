# Frontier collection: handoff

Branch `art/frontier-collection`, cut from `5321309` (the committed tip of `feature/harlan-affair` /
`stage7-inspection`). **Not merged.** No shared script, scene or setting of the game is changed.
Buckle checkpoint commit: `e971038`.

## Status: visual approval checkpoint (belt buckle only)

| Part | State |
|---|---|
| Inspection of the 10 supplied files | done (below) |
| Belt buckle: corrected model, 5 variant textures | done, **awaiting approval**; Silver Eagle needs `eagle.png` (`docs/frontier/ART_REQUESTS.md`) |
| Revolver, canteen, badge, flask | not started |
| Item definitions, appraisal clues, dialogue, in-game integration | not started |

Renders: `docs/frontier/belt_buckle_face.png`, `belt_buckle_mat.png`, `belt_buckle_back.png` (rendered in Godot 4.3
Compatibility, same camera and light for all six).

## Assets

- `assets/frontier/belt_buckle/belt_buckle.glb`: one shared mesh, 2,571 triangles (was 5,203), no embedded images.
- `assets/frontier/belt_buckle/<variant>_{body,face,back}.png` (512², 384×296, 384×296) and `turquoise.png`.
- Variant ids: `silver_eagle`, `brass_longhorn`, `rodeo_champion`, `copper_horseshoe`, `tourist_replica`.
- `scripts/frontier/frontier_skins.gd`: `FrontierSkins.apply(model, "belt_buckle", variant)`.
- Sources: `art_src/frontier/meshy/` (untouched originals, painted and unpainted), `art_src/frontier/blend/`,
  `art_src/frontier/art/`. `art_src` has a `.gdignore`, so none of it is imported or exported.

Rebuild: `blender -b --factory-startup -P tools/frontier/render_art_sources.py`, `python tools/frontier/extract_art.py`,
`blender -b --factory-startup -P tools/frontier/build_buckle.py`, `python tools/frontier/buckle_textures.py` (Pillow,
numpy, scipy; Georgia fonts from Windows). Renders: `godot --path . --resolution 640x520 -s tests/frontier_sheet.gd`, then
`python tools/frontier/compose_sheet.py`.

## Buckle corrections

- Front decoration was baked into the geometry as a lumpy relief: replaced by a clean plate inside the Meshy rim, with its
  own planar UVs so the artwork is interchangeable.
- The back carried a mirrored copy of the front picture: now a plain plate with a maker's stamp per variant.
- Added a hook stud on the back (there was a belt loop but nothing to hook the other end on).
- Small holes and the open ends of the loop arms capped (one stray open edge remains, not visible).
- Lies flat, face up (+Y), picture upright for the inspection camera. The back is on the "bottom" side for clue placement.

## Inspection of the other four (to be corrected in the next stage)

All painted/unpainted pairs share shape and are about 4,700–5,300 triangles with one 2048² texture.

| Model | Found |
|---|---|
| Revolver | coherent; a few small open edges |
| Canteen | opening in the underside of the painted model; small open edges |
| Sheriff's badge | "SHERIFF" and scrolls are modelled into the front (must be flattened for other lettering); two odd cylinder posts on the back instead of a pin |
| Flask | longhorn relief modelled on **both** faces (flatten for the other artwork); many open edges (545) |

## Not verified

- The buckle has not been run through the game's inspection, loupe, restoration or shelf code: it is not registered as an
  item yet. No web build.

Merging this branch as it stands adds about 2.5 MB of unused textures to the web download until the items are integrated.

## For integration (will be completed with the item definitions)

`Models.build` loads `res://assets/items/<kind>.glb`; the collection lives under `assets/frontier/` so integration needs a
path lookup and a call to `FrontierSkins.apply` after the model is instanced.
