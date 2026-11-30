extends RefCounted
class_name Expert
## Expert's Eye: what a practised eye would stop at, drawn only from the piece's own clues (Items). It points and wonders; it never
## says whether a piece is genuine, what it's worth or what to offer, and it never makes anything up. A mark gets the same words whether
## it is right or wrong. Finding the detail is still done by looking (or listening).
## Each point carries its "source" ("piece"), so observations about customers could later be listed beside them.

const LIMIT := 3                           ## points shown at once

## The words for a detail not yet read.
static func wonder(c: Dictionary) -> String:
	var id := String(c.get("id", ""))
	var part := String(c.get("part", ""))
	if id in Items.MARK_IDS:
		return "A maker's mark. I should compare it with the piece in the reference case."
	match part:
		"screws":
			return "These fixings. Are they the sort this maker used?"
		"welds", "seam", "seam_short":
			return "How was this joined, I wonder?"
		"paint", "rust", "brassy", "chips", "stain":
			return "This wear: is it where years of handling would put it?"
		"glaze":
			return "That finish is very even."
		"grooves":
			return "Look how these cuts repeat."
		"glue":
			return "There may have been work done here."
		"numbers":
			return "Numbers. I should check whether they agree."
		"tin":
			return "What is the movement really made of?"
	match id:
		"comb":
			return "The works. Count what ought to be there."
		"bellows":
			return "Would light come through here?"
		"water":
			return "Look at the level under the glass."
	if c.get("damage", false):
		return "Something has happened to this spot."
	if c.get("fake", false):
		return "This deserves a second look."
	return "Wear and materials here may say something."

## The kind of evidence a found detail is.
static func category(c: Dictionary) -> String:
	var id := String(c.get("id", ""))
	var part := String(c.get("part", ""))
	if part == "numbers":
		return "Serial numbers"
	if id in Items.MARK_IDS:
		return "Maker's mark"
	if part == "glue":
		return "Previous repair"
	if id in ["comb", "spring", "bellows", "winder", "needle", "water"] or part == "tin":
		return "Mechanism"
	if part in ["screws", "welds", "seam", "seam_short", "glaze", "grooves", "bubble", "glitter"]:
		return "Construction"
	if part in ["paint", "rust", "brassy", "chips", "stain", "scratches"] or c.get("damage", false):
		return "Wear and damage"
	return "Materials"

## How you'd put a found detail to the seller: "I noticed ...".
static func noticed(c: Dictionary) -> String:
	var id := String(c.get("id", ""))
	var part := String(c.get("part", ""))
	var by_part := {"screws": "the screws are not what the maker used", "welds": "the spot welds", "seam": "a moulding seam",
		"seam_short": "a moulding seam", "paint": "the patina is painted on", "rust": "the rust is painted on", "brassy": "the wear is painted on",
		"chips": "the chips are painted on", "stain": "it has been stained to look old", "glaze": "the new glaze", "grooves": "the cuts are all alike",
		"glue": "it has been glued", "numbers": "the numbers don't agree", "tin": "the movement is stamped tin", "glitter": "the snow is wrong",
		"bubble": "the bubble in the liquid", "scratches": "the globe is plastic", "airgap": "it has lost water"}
	var by_id := {"comb": "teeth are missing from the comb", "spring": "the mainspring is broken", "crystal": "the cracked crystal",
		"glass": "the chipped glass", "bellows": "the holes in the bellows", "water": "it has lost water", "chip": "the chip in the lip",
		"ear": "the ear has been glued", "neck": "the head has been glued back", "dent": "the dent"}
	if by_id.has(id):
		return by_id[id]
	if id in Items.MARK_IDS and c.get("fake", false):
		return "the mark is not right"
	return by_part.get(part, "the damage")

## The details of `it` not yet found that can be seen (not those only heard).
static func points(it: Dictionary) -> Array:
	var out: Array = []
	for c: Dictionary in it.get("clues", []):
		if c["id"] in it.get("found", []) or c.get("ear_only", false):
			continue
		out.append({"id": c["id"], "pos": c.get("pos", Vector3.ZERO), "normal": c.get("normal", Vector3(0, 0, 1)), "line": wonder(c),
			"source": "piece"})
	return out
