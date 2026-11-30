extends RefCounted
class_name InspectRules
## How each detail of each antique is appraised. Four ways:
##   "normal"    plain to see: damage and large marks. Click it.
##   "magnifier" too small to read: it has to be under the raised glass.
##   "insight"   what a dealer's experience notices (workmanship, wear, things that don't belong): Expert Insight on.
##   "combined"  Insight shows where, the glass shows what: Insight (now, or earlier on that spot) and the glass.
## The same kind of detail is looked at the same way whether it is right or wrong, so the way never gives the answer away.
## A clue may carry "inspection_requirement" itself; otherwise it is read from here (so saved weeks need nothing new).
## docs/CLUE_AUDIT.md lists every clue with its way.

const NORMAL := "normal"
const MAGNIFIER := "magnifier"
const INSIGHT := "insight"
const COMBINED := "combined"

## "kind/id", or "kind/tell/part" for the copies' tells (which differ from copy to copy).
const WAYS := {
	"carved_bear/craft": INSIGHT, "lantern/craft": INSIGHT, "camera/craft": INSIGHT, "snow_globe/craft": INSIGHT, "jug/craft": INSIGHT,
	"music_box/mark": MAGNIFIER, "music_box/inlay": INSIGHT, "music_box/comb": NORMAL,
	"music_box/tell/screws": INSIGHT, "music_box/tell/tin": INSIGHT,
	"pocket_watch/hallmark": MAGNIFIER, "pocket_watch/crystal": MAGNIFIER, "pocket_watch/winder": INSIGHT, "pocket_watch/tell/numbers": COMBINED,
	"pocket_watch/tell/glue": INSIGHT,
	"carved_bear/signature": MAGNIFIER, "carved_bear/ear": MAGNIFIER, "carved_bear/tell/seam_short": INSIGHT, "carved_bear/tell/grooves": INSIGHT,
	"compass/maker": MAGNIFIER, "compass/needle": INSIGHT, "compass/dent": NORMAL, "compass/tell/paint": INSIGHT, "compass/tell/bubble": INSIGHT,
	"lantern/stamp": MAGNIFIER, "lantern/glass": NORMAL, "lantern/tell/welds": INSIGHT, "lantern/tell/scratches": INSIGHT,
	"camera/lens": MAGNIFIER, "camera/bellows": MAGNIFIER, "camera/tell/screws": INSIGHT, "camera/tell/seam_short": INSIGHT,
	"snow_globe/plate": MAGNIFIER, "snow_globe/water": NORMAL, "snow_globe/tell/sticker": NORMAL, "snow_globe/tell/glitter": INSIGHT,
	"toy_car/mark": MAGNIFIER, "toy_car/litho": INSIGHT, "toy_car/spring": NORMAL, "toy_car/tell/seam_short": INSIGHT, "toy_car/tell/welds": INSIGHT,
	"toy_car/tell/screws": INSIGHT, "toy_car/tell/rust": INSIGHT,
	"candlestick_phone/plate": MAGNIFIER, "candlestick_phone/earpiece": INSIGHT, "candlestick_phone/dent": NORMAL,
	"candlestick_phone/tell/seam_short": INSIGHT, "candlestick_phone/tell/screws": INSIGHT, "candlestick_phone/tell/welds": INSIGHT,
	"candlestick_phone/tell/brassy": INSIGHT,
	"dog_bank/mark": MAGNIFIER, "dog_bank/slot": INSIGHT, "dog_bank/dent": NORMAL, "dog_bank/tell/screws": INSIGHT,
	"dog_bank/tell/seam_short": INSIGHT, "dog_bank/tell/glaze": INSIGHT, "dog_bank/tell/rust": INSIGHT,
	"duck_decoy/signature": MAGNIFIER, "duck_decoy/eyes": INSIGHT, "duck_decoy/neck": MAGNIFIER, "duck_decoy/tell/seam_short": INSIGHT,
	"duck_decoy/tell/stain": INSIGHT, "duck_decoy/tell/chips": INSIGHT, "duck_decoy/tell/grooves": INSIGHT,
	"jug/crown": MAGNIFIER, "jug/chip": NORMAL, "jug/tell/glaze": INSIGHT, "jug/tell/stain": INSIGHT,
	"carriage_clock/maker": MAGNIFIER, "carriage_clock/pane": NORMAL,
	"belt_buckle/maker": MAGNIFIER, "belt_buckle/stones": INSIGHT, "belt_buckle/dent": NORMAL, "belt_buckle/relief": INSIGHT,
	"belt_buckle/lettering": INSIGHT, "belt_buckle/verdigris": INSIGHT, "belt_buckle/tell": INSIGHT, "belt_buckle/stud_fault": NORMAL,
	"belt_buckle/stone_fault": NORMAL,
	"revolver/maker": MAGNIFIER, "revolver/serial": INSIGHT, "revolver/engraving": INSIGHT, "revolver/brand": INSIGHT,
	"revolver/dent": NORMAL, "revolver/tell": INSIGHT,
	"canteen/maker": MAGNIFIER, "canteen/stencil": INSIGHT, "canteen/brand": INSIGHT, "canteen/patch": INSIGHT, "canteen/initials": INSIGHT,
	"canteen/dent": NORMAL, "canteen/tell": INSIGHT, "canteen/cap_fault": NORMAL, "canteen/strap_fault": NORMAL,
	"flask/maker": MAGNIFIER, "flask/tooling": INSIGHT, "flask/initials": INSIGHT, "flask/border": INSIGHT, "flask/dent": NORMAL,
	"flask/tell": INSIGHT, "flask/stitch_fault": NORMAL, "flask/cap_fault": NORMAL,
	"sheriff_badge/maker": MAGNIFIER, "sheriff_badge/lettering": INSIGHT, "sheriff_badge/jubilee": INSIGHT,
	"sheriff_badge/territory": INSIGHT, "sheriff_badge/tell": INSIGHT, "sheriff_badge/dent": NORMAL, "sheriff_badge/bent_fault": NORMAL,
	"sheriff_badge/pin_fault": NORMAL,
	## the Harlan pieces' one detail each: small engravings need the glass; the hidden things need only finding
	"story/dedication": MAGNIFIER, "story/serial": MAGNIFIER, "story/gift": MAGNIFIER, "story/photo": NORMAL, "story/receipt": NORMAL,
}

static func way(kind: String, c: Dictionary) -> String:
	if c.has("inspection_requirement"):
		return String(c["inspection_requirement"])
	var id := String(c.get("id", ""))
	if c.has("story"):
		return String(WAYS.get("story/" + id, MAGNIFIER))
	var key := "%s/%s" % [kind, id]
	if id == "tell" and c.has("part") and WAYS.has("%s/%s" % [key, c["part"]]):
		key = "%s/%s" % [key, c["part"]]
	return String(WAYS.get(key, NORMAL))

## True if `c` can be read now: `lens` the glass is over it, `eye` Expert Insight is on, `spotted` Insight has picked it out before.
static func readable(kind: String, c: Dictionary, lens: bool, eye: bool, spotted: bool = false) -> bool:
	match way(kind, c):
		MAGNIFIER:
			return lens
		INSIGHT:
			return eye
		COMBINED:
			return lens and (eye or spotted)
	return true

## Does Insight show where it is? Only the details that take a dealer's eye.
static func glints(kind: String, c: Dictionary) -> bool:
	return way(kind, c) in [INSIGHT, COMBINED]
