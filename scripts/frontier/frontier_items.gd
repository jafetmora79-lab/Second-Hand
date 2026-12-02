extends RefCounted
class_name FrontierItems
## The frontier collection as game data: five kinds, five variants each (four genuine pieces and one reproduction).
## Kept apart from Items: nothing in the game reads this until it is wired in (docs/FRONTIER_COLLECTION_HANDOFF.md).
## make() returns the same shape Items.make() does, so inspection, appraisal, haggling and the bench need no new rules.
##
## A clue's "spot" is a point on its side in the model's own units (as exported): top/bottom (x, z), front/back (x, y),
## right/left (z, y). make() turns it into the "at" fractions Models._aim_clues expects. Every clue describes something
## painted or modelled on that variant at that spot.
## No wording lives here: names, descriptions, clue texts and task names are in data/frontier/writing.json (FrontierText),
## Expert Insight lines in data/frontier/expert_insight.json.

## Each kind's model bounds [min, max] (assets/frontier/<kind>/<kind>.glb), for the spots.
const BOUNDS := {
	"belt_buckle": [Vector3(-0.4448, -0.0615, -0.343), Vector3(0.5123, 0.0632, 0.3445)],
	"revolver": [Vector3(-0.4791, -0.0561, -0.2237), Vector3(0.4784, 0.0662, 0.2235)],
	"canteen": [Vector3(-0.4421, -0.4763, -0.2927), Vector3(0.4431, 0.4763, 0.2966)],
	"flask": [Vector3(-0.4089, -0.4758, -0.1443), Vector3(0.4089, 0.4758, 0.1526)],
	"sheriff_badge": [Vector3(-0.429, -0.0627, -0.4758), Vector3(0.4275, 0.0828, 0.4753)],
}

## The entries Items.KINDS needs. "base" is what an unexamined reproduction passes for (the plain genuine piece's worth).
const KINDS := {
	"belt_buckle": {"cat": "frontier", "base": 85, "fake_value": 7, "clues": []},
	"revolver": {"cat": "frontier", "base": 145, "fake_value": 14, "clues": []},
	"canteen": {"cat": "frontier", "base": 65, "fake_value": 6, "clues": []},
	"flask": {"cat": "frontier", "base": 80, "fake_value": 8, "clues": []},
	"sheriff_badge": {"cat": "frontier", "base": 115, "fake_value": 8, "clues": []},
}

## The entries Condition.KINDS needs: which removable layers the bench's tools take off. "mech" puts the restoration's line on
## the appraisal card.
const CONDITION := {
	"belt_buckle": {"layers": ["dirt", "tarnish"], "mech": "restoration"},
	"revolver": {"layers": ["dirt", "tarnish"], "mech": "restoration"},
	"canteen": {"layers": ["dirt", "corrosion"], "mech": "restoration"},
	"flask": {"layers": ["dirt", "tarnish"], "mech": "restoration"},
	"sheriff_badge": {"layers": ["dirt", "tarnish", "corrosion"], "mech": "restoration"},
}

## Cosmetic wear in particular places that the bench can put right (never part of authenticity). Each turns up on 65% of pieces.
const MARKS := {
	"belt_buckle": ["engraving", "polish"],
	"revolver": ["grip", "engraving", "polish"],
	"canteen": ["covering", "decor"],
	"flask": ["leather", "decor", "polish"],
	"sheriff_badge": ["engraving", "polish"],
}
## Only these flasks have a leather wrap to clean or stitch (the others are bare metal); only this buckle was set with stones.
const LEATHER := ["longhorn_leather", "mountain_hunter", "tourist_replica"]
const STONES := ["silver_eagle"]

## Broken things, each also a clue the loupe can find, put right at the bench (FrontierBench.TASKS). Each turns up on 40% of the
## pieces that can have it, real or reproduction. "mult": what it takes off the price until mended.
const KIND_FAULTS := {"belt_buckle": ["stud", "stone"], "revolver": ["stuck", "stiff"], "canteen": ["cap", "strap"], "flask": ["cap", "stitch"], "sheriff_badge": ["pin", "bent"]}
const FAULTS := {
	"stud": {"mult": 0.88, "clue": {"from": "bottom", "spot": Vector2(-0.265, 0.0)}},
	"stone": {"mult": 0.8, "clue": {"from": "top", "spot": Vector2(0.293, 0.0)}},
	"cap": {"mult": 0.9, "clue": {"from": "top", "spot": Vector2(0.0, 0.0)}},
	"strap": {"mult": 0.85, "clue": {"from": "left", "spot": Vector2(0.09, -0.2)}},
	"stitch": {"mult": 0.88, "clue": {"from": "front", "spot": Vector2(-0.065, 0.172)}},
	"pin": {"mult": 0.85, "clue": {"from": "bottom", "spot": Vector2(0.05, 0.0)}},
	"bent": {"mult": 0.85, "clue": {"from": "top", "spot": Vector2(0.0, -0.37)}},
	"stuck": {"mult": 0.82, "clue": {"from": "top", "spot": Vector2(0.06, -0.13)}},
	"stiff": {"mult": 0.9, "clue": {"from": "top", "spot": Vector2(0.15, 0.045)}},
}


## id -> variant. "weight": how often it turns up among the genuine pieces of its kind (rarity).
const ITEMS := {
	# ------------------------------------------------------------------------------------------------ belt buckles
	"buckle_silver_eagle": {"kind": "belt_buckle", "skin": "silver_eagle", "year": 1912,
		"authentic": true, "rarity": "rare", "weight": 2, "base": 105,
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "mult": 1.5},
			{"id": "stones", "from": "top", "spot": Vector2(-0.293, 0.0), "mult": 1.2},
			{"id": "dent", "from": "top", "spot": Vector2(0.0, 0.31), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"buckle_brass_longhorn": {"kind": "belt_buckle", "skin": "brass_longhorn", "year": 1898,
		"authentic": true, "rarity": "common", "weight": 5, "base": 70,
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "mult": 1.4},
			{"id": "relief", "from": "top", "spot": Vector2(0.0, -0.06), "mult": 1.15},
			{"id": "dent", "from": "top", "spot": Vector2(0.0, 0.31), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"buckle_rodeo_champion": {"kind": "belt_buckle", "skin": "rodeo_champion", "year": 1938,
		"authentic": true, "rarity": "rare", "weight": 2, "base": 120,
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "mult": 1.5},
			{"id": "lettering", "from": "top", "spot": Vector2(0.0, -0.17), "mult": 1.15},
			{"id": "dent", "from": "top", "spot": Vector2(0.0, 0.31), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"buckle_copper_horseshoe": {"kind": "belt_buckle", "skin": "copper_horseshoe", "year": 1924,
		"authentic": true, "rarity": "uncommon", "weight": 3, "base": 75,
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "mult": 1.4},
			{"id": "verdigris", "from": "top", "spot": Vector2(-0.24, 0.1), "mult": 1.1},
			{"id": "dent", "from": "top", "spot": Vector2(0.0, 0.31), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"buckle_tourist_replica": {"kind": "belt_buckle", "skin": "tourist_replica", "year": 1955,
		"authentic": false, "rarity": "common", "weight": 1,
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "fake": true},
			{"id": "tell", "from": "top", "spot": Vector2(-0.26, 0.12), "fake": true},
		]},
	# ------------------------------------------------------------------------------------------------ revolvers (display pieces)
	"revolver_frontier_standard": {"kind": "revolver", "skin": "frontier_standard", "year": 1884,
		"authentic": true, "rarity": "common", "weight": 5, "base": 140,
		"clues": [
			{"id": "maker", "from": "top", "spot": Vector2(-0.235, -0.158), "mult": 1.4},
			{"id": "serial", "from": "top", "spot": Vector2(0.178, -0.076), "mult": 1.15},
			{"id": "dent", "from": "top", "spot": Vector2(0.29, 0.195), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"revolver_silver_presentation": {"kind": "revolver", "skin": "silver_presentation", "year": 1892,
		"authentic": true, "rarity": "rare", "weight": 2, "base": 180,
		"clues": [
			{"id": "maker", "from": "top", "spot": Vector2(-0.235, -0.158), "mult": 1.45},
			{"id": "engraving", "from": "top", "spot": Vector2(0.06, -0.037), "mult": 1.2},
			{"id": "dent", "from": "top", "spot": Vector2(0.29, 0.195), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"revolver_ranchers_companion": {"kind": "revolver", "skin": "ranchers_companion", "year": 1878,
		"authentic": true, "rarity": "uncommon", "weight": 3, "base": 115,
		"clues": [
			{"id": "maker", "from": "top", "spot": Vector2(-0.235, -0.158), "mult": 1.35},
			{"id": "brand", "from": "top", "spot": Vector2(0.377, 0.122), "mult": 1.2},
			{"id": "dent", "from": "top", "spot": Vector2(0.29, 0.195), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"revolver_collectors_edition": {"kind": "revolver", "skin": "collectors_edition", "year": 1912,
		"authentic": true, "rarity": "rare", "weight": 1, "base": 200,
		"clues": [
			{"id": "maker", "from": "top", "spot": Vector2(-0.235, -0.158), "mult": 1.45},
			{"id": "serial", "from": "top", "spot": Vector2(0.178, -0.076), "mult": 1.2},
			{"id": "dent", "from": "top", "spot": Vector2(0.29, 0.195), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"revolver_western_replica": {"kind": "revolver", "skin": "western_replica", "year": 1954,
		"authentic": false, "rarity": "common", "weight": 1,
		"clues": [
			{"id": "maker", "from": "top", "spot": Vector2(-0.235, -0.158), "fake": true},
			{"id": "tell", "from": "top", "spot": Vector2(0.38, 0.12), "fake": true},
			{"id": "serial", "from": "top", "spot": Vector2(0.178, -0.076), "fake": true},
		]},
	# ------------------------------------------------------------------------------------------------ canteens
	"canteen_military_surplus": {"kind": "canteen", "skin": "military_surplus", "year": 1918,
		"authentic": true, "rarity": "common", "weight": 5, "base": 55,
		"clues": [
			{"id": "maker", "from": "back", "spot": Vector2(0.03, -0.11), "mult": 1.4},
			{"id": "stencil", "from": "front", "spot": Vector2(0.03, -0.095), "mult": 1.15},
			{"id": "dent", "from": "front", "spot": Vector2(0.03, -0.43), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"canteen_ranchers": {"kind": "canteen", "skin": "ranchers_canteen", "year": 1910,
		"authentic": true, "rarity": "common", "weight": 4, "base": 65,
		"clues": [
			{"id": "maker", "from": "back", "spot": Vector2(0.03, -0.11), "mult": 1.4},
			{"id": "brand", "from": "front", "spot": Vector2(0.03, -0.2), "mult": 1.15},
			{"id": "dent", "from": "front", "spot": Vector2(0.03, -0.43), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"canteen_mountain_expedition": {"kind": "canteen", "skin": "mountain_expedition", "year": 1928,
		"authentic": true, "rarity": "uncommon", "weight": 3, "base": 75,
		"clues": [
			{"id": "maker", "from": "back", "spot": Vector2(0.03, -0.11), "mult": 1.4},
			{"id": "patch", "from": "front", "spot": Vector2(0.03, -0.055), "mult": 1.15},
			{"id": "dent", "from": "front", "spot": Vector2(0.03, -0.43), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"canteen_copper_traveler": {"kind": "canteen", "skin": "copper_traveler", "year": 1922,
		"authentic": true, "rarity": "rare", "weight": 2, "base": 90,
		"clues": [
			{"id": "maker", "from": "back", "spot": Vector2(0.03, -0.11), "mult": 1.45},
			{"id": "initials", "from": "front", "spot": Vector2(0.03, -0.105), "mult": 1.1},
			{"id": "dent", "from": "front", "spot": Vector2(0.03, -0.43), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"canteen_tourist_reproduction": {"kind": "canteen", "skin": "tourist_reproduction", "year": 1955,
		"authentic": false, "rarity": "common", "weight": 1,
		"clues": [
			{"id": "maker", "from": "back", "spot": Vector2(0.03, -0.11), "fake": true},
			{"id": "tell", "from": "front", "spot": Vector2(0.03, -0.24), "fake": true},
		]},
	# ------------------------------------------------------------------------------------------------ flasks
	"flask_longhorn_leather": {"kind": "flask", "skin": "longhorn_leather", "year": 1919,
		"authentic": true, "rarity": "uncommon", "weight": 3, "base": 80,
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "mult": 1.4},
			{"id": "tooling", "from": "front", "spot": Vector2(0.0, -0.05), "mult": 1.2},
			{"id": "dent", "from": "right", "spot": Vector2(0.0, -0.43), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"flask_silver_gentleman": {"kind": "flask", "skin": "silver_gentleman", "year": 1908,
		"authentic": true, "rarity": "rare", "weight": 2, "base": 125,
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "mult": 1.5},
			{"id": "initials", "from": "front", "spot": Vector2(0.0, -0.095), "mult": 1.1},
			{"id": "dent", "from": "right", "spot": Vector2(0.0, -0.43), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"flask_mountain_hunter": {"kind": "flask", "skin": "mountain_hunter", "year": 1931,
		"authentic": true, "rarity": "common", "weight": 4, "base": 70,
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "mult": 1.4},
			{"id": "tooling", "from": "front", "spot": Vector2(0.0, 0.025), "mult": 1.15},
			{"id": "dent", "from": "right", "spot": Vector2(0.0, -0.43), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"flask_copper_traveler": {"kind": "flask", "skin": "copper_traveler", "year": 1924,
		"authentic": true, "rarity": "uncommon", "weight": 3, "base": 80,
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "mult": 1.4},
			{"id": "border", "from": "front", "spot": Vector2(0.0, -0.09), "mult": 1.15},
			{"id": "dent", "from": "right", "spot": Vector2(0.0, -0.43), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"flask_tourist_replica": {"kind": "flask", "skin": "tourist_replica", "year": 1954,
		"authentic": false, "rarity": "common", "weight": 1,
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.0), "fake": true},
			{"id": "tell", "from": "front", "spot": Vector2(0.0, -0.06), "fake": true},
		]},
	# ------------------------------------------------------------------------------------------------ badges
	"badge_county_sheriff": {"kind": "sheriff_badge", "skin": "county_sheriff", "year": 1905,
		"authentic": true, "rarity": "uncommon", "weight": 3, "base": 135,
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, -0.095), "mult": 1.5},
			{"id": "lettering", "from": "top", "spot": Vector2(0.0, 0.0), "mult": 1.15},
			{"id": "dent", "from": "top", "spot": Vector2(0.2, -0.12), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"badge_deputy_sheriff": {"kind": "sheriff_badge", "skin": "deputy_sheriff", "year": 1912,
		"authentic": true, "rarity": "common", "weight": 5, "base": 100,
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, -0.095), "mult": 1.4},
			{"id": "lettering", "from": "top", "spot": Vector2(0.0, -0.042), "mult": 1.15},
			{"id": "dent", "from": "top", "spot": Vector2(0.2, -0.12), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"badge_frontier_marshal": {"kind": "sheriff_badge", "skin": "frontier_marshal", "year": 1884,
		"authentic": true, "rarity": "rare", "weight": 1, "base": 175,
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, 0.095), "mult": 1.55},
			{"id": "territory", "from": "top", "spot": Vector2(0.0, -0.14), "mult": 1.2},
			{"id": "dent", "from": "top", "spot": Vector2(0.2, -0.12), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"badge_commemorative": {"kind": "sheriff_badge", "skin": "commemorative", "year": 1926,
		"authentic": true, "rarity": "uncommon", "weight": 3, "base": 85,
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, -0.095), "mult": 1.35},
			{"id": "jubilee", "from": "top", "spot": Vector2(0.0, 0.08), "mult": 1.15},
			{"id": "dent", "from": "top", "spot": Vector2(0.2, -0.12), "mult": 0.85, "damage": true, "tex": "frontier/dent", "w": 0.034},
		]},
	"badge_souvenir_replica": {"kind": "sheriff_badge", "skin": "souvenir_replica", "year": 1949,
		"authentic": false, "rarity": "common", "weight": 1,
		"clues": [
			{"id": "maker", "from": "bottom", "spot": Vector2(0.0, -0.095), "fake": true},
			{"id": "tell", "from": "top", "spot": Vector2(0.0, 0.095), "fake": true},
		]},
}

static func model_path(kind: String) -> String:
	return "res://assets/frontier/%s/%s.glb" % [kind, kind]

static func has_kind(kind: String) -> bool:
	return KINDS.has(kind)

## KINDS' entry with its name: what Items.kind_info returns for these.
static func kind_info(kind: String) -> Dictionary:
	var k: Dictionary = (KINDS[kind] as Dictionary).duplicate()
	k["name"] = FrontierText.family(kind, "name")
	return k

## CONDITION's entry with its wording: what Condition.info returns for these.
static func condition(kind: String) -> Dictionary:
	var c: Dictionary = (CONDITION[kind] as Dictionary).duplicate()
	for key: String in ["metal", "patina"]:
		c[key] = FrontierText.family(kind, key)
	c["mech_label"] = FrontierText.family(kind, "restoration_label")
	return c

## A clue as the game wants it: its wording put on, an "I noticed ..." phrase only where one is written.
static func _word(c: Dictionary, text: String, noticed: String) -> void:
	c["text"] = text
	if noticed != "":
		c["noticed"] = noticed

## The n-th variant of a kind (0-4, the reproduction last), or "" for a negative n: Items.make's force_variant.
static func id_at(kind: String, n: int) -> String:
	if n < 0:
		return ""
	var ids: Array = []
	for key: String in ITEMS:
		if ITEMS[key]["kind"] == kind:
			ids.append(key)
	return ids[n % ids.size()]

## One frontier piece, shaped like Items.make()'s. A reproduction with the chance the seller carries (the same rule as every
## other object); otherwise a genuine variant, the rarer ones less often. Then its condition: which broken things and which dirty
## places it has (independent of whether it is genuine). force_id: this exact variant; every: all of its damage, faults and
## marks (tests, renders).
static func make(kind: String, rng: RandomNumberGenerator, fake_chance: float = 0.2, force_id: String = "", every := false) -> Dictionary:
	var id := force_id
	if id == "":
		var fake := rng.randf() < fake_chance
		var pool: Array = []
		for key: String in ITEMS:
			var d: Dictionary = ITEMS[key]
			if d["kind"] == kind and d["authentic"] != fake:
				for n in int(d["weight"]):
					pool.append(key)
		id = pool[rng.randi() % pool.size()]
	var def: Dictionary = ITEMS[id]
	var k: Dictionary = KINDS[def["kind"]]
	var genuine: bool = def["authentic"]
	var base := int(def.get("base", k["base"]))
	var clues: Array = []
	var value := float(base)
	for c0: Dictionary in def["clues"]:
		var c := c0.duplicate()
		if c.has("damage") and not every and rng.randf() < 0.45:
			continue                                     ## not every piece is damaged
		c["at"] = at(String(def["kind"]), String(c["from"]), c["spot"])
		c["pos"] = Vector3.ZERO
		_word(c, FrontierText.clue(id, String(c["id"]), "text"), FrontierText.clue(id, String(c["id"]), "noticed"))
		_insight(id, c)
		value *= float(c.get("mult", 1.0))
		clues.append(c)
	var faults: Array = []
	for f: String in KIND_FAULTS[def["kind"]]:
		if (f == "stone" and not def["skin"] in STONES) or (f == "stitch" and not def["skin"] in LEATHER):
			continue
		if every or rng.randf() < 0.4:
			faults.append(f)
			var c: Dictionary = (FAULTS[f]["clue"] as Dictionary).duplicate()
			c.merge({"id": f + "_fault", "fault": f, "damage": true, "mult": FAULTS[f]["mult"], "pos": Vector3.ZERO})
			c["at"] = at(String(def["kind"]), String(c["from"]), c["spot"])
			_word(c, FrontierText.fault(f, "clue"), FrontierText.fault(f, "noticed"))
			_insight(id, c)
			clues.append(c)
			value *= float(FAULTS[f]["mult"])
	var marks: Array = []
	for m: String in MARKS[def["kind"]]:
		if m == "leather" and not def["skin"] in LEATHER:
			continue
		if every or rng.randf() < 0.65:
			marks.append(m)
	if not genuine:
		value = float(k["fake_value"])
	return {"kind": def["kind"], "id": id, "skin": def["skin"], "name": FrontierText.family(String(def["kind"]), "name"), "cat": k["cat"], "clues": clues, "fake": not genuine,
		"value": roundi(value), "found": [], "base": base, "variant": 0 if genuine else 1, "tint": Color.WHITE, "gloss": -1.0,
		"wear_seed": rng.randi(), "faults": faults, "marks": marks}

## The Expert Insight line written for this clue, if there is one (data/frontier/expert_insight.json).
static func _insight(id: String, c: Dictionary) -> void:
	var line := FrontierText.insight(id, String(c["id"]))
	if line != "":
		c["insight"] = line

## Exactly this variant with exactly this condition, no dice (developer testing, tests): the faults and marks named (["*"]: every
## one it can carry), with or without its lasting dent. Whether it is genuine is the variant's own and nothing here changes it.
static func make_exact(id: String, faults: Array, marks: Array, dent: bool) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var it := make(String(ITEMS[id]["kind"]), rng, 0.0, id, true)
	if faults != ["*"]:
		it["faults"] = (it["faults"] as Array).filter(func(f: String) -> bool: return f in faults)
	if marks != ["*"]:
		it["marks"] = (it["marks"] as Array).filter(func(m: String) -> bool: return m in marks)
	it["clues"] = (it["clues"] as Array).filter(func(c: Dictionary) -> bool:
		if c.has("fault"):
			return c["fault"] in it["faults"]
		return dent or c["id"] != "dent")
	if not it["fake"]:
		var value := float(it["base"])
		for c: Dictionary in it["clues"]:
			value *= float(c.get("mult", 1.0))
		it["value"] = roundi(value)
	return it

## A spot in model units as fractions of the half-size on that side (Models._aim_clues).
static func at(kind: String, from: String, spot: Vector2) -> Vector2:
	var lo: Vector3 = BOUNDS[kind][0]
	var hi: Vector3 = BOUNDS[kind][1]
	var c := (lo + hi) * 0.5
	var h := (hi - lo) * 0.5
	if from in ["top", "bottom"]:
		return Vector2((spot.x - c.x) / h.x, (spot.y - c.z) / h.z)
	if from in ["front", "back"]:
		return Vector2((spot.x - c.x) / h.x, (spot.y - c.y) / h.y)
	return Vector2((spot.x - c.z) / h.z, (spot.y - c.y) / h.y)
