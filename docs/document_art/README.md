# Document artwork

Source art for the Harlan letters and newspapers, from the pack `Worth_a_Fortune_Harlan_Final.zip` (30 November 2026), kept for
future documents. Godot ignores this folder; nothing in it is exported.

- `art/`: ornaments, papers and illustrations. For newspapers use `estate_vignette.png` and `antiques_vignette.png`.
- `older/`: the earlier cropped photographs, superseded by the vignettes.
- `document_text.json`: the wording drawn on each finished page (the same as `Story.POST`).

The nine finished pages the game shows are in `assets/ui/documents/` (1152 x 1248, transparent edges). The game draws no text over
them (`scripts/document_view.gd`). To change a page, replace its PNG with the same name and size.
