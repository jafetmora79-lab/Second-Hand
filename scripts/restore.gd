extends RefCounted
class_name Restore
## What can be done to a piece with the equipment that has actually been delivered. It only reads the repair steps (Mechanism), the
## condition layers (Condition) and the catalogue (Craft); it never marks anything done. Steps keep their order, so a step that needs
## a tool you haven't got holds back those after it, and cleaning goes on layer by layer with whatever tools there are.

const NONE := "Further restoration requires additional equipment."
const CLEAN_ENOUGH := 0.03
const BRUSH_LEAVES := 0.43                  ## the share of the as-found dirt the soft brush can't lift anywhere it goes
const HAZE := 0.5                           ## ... and the share left, over the whole piece, at which the cloth takes over (the gap is
                                            ## for the nooks a brush misses)
const LAYER_TOOL := {"corrosion": "rust_brush", "tarnish": "cloth", "dirt": "soft_brush"}

## The layer to clean next with an owned tool, [layer, tool] ([] if none).
static func cleaning(it: Dictionary, tools: Array) -> Array:
	for layer: String in ["corrosion", "tarnish", "dirt"]:
		if layer in Condition.layers(it) and Condition.amount(it, layer) > CLEAN_ENOUGH and LAYER_TOOL[layer] in tools:
			if layer == "dirt" and "cloth" in tools and dirt_share(it) <= HAZE:
				return [layer, "cloth"]                      ## the brush takes the loose grime and leaves a haze: the cloth finishes it
			return [layer, LAYER_TOOL[layer]]
	return []

## The repair step that can be worked on now ({} if there is none: all done, a tool missing, or precision work without its kit).
## A cleaning step counts while some of what it asks for can still be cleaned.
static func step(it: Dictionary, tools: Array, craft: Craft) -> Dictionary:
	var s := Mechanism.next_step(it)
	if s.is_empty():
		return {}
	if s.has("kit") and not craft.legacy and not String(s["kit"]) in craft.delivered:    ## (a task that waits for a later kit)
		return {}
	if String(s["kind"]) == "clean":
		if s.has("meshes"):
			return s if "soft_brush" in tools else {}
		return s if not cleaning(it, tools).is_empty() else {}
	if not craft.allows(it):
		return {}
	if s.has("tool") and String(s["tool"]) != "" and not String(s["tool"]) in tools:
		return {}              ## ("" is the hands: always there)
	return s

## True if there's anything at all to do to the piece now.
static func actionable(it: Dictionary, tools: Array, craft: Craft) -> bool:
	if tools.is_empty():
		return false
	if not cleaning(it, tools).is_empty():
		return true
	var s := step(it, tools, craft)
	return not s.is_empty() and _whole_job(it, s, tools, craft)

## A repair is only worth fetching a piece for if all of it can be done now: taking a part off by hand when the oil or the pliers
## that put it right are not yet delivered would leave the piece worse off, and nothing to do with it.
static func _whole_job(it: Dictionary, s: Dictionary, tools: Array, craft: Craft) -> bool:
	if not s.has("fault"):
		return true
	var done: Array = (it.get("repair", {}) as Dictionary).get("done", [])
	for t: Dictionary in Mechanism.steps_of(it):
		if t.get("fault", "") != s["fault"] or t["id"] in done:
			continue
		if t.has("kit") and not craft.legacy and not String(t["kit"]) in craft.delivered:
			return false
		if t.has("tool") and String(t["tool"]) != "" and not String(t["tool"]) in tools:
			return false
	return true

## How many repair tasks can be worked through now, one after another, with these tools (cleaning not counted).
static func doable(it: Dictionary, tools: Array, craft: Craft) -> int:
	if Mechanism.next_step(it).is_empty() or tools.is_empty():
		return 0
	var done: Array = (it.get("repair", {}) as Dictionary).get("done", [])
	var n := 0
	for s: Dictionary in Mechanism.steps_of(it):
		if s["id"] in done or String(s.get("kind", "")) == "clean":
			continue
		if (s.has("kit") and not craft.legacy and not String(s["kit"]) in craft.delivered) or not craft.allows(it) \
				or (s.has("tool") and String(s["tool"]) != "" and not String(s["tool"]) in tools):
			break
		n += 1
	return n

## The bench's cleaning bar, 0..1, of the cleaning these tools can do: 100% once it is done. New tools open more to do.
static func clean_share(it: Dictionary, tools: Array) -> float:
	var total := 0.0
	var gone := 0.0
	var start: Dictionary = it.get("cond0", {})
	for layer: String in Condition.layers(it):
		if not LAYER_TOOL[layer] in tools:
			continue
		var left := Condition.amount(it, layer)
		var s := maxf(float(start.get(layer, left)), left)
		total += s
		gone += s - (0.0 if left <= CLEAN_ENOUGH else left)
	return 1.0 if total <= 0.0 else clampf(gone / total, 0.0, 1.0)

## How much of the dirt it came in with is still on it, 0..1.
static func dirt_share(it: Dictionary) -> float:
	var left := Condition.amount(it, "dirt")
	var start := maxf(float((it.get("cond0", {}) as Dictionary).get("dirt", left)), left)
	return 0.0 if start <= 0.0 else left / start

## The repair bar, 0..1, or -1 while there is no repair these tools can carry on.
static func repair_share(it: Dictionary, tools: Array, craft: Craft) -> float:
	var left := doable(it, tools, craft)
	if left == 0:
		return -1.0
	var done: Array = (it.get("repair", {}) as Dictionary).get("done", [])
	var mended := Mechanism.steps_of(it).filter(func(s: Dictionary) -> bool: return s["id"] in done and String(s.get("kind", "")) != "clean").size()
	return float(mended) / float(mended + left)

## True if the piece still wants work, whether or not it can be done now.
static func unfinished(it: Dictionary) -> bool:
	for layer: String in Condition.layers(it):
		if it.has("as_found") and Condition.amount(it, layer) > CLEAN_ENOUGH:
			return true
	if not it.has("as_found") and float(it.get("grime", 0.0)) > 0.0:
		return true
	return it.has("repair") and not Mechanism.next_step(it).is_empty()
