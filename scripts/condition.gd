extends RefCounted
class_name Condition
## A piece's condition, beyond what the loupe finds: what is on it that can come off, and what is part of it.
##
## Removable (the bench takes these off, each with its own tool, and only where the tool touches: scripts/dirt.gd keeps each on the
## surface as its own layer):
##   dirt       grime and dust; every piece. The soft brush (and the cloth, the wire brush, less kindly).
##   tarnish    the dark dull film on brass, silver and nickel. The polishing cloth.
##   corrosion  rust on iron and tin, green verdigris on old brass. The rust brush; only pieces that have it can take the wire.
## Part of the piece (the bench never touches these, and cleaning can't take them away):
##   patina     honest wear: rubbed edges, softened corners (Models' wear marks). It is what an old piece should look like.
##   mechanism  for pieces that work (a music box, a watch, a compass, a tin car, a camera): known only from what you've found or tested.
##   structure  dents, chips, cracks, old glue: known only from what the loupe has found.
##   originality whether it is what it claims: unconfirmed until its mark or its tell is found.
## Clues are separate meshes under no layer, so no tool ever touches a maker's mark or a copy's tell.
##
## Value. A piece's price as found ("as_found", what it was worth the day it was bought) rises with the work, never by one flat
## percentage: each layer's weight times how much of it has gone (condition), scaled by the piece's quality (a fine, marked piece
## repays restoring more than a plain one) and held back by its damage (a dented case cleaned is still dented), plus what its repair is
## worth for that kind of piece (a running watch far more than a freed lid), also by quality. A copy gains nothing (authenticity).
## Materials a repair uses cost money when the step is done (Mechanism STEPS "cost"), so the work's profit is the gain less those.
## It is all worked out from the piece's state, never added on at the end, so nothing pays twice.
## The player never sees the true value: the bench's appraisal is their estimate (Items.estimate, from the clues they've found)
## carried through the same condition, so it can't give away a copy or hidden damage.

const LAYERS: Array[String] = ["dirt", "tarnish", "corrosion"]
const KEYS := {"dirt": ["grime", "dirt"], "tarnish": ["tarnish", "tarnish_cells"], "corrosion": ["corrosion", "corrosion_cells"]}
const WEIGHT := {"dirt": 0.12, "tarnish": 0.1, "corrosion": 0.14}      ## a layer fully gone raises the price by this much
const TINT := {
	"dirt": Color(0.22, 0.16, 0.1, 0.62),
	"tarnish": Color(0.16, 0.13, 0.1, 0.55),       ## dark, dull, a little brown: the film over old metal
	"corrosion": Color(0.5, 0.24, 0.09, 0.85),     ## rust, in blotches
}
const VERDIGRIS := Color(0.27, 0.45, 0.36, 0.8)  ## corrosion on brass is green
const BLOTCH := {"dirt": 0.0, "tarnish": 0.25, "corrosion": 1.0}         ## how patchy the layer is (corrosion comes in spots)

## What each kind is made of, and so which layers it can carry. "metal" names the finish for the appraisal.
const KINDS := {
	"compass": {"layers": ["dirt", "tarnish", "corrosion"], "metal": "brass", "verdigris": true, "mech": "needle", "patina": "rubbed brass at the rim"},
	"pocket_watch": {"layers": ["dirt", "tarnish"], "metal": "silver", "mech": "movement", "patina": "fine wear on the case back"},
	"lantern": {"layers": ["dirt", "corrosion"], "metal": "tinplate", "mech": "burner", "patina": "worn paint on the guards"},
	"candlestick_phone": {"layers": ["dirt", "tarnish"], "metal": "nickel and brass", "mech": "line", "patina": "brass showing through at the edges"},
	"camera": {"layers": ["dirt", "tarnish"], "metal": "nickel fittings", "mech": "bellows", "patina": "rubbed leather corners"},
	"snow_globe": {"layers": ["dirt", "tarnish"], "metal": "brass plate", "mech": "dome", "patina": "a mellowed base"},
	"toy_car": {"layers": ["dirt", "corrosion"], "metal": "tinplate", "mech": "spring", "patina": "play wear on the print"},
	"dog_bank": {"layers": ["dirt", "corrosion"], "metal": "cast iron", "mech": "slot", "mech_label": "Coin slot", "patina": "paint worn to the iron on the high spots"},
	"music_box": {"layers": ["dirt"], "mech": "comb", "patina": "softened edges on the lid"},
	"carved_bear": {"layers": ["dirt"], "mech": "finish", "mech_label": "Finish", "patina": "darkened wood where hands held it"},
	"duck_decoy": {"layers": ["dirt"], "mech": "eyes", "mech_label": "Eyes", "patina": "hunting wear on the paint"},
	"jug": {"layers": ["dirt"], "mech": "neck", "mech_label": "Neck", "patina": "crazing in the glaze"},
	"carriage_clock": {"layers": ["dirt", "tarnish"], "metal": "brass", "mech": "movement", "patina": "rubbed brass at the corners"},
}
## What the loupe's clues say about the parts of a piece that work (mechanism), by clue id: [text when found, works].
const MECH_CLUES := {
	"comb": ["Plays, but two teeth are missing from the comb", false],
	"spring": ["Broken mainspring: it won't run", false],
	"winder": ["The movement runs", true],
	"needle": ["The needle swings true", true],
	"bellows": ["Pinholes in the bellows: light leaks", false],
	"water": ["Some water has leaked: an air gap under the dome", false],
}

## The pieces whose working can be tried while appraising, and what trying one sounds like ("": it is wound by its key).
const TRYABLE := {"music_box": "", "toy_car": "", "pocket_watch": "mech_tick", "compass": "mech_creak", "camera": "mech_shutter",
	"snow_globe": "mech_tone", "candlestick_phone": "mech_ratchet", "lantern": "mech_ratchet", "carriage_clock": "mech_tick"}

## What is known of how the mechanism works, as found: [badge ("good", "warn" or ""), headline, what was observed ("" if nothing
## is known beyond the headline). Only what the piece's real condition supports; nothing is said of a mechanism not yet tested.
const NOT_WORKING := ["spring"]
static func working(item: Dictionary) -> Array:
	if Mechanism.fixed(item):
		return ["good", "Mechanism: Working.", Mechanism.fixed_text(item)]
	for c: Dictionary in item["clues"]:
		if MECH_CLUES.has(c["id"]) and c["id"] in item["found"]:
			var ok: bool = MECH_CLUES[c["id"]][1]
			var head := "Mechanism: Working." if ok else ("Mechanism: Not working." if c["id"] in NOT_WORKING else "Mechanism: Partially working.")
			return ["good" if ok else "warn", head, MECH_CLUES[c["id"]][0]]
	if not item.get("tried", false):
		return ["", "Not tested.", ""]
	if Mechanism.steps_of(item).is_empty():
		return ["good", "Mechanism: Working.", "It seems to be in good order."]
	return ["warn", "Mechanism: Partially working.", "It moves, but wants work on the bench."]

static func info(kind: String) -> Dictionary:
	if FrontierItems.CONDITION.has(kind):
		return FrontierItems.condition(kind)
	return KINDS.get(kind, {"layers": ["dirt"], "patina": "honest wear"})

## The layers this piece can carry.
static func layers(item: Dictionary) -> Array:
	return info(String(item["kind"]))["layers"]

## Gives a freshly bought piece (or one from an older save) its condition: how much of each layer it carries as found, from its own
## wear seed (so the dice of the day are untouched), and its value as found. Does nothing to a piece that already has one.
## The grime a piece comes in with, set before it is ever shown, so what you appraise is what you later clean. The same figures
## `ensure` would give it when bought (its own dice); nothing about its value is touched.
static func presoil(item: Dictionary) -> void:
	if item.has("as_found"):
		return
	var r := RandomNumberGenerator.new()
	r.seed = int(item.get("wear_seed", hash(String(item["kind"])))) + 7919
	if not item.has("grime"):
		item["grime"] = 1.0                                  ## straight out of an attic: it wants a clean
	for layer: String in layers(item):
		if layer == "dirt":
			continue
		var amount := r.randf_range(0.45, 0.9) if layer == "tarnish" else r.randf_range(0.3, 0.75)
		if not item.has(KEYS[layer][0]):
			item[KEYS[layer][0]] = 0.0 if item.get("restored", false) else amount

static func ensure(item: Dictionary) -> void:
	if item.has("as_found"):
		return
	var r := RandomNumberGenerator.new()
	r.seed = int(item.get("wear_seed", hash(String(item["kind"])))) + 7919
	var start := {}
	for layer: String in layers(item):
		var amount: float
		match layer:
			"dirt":
				amount = float(item.get("grime", 1.0))          ## (an older save: whatever was left of its grime)
			"tarnish":
				amount = 0.0 if item.get("restored", false) else r.randf_range(0.45, 0.9)    ## (cleaned in an older version: polished too)
			_:
				amount = 0.0 if item.get("restored", false) else r.randf_range(0.3, 0.75)
		start[layer] = amount
		if layer != "dirt" and not item.has(KEYS[layer][0]):
			item[KEYS[layer][0]] = amount
	if not item.has("grime"):
		item["grime"] = start["dirt"]
	item["cond0"] = start                                       ## as found
	item["as_found"] = int(item["value"])
	item["appraised0"] = Items.estimate(item)                   ## what you thought it was worth the day you bought it

## How much of `layer` is on the piece now (0 clean .. 1).
static func amount(item: Dictionary, layer: String) -> float:
	return clampf(float(item.get(KEYS[layer][0], 0.0)), 0.0, 1.0) if layer in layers(item) else 0.0

## The piece's quality, as the market sees it: how its value as found stands against a plain example of its kind (a maker's mark, a
## good lens raise it; damage lowers it). 0.7 for a poor one .. 1.6 for a fine one. `known`: from what the player has found (its
## estimate when bought), not the truth.
static func quality(item: Dictionary, known := false) -> float:
	var base := maxf(1.0, float(item.get("base", item.get("value", 1))))
	var v := float(item.get("as_found", item.get("value", base)))
	if known:
		var a: Vector2 = item.get("appraised0", Items.estimate(item))
		v = (a.x + a.y) * 0.5
	return clampf(0.55 + 0.45 * v / base, 0.7, 1.6)

## Damage holds back what cleaning can do for a piece: each dent, chip, crack or old glue, 0.85 of the gain. `known`: only damage found.
static func damage_factor(item: Dictionary, known := false) -> float:
	var f := 1.0
	for c: Dictionary in item.get("clues", []):
		if c.get("damage", false) and not c.has("fault") and not MECH_CLUES.has(c["id"]) and (not known or c["id"] in item.get("found", [])):
			f *= 0.85
	return f

## What the repair adds, as a share of the price: its kind's worth (Mechanism.FIX) by quality.
static func fix_gain(item: Dictionary, known := false) -> float:
	return Mechanism.worth(item, known) * quality(item, known)

## The price rise from what has been done so far: 1 as found; then the layers gone (by their weights, by quality, held back by damage)
## and the repair if it's done.
static func gain(item: Dictionary, known := false) -> float:
	var surface := 0.0
	var start: Dictionary = item.get("cond0", {})
	for layer: String in layers(item):
		surface += float(WEIGHT[layer]) * maxf(0.0, float(start.get(layer, 0.0)) - amount(item, layer))
	var g := 1.0 + surface * quality(item, known) * damage_factor(item, known)
	if Mechanism.fixed(item):
		g += fix_gain(item, known)                               ## the works put right (once: it's a state, not a payment)
	if FrontierItems.has_kind(String(item.get("kind", ""))):
		g += FrontierBench.gain(item, known)                     ## each finished task's share, from its state
	return g

## The most it can gain: every layer gone, the repair done.
static func full_gain(item: Dictionary, known := false) -> float:
	var surface := 0.0
	var start: Dictionary = item.get("cond0", {})
	for layer: String in layers(item):
		surface += float(WEIGHT[layer]) * float(start.get(layer, 0.0))
	var tasks := FrontierBench.full(item, known) if FrontierItems.has_kind(String(item.get("kind", ""))) else 0.0
	return 1.0 + surface * quality(item, known) * damage_factor(item, known) + fix_gain(item, known) + tasks

## What writing found under the grime adds (1: nothing was there).
static func secret_mult(item: Dictionary) -> float:
	return float((item.get("secret", {}) as Dictionary).get("mult", 1.0))

## Sets the piece's value from its condition. A copy keeps its price.
static func revalue(item: Dictionary) -> void:
	if not item.has("as_found"):
		return
	if item.get("fake", false):
		item["value"] = int(item["as_found"])
		return
	item["value"] = roundi(float(item["as_found"]) * gain(item) * secret_mult(item))

## True when every removable layer is (all but) gone.
static func clean(item: Dictionary, enough: float) -> bool:
	for layer: String in layers(item):
		if amount(item, layer) > enough:
			return false
	return true

## Overall progress of the bench work, 0 .. 1 (each layer by its share of what was there).
static func progress(item: Dictionary) -> float:
	var total := 0.0
	var done := 0.0
	var start: Dictionary = item.get("cond0", {})
	for layer: String in layers(item):
		var s := float(start.get(layer, amount(item, layer)))
		total += s
		done += maxf(0.0, s - amount(item, layer))
	return 1.0 if total <= 0.0 else clampf(done / total, 0.0, 1.0)

## The bench's appraisal, as the player sees it: [label, text] lines. Only what they could know.
static func appraisal(item: Dictionary) -> Array:
	var out: Array = []
	var est := Items.estimate(item)
	var fake_known := Items.known_fake(item)
	var g := 1.0 if fake_known else gain(item, true)
	var g_full := 1.0 if fake_known else full_gain(item, true)
	var a0: Vector2 = item.get("appraised0", est)
	if item.has("secret"):
		out.append(["Hidden writing", "+35%"])
	out.append(["When bought", "$%d - $%d" % [roundi(a0.x), roundi(a0.y)]])
	out.append(["Now", "$%d - $%d" % [roundi(est.x * g), roundi(est.y * g)]])
	out.append(["Restored", "$%d - $%d" % [roundi(est.x * g_full), roundi(est.y * g_full)] if not fake_known else "a copy: no better for it"])
	var start: Dictionary = item.get("cond0", {})
	var inf := info(String(item["kind"]))
	for layer: String in ["dirt", "tarnish", "corrosion"]:
		if not layer in layers(item):
			continue
		var name := {"dirt": "Dirt", "tarnish": "Tarnish", "corrosion": "Verdigris" if inf.get("verdigris", false) else "Rust"}[layer] as String
		var left := amount(item, layer)
		var word := "gone" if left <= 0.03 else ("light" if left < 0.35 else ("some" if left < 0.7 else "heavy"))
		out.append([name, "%s (%d%% left of %d%%)" % [word, roundi(left * 100.0), roundi(float(start.get(layer, left)) * 100.0)]])
	out.append(["Patina", "kept: %s" % inf["patina"]])
	if inf.has("mech"):
		var m := "untested"
		if FrontierItems.has_kind(String(item["kind"])):
			m = FrontierText.appraisal("not_started")
		for c: Dictionary in item["clues"]:
			if MECH_CLUES.has(c["id"]) and c["id"] in item["found"]:
				m = MECH_CLUES[c["id"]][0]
		if item.get("tried", false) and m == "untested":
			m = String(working(item)[1]).trim_prefix("Mechanism: ").trim_suffix(".")
		if Mechanism.fixed(item):
			m = Mechanism.fixed_text(item)
		elif not ((item.get("repair", {}) as Dictionary).get("done", []) as Array).is_empty():
			m = "under repair (%d of %d steps)" % [(item["repair"]["done"] as Array).size(), Mechanism.steps_of(item).size()]
		out.append([String(inf.get("mech_label", "Works")), m])
	var dmg: Array = []
	for c: Dictionary in item["clues"]:
		if c.get("damage", false) and not c.get("repaired", false) and not MECH_CLUES.has(c["id"]) and c["id"] in item["found"]:
			dmg.append(String(c["text"]).split(":")[0].trim_suffix("."))
	out.append(["Damage", "none found" if dmg.is_empty() else "; ".join(dmg)])
	var orig := "unconfirmed"
	if fake_known:
		orig = "a reproduction"
	else:
		for c: Dictionary in item["clues"]:
			if c["id"] in Items.MARK_IDS and c["id"] in item["found"] and not c.get("fake", false):
				orig = "the maker's mark looks right"
	out.append(["Original", orig])
	return out
