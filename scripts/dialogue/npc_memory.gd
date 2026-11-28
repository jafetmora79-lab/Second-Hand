extends RefCounted
class_name NpcMemory
## Everything the shop remembers about one caller, kept in main.gd's `rep` (and so in the save). Older records, from before any of these
## fields existed, get them filled in by `merge` without losing what they had: the saved game carries straight on.
##
## Story fields:
##  - story_stage: how far their personal story has gone (0 = just met); only ever moves forward.
##  - story_flags: things that have happened in their story ("roof_fixed", "sled_bought", ...), name -> day it happened.
##  - heard: every line of theirs the player has heard, line id -> day; last_heard: per category, the id of the last one.
##  - prev_tx / prev_item: how the last visit went ("bought", "refused", "lowball", "declined", "walked", "fake_exposed", "sold", "robbed",
##    "turned_away") and what it was about.
##  - active_requests / completed_requests: a buyer's standing orders ({"kind" or "cat", "bonus", "from_day", "until_day", "id"}).

const DEFAULT := {
	"visits": 0, "fakes": 0, "robbed": 0, "trust": 50, "rejected": 0, "fair_deals": 0, "lowballs": 0, "fake_exposed": 0,
	"last_day": 0, "rumor_heard": false, "paid_total": 0, "employed": false, "notes": [],
	"story_stage": 0, "story_flags": {}, "heard": {}, "last_heard": {}, "prev_tx": "", "prev_item": "", "prev_day": 0,
	"active_requests": [], "completed_requests": [], "sold_to_them": 0, "bought_from_them": 0, "taught_marks": 0, "talks": 0,
}


## Fills in whatever fields `rec` is missing (in place), and returns it.
static func merge(rec: Dictionary) -> Dictionary:
	rec.merge(DEFAULT.duplicate(true), false)
	return rec


## How they feel about the shop, in words (never a number on screen).
static func relationship(rec: Dictionary) -> String:
	var t := int(rec.get("trust", 50))
	if int(rec.get("robbed", 0)) > 0:
		return "enemy"
	if t >= 75:
		return "friend"
	if t >= 60:
		return "warm"
	if t >= 45:
		return "neutral"
	if t >= 30:
		return "cool"
	return "hostile"


## Notes how this visit ended, for the next one ("You treated me right last time").
static func end_visit(rec: Dictionary, tx: String, item_name: String, day: int) -> void:
	rec["prev_tx"] = tx
	rec["prev_item"] = item_name
	rec["prev_day"] = day


static func set_flag(rec: Dictionary, flag: String, day: int) -> void:
	var f: Dictionary = rec["story_flags"]
	if not f.has(flag):
		f[flag] = day


static func has_flag(rec: Dictionary, flag: String) -> bool:
	return (rec.get("story_flags", {}) as Dictionary).has(flag)


## Moves their story on to `stage` (never back).
static func advance(rec: Dictionary, stage: int) -> void:
	rec["story_stage"] = maxi(int(rec.get("story_stage", 0)), stage)


## Trust as the ledger says it.
static func trust_word(t: int) -> String:
	if t >= 75:
		return "trusts you"
	if t >= 60:
		return "friendly"
	if t >= 45:
		return "wary"
	if t >= 30:
		return "cold"
	return "hostile"


## Where their story stands, for the ledger (only what you could know: their flags, said plainly).
const STORY_WORDS := {
	"recommends": "sends people your way", "cool": "keeps you at arm's length", "contact": "passes you leads", "rival": "a rival now",
	"thanks": "grateful to you", "regret": "wishes she'd kept more", "sled": "got his sled", "find": "checks the marks now",
	"fooled": "got fooled by Tommy", "employed": "works at the lodge", "desperate": "out of work and luck", "wary": "checks everything himself",
	"patron": "speaks for you in Spokane", "burned": "was sold a copy", "moving": "moving down the valley", "stranded": "stuck here by the snow",
}

static func story_words(rec: Dictionary) -> Array:
	var out: Array = []
	for f: String in (rec.get("story_flags", {}) as Dictionary).keys():
		if STORY_WORDS.has(f):
			out.append(STORY_WORDS[f])
	return out
