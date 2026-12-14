extends RefCounted
class_name DialogueManager
## Chooses what a caller says. Every line lives in data/dialogue/<npc>.json with a unique id, a category, the conditions it needs and
## what it does. For a moment in the game (a greeting, a counter-offer, the answer to something you asked) this picks, from that caller's
## lines in that category whose conditions hold:
##   1. story beats and lines that answer what you did before (higher `priority`) over ordinary ones;
##   2. lines the player has never heard over ones they have;
##   3. a heard line only if it is repeatable and its cooldown (days) is over, and never the same line twice running;
##   4. if nothing qualifies, a plain fallback, so nobody is ever lost for words.
## Story stages only move forward, flags are set once, and what was heard is remembered in the caller's record (and so in the save).
## Its dice are its own (seeded from the game seed, the day and the caller): the shop's economy never feels them.
##
## Conditions ("when"), all optional, all must hold:
##   visits [a,b] (counting this one), day [a,b], week [a,b], trust [a,b], stage [a,b] (their story), flags / not_flags (theirs),
##   events / not_events (on today), happened / not_happened (started by today), weather [...], cat / kind [...] (the piece on the mat),
##   found [...] (clue types found on it: "mark", "good", "damage", "tell"), not_found [...], prev [...] (how the last visit went),
##   rel [...] (relationship word), min / max {record field: n}, town_min / town_max {town field: n}, patience [a,b], ask [a,b],
##   wants [...] (a buyer's wanted categories present in stock: set by the caller of `pick`), others {npc: {field: n}} (someone else's record).
## Effects ("do"): stage n, flag "x", trust n, patience n, cut 0..1 (off the asking price, a seller), raise 0..1 (a buyer's offer),
##   note true (keep it in the ledger), request {...} (a buyer's standing order), town {field: n} (added to the town's tally).

const DIR := "res://data/dialogue/"
const NPCS := ["trapper", "collector", "widow", "kid", "drifter", "collector_b", "decorator", "robber",
	"hiker", "peddler", "craftswoman", "oldwoman", "youngman", "ranger", "teacher"]
const PLACEHOLDERS := ["item", "price", "prev_item", "name", "weather", "maker", "buyer"]

## The plain fallbacks, by category: only used if a caller has nothing at all that fits (the dialogue test fails if any is ever needed).
const FALLBACK := {
	"greet": "Morning.", "ask": "I'd want {price} for this {item}.", "counter": "How about {price}?", "final": "{price}. That's my lowest.",
	"insult": "That's too low.", "accept": "Deal.", "leave": "I'll keep it, then.", "decline": "Suit yourself.", "fake": "Is it? I didn't know.",
	"door_reject": "Another time, then.", "farewell": "Goodbye.", "offer": "I'll give you {price} for the {item}.", "push_up": "{price}, then.",
	"push_last": "{price}, and not a cent more.", "push_walk": "Then I'll look elsewhere.", "sold": "A pleasure.", "empty": "Nothing for me today.",
	"spot_fake": "This one's a reproduction.", "demand": "Open the till.", "flee": "He bolts for the door as the alarm screams.",
	"grab": "He snatches something off a shelf on his way out!", "paid": "He takes the money and goes.", "porch": "Waiting at the door.",
	"tactic_damage": "Fine. {price}.", "tactic_history": "That's all I know about it.", "tactic_margin": "{price}, then.",
	"tactic_maker": "Hm. {price}.", "tactic_story": "Interesting. {price}.", "tactic_rival": "{price}. Final.",
	"browse": "What have you got?", "more": "What else have you got?", "door_answer": "\"Open up.\"", "repeat_demand": "Same as last time.",
}

static var _db := {}


## Every caller's lines and negotiating style, loaded once from data/dialogue.
static func db() -> Dictionary:
	if _db.is_empty():
		for npc: String in NPCS:
			var path := DIR + npc + ".json"
			if not ResourceLoader.exists(path):
				continue
			var j := load(path) as JSON
			if j == null or not (j.data is Dictionary):
				push_warning("dialogue: can't read %s" % path)
				continue
			var d: Dictionary = j.data
			var lines: Array = []
			for e: Dictionary in (d.get("lines", []) as Array) + FrontierText.lines(npc):
				var x := e.duplicate(true)
				x["id"] = "%s.%s" % [npc, String(e["id"])]
				x["npc"] = npc
				lines.append(x)
			_db[npc] = {"lines": lines, "tactics": d.get("tactics", {}), "style": d.get("style", {})}
	return _db


static func lines_of(npc: String, cat: String = "") -> Array:
	var d: Dictionary = db().get(npc, {})
	if cat == "":
		return d.get("lines", [])
	return (d.get("lines", []) as Array).filter(func(e: Dictionary) -> bool: return e["cat"] == cat)


## Does `npc` have words of their own for moment `cat`?
static func has_lines(npc: String, cat: String) -> bool:
	for e: Dictionary in (db().get(npc, {}) as Dictionary).get("lines", []):
		if e.get("cat", "") == cat:
			return true
	return false

static func tactic(npc: String, kind: String) -> Dictionary:
	return ((db().get(npc, {}) as Dictionary).get("tactics", {}) as Dictionary).get(kind, {})


static func style(npc: String) -> Dictionary:
	return (db().get(npc, {}) as Dictionary).get("style", {})


## The dice for one moment: the same game, day, caller and moment give the same choice (tests are reproducible), and the shop's own
## dice are never touched.
static func dice(ctx: Dictionary, npc: String, salt: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|%d|%s|%s|%d" % [int(ctx.get("seed", 0)), int(ctx.get("day", 1)), npc, salt, int(ctx.get("turn", 0))])
	return r


static func _in(v: float, rng_: Array) -> bool:
	return v >= float(rng_[0]) and v <= float(rng_[1])


## True if every condition of `e` holds for this caller (`rec`) at this moment (`ctx`).
static func eligible(e: Dictionary, rec: Dictionary, ctx: Dictionary) -> bool:
	var w: Dictionary = e.get("when", {})
	if w.is_empty():
		return true
	var day := int(ctx.get("day", 1))
	if w.has("visits") and not _in(int(rec.get("visits", 0)), w["visits"]):
		return false
	if w.has("day") and not _in(day, w["day"]):
		return false
	if w.has("week") and not _in(TownEvents.week(day), w["week"]):
		return false
	if w.has("trust") and not _in(int(rec.get("trust", 50)), w["trust"]):
		return false
	if w.has("stage") and not _in(int(rec.get("story_stage", 0)), w["stage"]):
		return false
	if w.has("patience") and not _in(int(ctx.get("patience", 0)), w["patience"]):
		return false
	if w.has("ask") and not _in(int(ctx.get("price", 0)), w["ask"]):
		return false
	var flags: Dictionary = rec.get("story_flags", {})
	for f: String in w.get("flags", []):
		if not flags.has(f):
			return false
	for f: String in w.get("not_flags", []):
		if flags.has(f):
			return false
	var events: Array = ctx.get("events", [])
	for ev: String in w.get("events", []):
		if not ev in events:
			return false
	for ev: String in w.get("not_events", []):
		if ev in events:
			return false
	var happened: Array = ctx.get("happened", [])
	for ev: String in w.get("happened", []):
		if not ev in happened:
			return false
	for ev: String in w.get("not_happened", []):
		if ev in happened:
			return false
	if w.has("weather") and not String(ctx.get("weather", "")) in w["weather"]:
		return false
	if w.has("cat") and not String(ctx.get("item_cat", "")) in w["cat"]:
		return false
	if w.has("kind") and not String(ctx.get("item_kind", "")) in w["kind"]:
		return false
	if w.has("restored") and bool(ctx.get("restored", false)) != bool(w["restored"]):
		return false
	for k: String in w.get("repaired", []):
		if not k in (ctx.get("repaired", []) as Array):
			return false
	var found: Array = ctx.get("found", [])
	for k: String in w.get("found", []):
		if not k in found:
			return false
	for k: String in w.get("not_found", []):
		if k in found:
			return false
	if w.has("prev") and not String(rec.get("prev_tx", "")) in w["prev"]:
		return false
	if w.has("rel") and not NpcMemory.relationship(rec) in w["rel"]:
		return false
	var mins: Dictionary = w.get("min", {})
	for k: String in mins.keys():
		if _num(rec.get(k, 0)) < float(mins[k]):
			return false
	var maxs: Dictionary = w.get("max", {})
	for k: String in maxs.keys():
		if _num(rec.get(k, 0)) > float(maxs[k]):
			return false
	var town: Dictionary = ctx.get("town", {})
	var tmin: Dictionary = w.get("town_min", {})
	for k: String in tmin.keys():
		if float(town.get(k, 0)) < float(tmin[k]):
			return false
	var tmax: Dictionary = w.get("town_max", {})
	for k: String in tmax.keys():
		if float(town.get(k, 0)) > float(tmax[k]):
			return false
	if w.has("wants") and not bool(ctx.get("has_wanted", false)):
		return false
	var others: Dictionary = w.get("others", {})
	var all_recs: Dictionary = ctx.get("rep", {})
	for npc: String in others.keys():
		var orec: Dictionary = all_recs.get(npc, {})
		var need: Dictionary = others[npc]
		for k: String in need.keys():
			if k == "flags":
				for f: String in need[k]:
					if not (orec.get("story_flags", {}) as Dictionary).has(f):
						return false
			elif _num(orec.get(k, 0)) < float(need[k]):
				return false
	return true


## A record field as a number: lists (requests) count their entries, true/false are 1/0.
static func _num(v: Variant) -> float:
	if v is Array:
		return float((v as Array).size())
	if v is Dictionary:
		return float((v as Dictionary).size())
	if v is bool:
		return 1.0 if v else 0.0
	return float(v)


## Whether a heard line may be said again now.
static func _ready_again(e: Dictionary, rec: Dictionary, day: int) -> bool:
	var heard: Dictionary = rec.get("heard", {})
	if not heard.has(e["id"]):
		return true
	if not bool(e.get("repeat", false)):
		return false
	return day - int(heard[e["id"]]) >= int(e.get("cooldown", 3))


## The line `npc` says in category `cat` now, or {} if they have none that fits (callers then use `FALLBACK`). With `mark` (the default)
## it is remembered as heard and its effects on the record (stage, flags, trust, notes) are applied; effects on the deal (patience,
## price) are left for the game to apply from the returned entry's "do".
static func pick(npc: String, cat: String, rec: Dictionary, ctx: Dictionary, mark: bool = true, salt: String = "") -> Dictionary:
	var day := int(ctx.get("day", 1))
	var last: String = (rec.get("last_heard", {}) as Dictionary).get(cat, "")
	var pool: Array = []
	for e: Dictionary in lines_of(npc, cat):
		if e["id"] == last and lines_of(npc, cat).size() > 1:
			continue
		if not _ready_again(e, rec, day):
			continue
		if eligible(e, rec, ctx):
			pool.append(e)
	if pool.is_empty() and cat in NEEDED:
		pool = _worn_lines(npc, cat, rec, ctx, last)
	if pool.is_empty():
		return {}
	var heard: Dictionary = rec.get("heard", {})
	var best := -999
	for e: Dictionary in pool:
		var p := int(e.get("priority", 0)) * 10 + (1 if not heard.has(e["id"]) else 0)
		best = maxi(best, p)
	var top := pool.filter(func(e: Dictionary) -> bool: return int(e.get("priority", 0)) * 10 + (1 if not heard.has(e["id"]) else 0) == best)
	var r := dice(ctx, npc, cat + salt)
	var chosen: Dictionary = top[r.randi() % top.size()]
	if mark:
		remember(chosen, rec, day)
	var out := chosen.duplicate(true)
	out["say"] = fill(String(chosen["text"]), ctx)
	return out


## The moments the game always needs a line for (an aside, a request or a choice can simply not happen).
const NEEDED := ["greet", "ask", "counter", "final", "insult", "accept", "leave", "decline", "fake", "porch", "door_reject", "door_answer",
	"tactic_damage", "tactic_history", "tactic_margin", "tactic_maker", "tactic_story", "tactic_rival", "tactic_mechanism", "sore_damage", "sore_history", "sore_margin", "sore_maker", "sore_story", "sore_rival", "browse", "more", "empty", "offer",
	"push_up", "push_last", "push_walk", "sold", "spot_fake", "farewell", "demand", "repeat_demand", "flee", "grab", "paid"]

## When every fitting line has been heard lately: the one heard longest ago that still fits (a repeatable line before a story beat,
## never a beat that moves a story or sets a flag, never the last thing they said), so they speak in their own voice, not a fallback.
static func _worn_lines(npc: String, cat: String, rec: Dictionary, ctx: Dictionary, last: String) -> Array:
	var heard: Dictionary = rec.get("heard", {})
	var best: Array = []
	var best_key := INF
	for e: Dictionary in lines_of(npc, cat):
		if e["id"] == last or not eligible(e, rec, ctx):
			continue
		var d: Dictionary = e.get("do", {})
		if d.has("stage") or d.has("flag") or d.has("request") or d.has("standing"):
			continue
		var key := float(heard.get(e["id"], 0)) + (0.0 if bool(e.get("repeat", false)) else 0.5)
		if key < best_key:
			best_key = key
			best = [e]
		elif key == best_key:
			best.append(e)
	if best.is_empty() and last != "":
		for e: Dictionary in lines_of(npc, cat):         ## only the line they said last time fits: better that than a stranger's words
			if e["id"] == last and eligible(e, rec, ctx) and not (e.get("do", {}) as Dictionary).has("stage"):
				best = [e]
	var out: Array = []
	for e: Dictionary in best:
		var x := e.duplicate()
		x["priority"] = 0
		out.append(x)
	return out


## Remembers a line as heard and applies its effects on the caller's record.
static func remember(e: Dictionary, rec: Dictionary, day: int) -> void:
	NpcMemory.merge(rec)
	(rec["heard"] as Dictionary)[e["id"]] = day
	(rec["last_heard"] as Dictionary)[e["cat"]] = e["id"]
	var d: Dictionary = e.get("do", {})
	if d.has("stage"):
		NpcMemory.advance(rec, int(d["stage"]))
	if d.has("flag"):
		NpcMemory.set_flag(rec, String(d["flag"]), day)
	if d.has("trust"):
		rec["trust"] = clampi(int(rec.get("trust", 50)) + int(d["trust"]), 0, 100)
	if bool(d.get("note", false)):
		var notes: Array = rec["notes"]
		var t := String(e["text"])
		if not t in notes and not t.contains("{"):
			notes.append(t)


## Fills {item}, {price}, ... from the moment. Unknown names are left as they are (the dialogue test catches them).
static func fill(text: String, ctx: Dictionary) -> String:
	var t := text
	if t.contains("{item}"):
		t = t.replace("{item}", String(ctx.get("item_name", "piece")).to_lower())
	if t.contains("{price}"):
		t = t.replace("{price}", "$%d" % int(ctx.get("price", 0)))
	if t.contains("{prev_item}"):
		t = t.replace("{prev_item}", String(ctx.get("prev_item", "piece")).to_lower())
	if t.contains("{weather}"):
		t = t.replace("{weather}", String(ctx.get("weather", "snow")))
	if t.contains("{maker}"):
		t = t.replace("{maker}", String(ctx.get("maker", "the maker")))
	if t.contains("{buyer}"):
		t = t.replace("{buyer}", String(ctx.get("buyer", "a buyer")))
	if t.contains("{name}"):
		t = t.replace("{name}", String(ctx.get("name", "")))
	return t


## The line for `cat`, or the plain fallback (filled) if the caller has none: always something to say.
static func say(npc: String, cat: String, rec: Dictionary, ctx: Dictionary, salt: String = "") -> Dictionary:
	var e := pick(npc, cat, rec, ctx, true, salt)
	if e.is_empty():
		e = {"id": "", "cat": cat, "text": FALLBACK.get(cat, "..."), "do": {}}
		e["say"] = fill(String(e["text"]), ctx)
		e["fallback"] = true
	return e


## Up to three things the player can say to a seller who has just put something on the mat: one about them ("them"), one about the
## piece ("item"), one about the price ("price"), each from the caller's own lines for this moment, each asked at most once a visit.
## Returns entries with "player" (what you say) and the slot; nothing is marked heard until one is chosen.
static func choices(npc: String, rec: Dictionary, ctx: Dictionary, used: Array) -> Array:
	var out: Array = []
	for slot: String in ["them", "item", "price"]:
		if slot in used:
			continue
		var e := pick(npc, slot, rec, ctx, false)
		if not e.is_empty() and String(e.get("player", "")) != "":
			e["slot"] = slot
			e["player_say"] = fill(String(e["player"]), ctx)
			out.append(e)
	return out


## Problems with the dialogue data, for the test: missing ids, duplicate ids, unknown placeholders, choices without a player line,
## unknown categories, and callers with too few lines in a category the game needs.
static func validate() -> Array:
	var problems: Array = []
	var seen := {}
	var known_cats := ["greet", "ask", "them", "item", "price", "counter", "final", "insult", "accept", "leave", "decline", "fake", "damage",
		"tactic_damage", "tactic_history", "tactic_margin", "tactic_maker", "tactic_story", "tactic_rival", "tactic_mechanism", "sore_damage", "sore_history", "sore_margin", "sore_maker", "sore_story", "sore_rival", "aside", "porch", "door_reject",
		"farewell", "offer", "browse", "push_up", "push_last", "push_walk", "sold", "empty", "spot_fake", "request", "demand", "flee", "grab",
		"paid", "repeat_demand", "door_answer", "more",
		"frontier_intro", "frontier_request", "frontier_observe", "frontier_haggle", "frontier_restored", "frontier_mended"]
	var re := RegEx.new()
	re.compile("\\{([a-z_]+)\\}")
	for npc: String in NPCS:
		if not db().has(npc):
			problems.append("%s: no dialogue file" % npc)
			continue
		for e: Dictionary in lines_of(npc):
			var id := String(e.get("id", ""))
			if id == "" or id.ends_with("."):
				problems.append("%s: a line without an id" % npc)
			if seen.has(id):
				problems.append("%s: duplicate id" % id)
			seen[id] = true
			if not String(e.get("cat", "")) in known_cats:
				problems.append("%s: unknown category %s" % [id, e.get("cat", "")])
			for m in re.search_all(String(e.get("text", "")) + " " + String(e.get("player", ""))):
				if not m.get_string(1) in PLACEHOLDERS:
					problems.append("%s: unknown placeholder {%s}" % [id, m.get_string(1)])
			if String(e.get("cat", "")) in ["them", "item", "price"] and String(e.get("player", "")) == "":
				problems.append("%s: a choice without the player's line" % id)
			if String(e.get("text", "")).strip_edges() == "":
				problems.append("%s: empty line" % id)
	return problems
