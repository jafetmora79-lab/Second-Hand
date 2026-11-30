extends RefCounted
class_name FrontierText
## Where the frontier collection's writing is read from. The words themselves live in data files, to be edited there:
##   data/frontier/dialogue/<caller>.json   callers' lines, in the game's dialogue format (DialogueManager merges them in)
##   data/frontier/messages.json            what the bench says about its work
##   data/frontier/expert_insight.json      Expert Insight lines per item and clue (empty: the game's own lines are used)

const MESSAGES := "res://data/frontier/messages.json"
const INSIGHT := "res://data/frontier/expert_insight.json"
const DIALOGUE := "res://data/frontier/dialogue/%s.json"

static var _messages := {}
static var _insight := {}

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
