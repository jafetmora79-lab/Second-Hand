extends RefCounted
class_name FrontierText
## Where the frontier collection's writing is read from. The words themselves live in data files, to be edited there:
##   data/frontier/dialogue/<caller>.json   callers' lines, in the game's dialogue format (DialogueManager merges them in)
##   data/frontier/messages.json            what the bench says about its work
##   data/frontier/expert_insight.json      Expert Insight lines per item and clue (empty: the game's own lines are used)
##   data/frontier/writing.json             names, descriptions, clue texts, task names, the appraisal's restoration wording

const MESSAGES := "res://data/frontier/messages.json"
const INSIGHT := "res://data/frontier/expert_insight.json"
const DIALOGUE := "res://data/frontier/dialogue/%s.json"
const WRITING := "res://data/frontier/writing.json"

static var _messages := {}
static var _insight := {}
static var _writing := {}

static func _read(path: String) -> Dictionary:
	if not ResourceLoader.exists(path):
		return {}
	var j := load(path) as JSON
	return j.data if j != null and j.data is Dictionary else {}

## A caller's frontier lines ([] if they have none).
static func lines(npc: String) -> Array:
	return _read(DIALOGUE % npc).get("lines", [])

## The message named `key`.
static func message(key: String) -> String:
	if _messages.is_empty():
		_messages = _read(MESSAGES)
	return String((_messages.get("messages", {}) as Dictionary).get(key, ""))

## What the bench says when step `id` on `it` is done ("" for a step with no line of its own, such as taking a part off).
static func step_message(it: Dictionary, id: String) -> String:
	if _messages.is_empty():
		_messages = _read(MESSAGES)
	var key := String((_messages.get("steps", {}) as Dictionary).get(id, ""))
	if id == "covering" and String(it.get("skin", "")) in (_messages.get("leather_coverings", []) as Array):
		key = "leather"
	return "" if key == "" else message(key)

## The Expert Insight line written for this clue of this item ("" if none has been written).
static func insight(item_id: String, clue_id: String) -> String:
	if _insight.is_empty():
		_insight = _read(INSIGHT)
	return String(((_insight.get("items", {}) as Dictionary).get(item_id, {}) as Dictionary).get(clue_id, ""))

## A string in writing.json, by its keys ("" if it isn't there).
static func _written(keys: Array) -> String:
	if _writing.is_empty():
		_writing = _read(WRITING)
	var at: Variant = _writing
	for k: String in keys:
		if not at is Dictionary or not (at as Dictionary).has(k):
			return ""
		at = at[k]
	return String(at)

## A family's "name", "metal", "patina" or "restoration_label".
static func family(kind: String, key: String) -> String:
	return _written(["families", kind, key])

## A variant's "name", "maker" or "description".
static func item(item_id: String, key: String) -> String:
	return _written(["items", item_id, key])

## A variant's own clue: "text", or "noticed" (how you'd put it to the seller).
static func clue(item_id: String, clue_id: String, key: String) -> String:
	return _written(["items", item_id, "clues", clue_id, key])

## A fault's "clue", "noticed", "after_repair" or "appraisal" wording.
static func fault(id: String, key: String) -> String:
	return _written(["faults", id, key])

## A bench task's "text" (the repair card) or "uses" (what it costs money for).
static func task(id: String, key: String) -> String:
	return _written(["tasks", id, key])

static func appraisal(key: String) -> String:
	return _written(["appraisal", key])
