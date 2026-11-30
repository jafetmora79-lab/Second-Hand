# Artwork to supply

Drop each file into `art_src/frontier/art/` under the exact name, then run `python tools/frontier/buckle_textures.py`.
No code change is needed.

**Format for all of them:** PNG with a **transparent** background. The pipeline reads the alpha channel as the shape and the
grey value as relief shading (mid grey = flat, lighter = raised, darker = recessed), then paints it in each variant's metal.
So: **greyscale only**, no colour, no frame, no background plate, no cast shadow, no lettering.

## 1. `eagle.png` (needed: Silver Eagle belt buckle)

- Size 1024 × 640 (16:10). The eagle fills the canvas to within about 20 px.
- Goes in the middle of the face: a 204 × 128 px slot of the 384 × 296 face texture, centred at (192, 145).
  Turquoise stones sit left and right of it, a star above, scrolls in the corners.
- Design: American eagle, wings spread wide and slightly raised, head turned to one side, talons on a short branch.
  Bold shapes that still read at about 200 px wide.
- Prompt to paste into an image generator:
  > Greyscale relief artwork of an eagle with outspread wings for a 1900s western silver belt buckle, front view, head in
  > profile, talons gripping a short branch. Chunky hand-painted pixel-art style with visible square brush dabs, clear feather
  > rows, lighter raised areas and darker grooves. Isolated subject on a fully transparent background, no frame, no text,
  > no drop shadow. 16:10 landscape.

## 2. `horseshoe.png` (optional: Copper Horseshoe)

The horseshoe on the current render is drawn by the script (shaded, with a crease and nail holes). Supply this only if you
want a hand-painted one. Portrait, about 800 × 900, open end upward, same format as above.

## Likely needed later (not blocking this checkpoint)

| File | For | Size | Design |
|---|---|---|---|
| `elk.png` | Mountain Hunter flask | 1024 × 768 | standing bull elk or stag, side view |

Longhorn skull, horse, mountains, pines, stars and scrollwork are already available, cut from the painted Meshy models.
Cattle brands, initials and lettering will be made as part of the texture script.
