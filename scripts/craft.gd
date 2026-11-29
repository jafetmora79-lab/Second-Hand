extends RefCounted
class_name Craft
## What the shopkeeper has learned at the restoration bench: five levels, taught by Old Amos. The first comes as soon as you've bought
## your first piece (or on day 2 if you haven't); each later one of a morning, once its day has come and the practice is behind you, or
## later without the practice, so nobody is ever shut out. Nothing is bought; materials still cost.
##
##   0  the bench isn't set up          1  soft brush, cloth          2  screwdriver
##   3  tweezers, oiler, rust brush     4  precision work (watch movements, camera shutters) and a collector's commission

const MENTOR := "trapper"                   ## who teaches
const PRECISION := ["pocket_watch", "camera"]
## Level -> from `day` with `cleaned` pieces cleaned and `repaired` pieces repaired; or from day `late` whatever you've done.
const NEEDS := {
	1: {"day": 2, "cleaned": 0, "repaired": 0, "late": 2},       ## (sooner with your first purchase: main.gd _encounter_over)
	2: {"day": 5, "cleaned": 2, "repaired": 0, "late": 8},
	3: {"day": 8, "cleaned": 4, "repaired": 0, "late": 12},
	4: {"day": 15, "cleaned": 0, "repaired": 2, "late": 19},
}
const TOOLS := {1: ["soft_brush", "cloth"], 2: ["screwdriver"], 3: ["tweezers", "oiler", "rust_brush"], 4: []}
const NAMES := {1: "Brush and cloth", 2: "Screwdriver: covers and hinges", 3: "Tweezers, oil and rust", 4: "Precision work and commissions"}
const LESSONS := {
	1: ["Before you get on: I knew the last keeper of this shop, so I've set that old bench of theirs to rights for you.",
		"The soft brush lifts loose dirt and hurts nothing. The cloth takes off tarnish, and buffs up wood.",
		"Here's a bear my brother carved, for practice. Look right, press E and pick him out. Brush him all over, then wax him with the cloth."],
	2: ["You've a patient hand. Time you had the screwdriver: covers, hinge pins, backs.",
		"Some jobs will still stop where they want oil or tweezers. Leave them be; they'll keep."],
	3: ["Tweezers, the oiler and the wire brush. Springs, wicks and combs; verdigris and rust.",
		"Parts and oil come out of your till. The knowing costs nothing."],
	4: ["Watch movements and shutters now. Fine work: mind the makers' marks, and never polish them off.",
		"Mr. Pell has been asking after a good pocket watch. He'll pay over the odds for one."],
}

var level := 0
var cleaned := 0                            ## pieces cleaned of their dirt, ever
var repaired := 0                           ## pieces whose repair was finished, ever
var legacy := false                         ## a week saved before there was anything to learn: nothing it had is taken away

## The level to teach on the morning of `day` (0: none). One at a time.
func due(day: int) -> int:
	var next := level + 1
	if not NEEDS.has(next):
		return 0
	var n: Dictionary = NEEDS[next]
	if day >= int(n["late"]) or day >= int(n["day"]) and cleaned >= int(n["cleaned"]) and repaired >= int(n["repaired"]):
		return next
	return 0

static func tools_for(l: int) -> Array:
	var out: Array = []
	for i in range(1, l + 1):
		out.append_array(TOOLS.get(i, []))
	return out

## May this piece's works be repaired yet? (Cleaning it is never held back.)
func allows(it: Dictionary) -> bool:
	return level >= 4 or legacy or not String(it.get("kind", "")) in PRECISION

## What a level asks, in a few words.
func requirement(l: int) -> String:
	if l <= level:
		return "learned"
	var n: Dictionary = NEEDS[l]
	if l == 1:
		return "your first purchase, or day %d" % n["late"]
	if int(n["day"]) == int(n["late"]):
		return "day %d" % n["day"]
	var what := "%d cleaned" % n["cleaned"] if int(n["cleaned"]) > 0 else "%d repaired" % n["repaired"]
	var have := cleaned if int(n["cleaned"]) > 0 else repaired
	return "day %d and %s (you: %d), or day %d" % [n["day"], what, have, n["late"]]

## The level that teaches `tool`.
static func level_of(tool: String) -> int:
	for l: int in TOOLS.keys():
		if tool in TOOLS[l]:
			return l
	return 0

func count_clean(it: Dictionary) -> void:
	if not it.get("counted_clean", false):
		it["counted_clean"] = true
		cleaned += 1

func count_repair(it: Dictionary) -> void:
	if not it.get("counted_repair", false):
		it["counted_repair"] = true
		repaired += 1

func to_save() -> Dictionary:
	return {"level": level, "cleaned": cleaned, "repaired": repaired, "legacy": legacy}

func from_save(d: Dictionary) -> void:
	level = int(d.get("level", 0))
	cleaned = int(d.get("cleaned", 0))
	repaired = int(d.get("repaired", 0))
	legacy = bool(d.get("legacy", false))

## An older week: the bench was open from its first day, with the screwdriver, and more by its later days.
func from_old_week(day: int) -> void:
	level = 2
	while NEEDS.has(level + 1) and day >= int(NEEDS[level + 1]["late"]):
		level += 1
	legacy = true
