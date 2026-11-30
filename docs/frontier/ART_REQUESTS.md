# Artwork to supply

Drop each file into `art_src/frontier/art/` under the exact name, then run the texture script named below. No code change is needed.

**Format:** PNG with a **transparent** background. The alpha channel is read as the shape and the grey value as relief shading
(mid grey = flat, lighter = raised, darker = recessed), then painted in the variant's own material. So: **greyscale only**,
no colour, no frame, no background plate, no cast shadow, no lettering.

## 1. `eagle.png` (needed: Silver Eagle belt buckle)

Then run `python tools/frontier/buckle_textures.py`.

- Size 1024 × 640 (16:10), the eagle filling the canvas to within about 20 px.
- Goes in the middle of the face: a 204 × 128 px slot of the 384 × 296 face texture, centred at (192, 145). Turquoise stones
  sit left and right, a star above, scrolls in the corners.
- Prompt:
  > Greyscale relief artwork of an eagle with outspread wings for a 1900s western silver belt buckle, front view, head in
  > profile, talons gripping a short branch. Chunky hand-painted pixel-art style with visible square brush dabs, clear feather
  > rows, lighter raised areas and darker grooves. Isolated subject on a fully transparent background, no frame, no text,
  > no drop shadow. 16:10 landscape.

## 2. `elk.png` (wanted: Mountain Hunter flask)

Then run `python tools/frontier/frontier_textures.py flask`. Until it exists the flask shows mountains and pines.

- Size 1024 × 768 (4:3). Goes on the front of the leather wrap, centred, about 0.40 of the model's 0.82 width, above a line
  of mountains.
- Prompt:
  > Greyscale relief artwork of a standing bull elk with large antlers, side view, for tooled leather on a 1930s hunting
  > flask. Chunky hand-painted pixel-art style with visible square brush dabs, lighter raised areas and darker grooves.
  > Isolated subject on a fully transparent background, no ground, no frame, no text, no drop shadow. 4:3 landscape.

## 3. `horseshoe.png` (optional: Copper Horseshoe buckle)

The horseshoe is drawn by the script (shaded, with a crease and nail holes). Supply this only for a hand-painted one:
portrait, about 800 × 900, open end upward. Then run `python tools/frontier/buckle_textures.py`.
