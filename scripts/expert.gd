extends RefCounted
class_name Expert
## Expert Insight: the dealer's trained observation. It picks out one detail on the side you can see and puts a thought to it, drawn only
## from the piece's own clues (Items). It reasons from what can be seen; it never says whether a piece is genuine, what it is worth or
## what to offer, and it makes nothing up. A mark gets the same words whether it is right or wrong. Reading the detail is still done by
## looking (or listening).
## Each point carries its "source" ("piece"), so observations about customers could later be listed beside them.

const LIMIT := 1                           ## details picked out at once

## The owner's lines for Expert Insight (polish brief 4.4): "kind/clue", said only when that clue is on this piece.
const INSIGHT := {
	"music_box/comb": "A comb should have an even row of teeth. Look closely.",
	"pocket_watch/hallmark": "The markings may tell me more than the face.",
	"belt_buckle/tell": "The raised edges and recessed areas haven't worn in quite the same way.",
	"belt_buckle/verdigris": "The raised edges and recessed areas haven't worn in quite the same way.",
	"revolver/tell": "That grain looks unusually regular. Worth a closer look.",
	"canteen/tell": "Wear usually follows the places people handle most.",
	"canteen/dent": "Wear usually follows the places people handle most.",
	"flask/tell": "Is that decoration pressed into the leather, or sitting on its surface?",
	"flask/tooling": "Is that decoration pressed into the leather, or sitting on its surface?",
	"sheriff_badge/tell": "There's a date beneath the lettering. I wonder whether the dates agree.",
	"sheriff_badge/jubilee": "There's a date beneath the lettering. I wonder whether the dates agree.",
}

## What you say to yourself on finding it (brief 5.5), or "" (the note's own words are shown instead).
static func observed(kind: String, c: Dictionary) -> String:
	var id := String(c.get("id", ""))
	var key := "%s/%s" % [kind, id]
	var text := String(c.get("text", ""))
	if key == "music_box/comb":
		return "One of the teeth is missing. That'll affect the melody."
	if key == "sheriff_badge/maker" and "Parrish" in text and "1926" in text:
		return "Parrish Stamp Company. Denver, 1926."
	if key == "sheriff_badge/bent_fault":
		return "That point's been bent. I could straighten it with the right tools."
	if key == "sheriff_badge/jubilee":
		return "A jubilee piece. Made to commemorate the occasion, not to serve as a badge of office."
	if key == "sheriff_badge/pin_fault":
		return "That shouldn't move quite so freely."
	if key == "belt_buckle/stone_fault":
		return "An empty setting. Shame, really."
	if key == "flask/stitch_fault":
		return "The stitching's coming apart. The leather itself might still be worth saving."
	if id == "dent":
		return "There's a dent here. Nothing a little careful work couldn't improve."
	if id in Items.MARK_IDS and c.get("fake", false):
		return "Something about that lettering doesn't look right."
	return ""

## The thought a detail not yet read puts in your head.
static func wonder(c: Dictionary, kind: String = "") -> String:
	var key := "%s/%s" % [kind, String(c.get("id", ""))]
	if INSIGHT.has(key):
		return INSIGHT[key]
	if c.has("insight"):
		return c["insight"]
	var id := String(c.get("id", ""))
	var part := String(c.get("part", ""))
	if id in Items.MARK_IDS:
		return "There's lettering here. How it was put on, and how it's spelled, will say a lot about who made this."
	match part:
		"screws":
			return "These screw heads sit oddly against what's round them. Someone may have had this open."
		"welds", "seam", "seam_short":
			return "A join runs along here. How a thing is put together narrows down who could have made it."
		"paint", "rust", "brassy", "chips", "stain":
			return "The wear gathers in a curious place. Would years of handling really leave it there?"
		"glaze":
			return "The finish catches the light very evenly here. I'd want to see how it was laid on."
		"grooves":
			return "These cuts repeat closely. A hand usually wanders."
		"glue":
			return "Something catches the light along this edge. It may have been worked on before."
		"numbers":
			return "Numbers like these matter only if they agree with each other. Do they?"
		"tin":
			return "The movement doesn't sit like the one I'd expect. Worth a close look, and a listen."
		"bubble", "glitter", "scratches":
			return "What's inside, or what it's made of, deserves a second look."
	match id:
		"comb":
			return "A comb should be even from one end to the other. Count the teeth."
		"bellows":
			return "Folds crease and crease again. Would light come through anywhere?"
		"water":
			return "The level under the glass tells how well it's been sealed."
	if c.get("damage", false):
		return "The surface changes here. Something may have happened to it."
	return "The material and the wear here may say how, and when, this was made."

## The kind of evidence a found detail is.
static func category(c: Dictionary) -> String:
	var id := String(c.get("id", ""))
	var part := String(c.get("part", ""))
	if c.has("story"):
		return String(c.get("title", "Of interest"))
	if id == "secret":
		return "Hidden engraving"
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
	if c.has("noticed"):
		return c["noticed"]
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
		if c["id"] in it.get("found", []) or c.get("ear_only", false) or c.has("story"):   ## (a story detail is for your own eyes)
			continue
		if not InspectRules.glints(String(it.get("kind", "")), c):      ## plain damage and small print need no second sight
			continue
		out.append({"id": c["id"], "pos": c.get("pos", Vector3.ZERO), "normal": c.get("normal", Vector3(0, 0, 1)), "line": wonder(c, String(it.get("kind", ""))),
			"source": "piece", "way": InspectRules.way(String(it.get("kind", "")), c), "clue": c})
	return out
