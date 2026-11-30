extends RefCounted
class_name Restore
## What can be done to a piece with the equipment that has actually been delivered. It only reads the repair steps (Mechanism), the
## condition layers (Condition) and the catalogue (Craft); it never marks anything done. Steps keep their order, so a step that needs
## a tool you haven't got holds back those after it, and cleaning goes on layer by layer with whatever tools there are.

const NONE := "Further restoration requires additional equipment."
const CLEAN_ENOUGH := 0.03
const LAYER_TOOL := {"corrosion": "rust_brush", "tarnish": "cloth", "dirt": "soft_brush"}

## The layer to clean next with an owned tool, [layer, tool] ([] if none).
static func cleaning(it: Dictionary, tools: Array) -> Array:
	for layer: String in ["corrosion", "tarnish", "dirt"]:
		if layer in Condition.layers(it) and Condition.amount(it, layer) > CLEAN_ENOUGH and LAYER_TOOL[layer] in tools:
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
	if s.has("tool") and not String(s["tool"]) in tools:
		return {}
	return s

## True if there's anything at all to do to the piece now.
static func actionable(it: Dictionary, tools: Array, craft: Craft) -> bool:
	if tools.is_empty():
		return false
	return not cleaning(it, tools).is_empty() or not step(it, tools, craft).is_empty()

## True if the piece still wants work, whether or not it can be done now.
static func unfinished(it: Dictionary) -> bool:
	for layer: String in Condition.layers(it):
		if it.has("as_found") and Condition.amount(it, layer) > CLEAN_ENOUGH:
			return true
	if not it.has("as_found") and float(it.get("grime", 0.0)) > 0.0:
		return true
	return it.has("repair") and not Mechanism.next_step(it).is_empty()
