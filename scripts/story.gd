extends RefCounted
class_name Story
## The Harlan affair: the one lightweight narrative controller. It holds no nodes. main.gd asks it each morning who of the story is due
## (plan), what they say and what can be answered (open / answer), and tells it what happened to the five Harlan pieces. Everything it
## knows is in `state`, which goes into the save as it is.
##
## In 1948 Richard Harlan, deep in debt, had five of his father's antiques copied; Victor Mercer, appraiser, vouched for the copies; the
## real ones were sold and a burglary staged for the insurance. Arthur Vale, who worked for the family and noticed, took the blame. In
## 1956 Richard dies, the estate is sold off, and the pieces turn up in a mountain town where a new dealer used to work for Mercer.

const LAST_DAY := 21
const PER_DAY := 2                 ## story callers in one day, at most
const CATEGORIES := ["provenance", "substitution", "fraud", "mercer"]
const CATEGORY_NAMES := {"provenance": "Provenance", "substitution": "Substitution", "fraud": "Burglary and insurance claim",
	"mercer": "Mercer's involvement"}
const SILENCE_PAY := 600           ## Mercer's price for forgetting what you've seen
const ARRANGEMENT_PAY := 300       ## ...or for a standing arrangement: this now,
const ARRANGEMENT_DAILY := 75      ## ...and this every morning after
const OFFER_TIMES := 2.5           ## the private buyer pays this many times a piece's value
const OFFER_CAP := 600

## The five pieces: the kind (an existing model), who brings it, the days it can turn up, and the one detail that matters.
const ITEMS := {
	"box": {"kind": "music_box", "seller": "trapper", "from": 1, "to": 12, "source": "box_inscription",
		"hello": "Found this among my brother's things. Doesn't play much of a tune anymore, but I reckon it's worth something.",
		"clue": {"id": "dedication", "from": "back", "at": Vector2(0.05, 0.12), "part": "engraving", "title": "Dedication", "tex": "music_box/dedication_plate", "w": 0.052,
			"text": "A little brass plate: \"To Edward, Christmas 1931. E.H.\""}},
	"watch": {"kind": "pocket_watch", "seller": "widow", "from": 3, "to": 11, "source": "watch_serial",
		"hello": "My husband kept everything. This was in his desk, wrapped up with some papers.",
		"clue": {"id": "serial", "from": "back", "at": Vector2(-0.05, 0.2), "part": "engraving", "title": "Movement serial", "tex": "pocket_watch/serial_18472", "w": 0.04,
			"text": "Stamped on the movement: No. 18472."}},
	"compass": {"kind": "compass", "seller": "trapper", "from": 5, "to": 14, "source": "compass_gift",
		"hello": "Picked this up at that estate sale down the valley. Good brass, that.",
		"clue": {"id": "gift", "from": "bottom", "at": Vector2(0.0, -0.4), "part": "engraving", "title": "Presentation", "tex": "compass/arthur_vale", "w": 0.066,
			"text": "\"For Arthur Vale, with the gratitude of E. Harlan, 1946.\""}},
	"camera": {"kind": "camera", "seller": "kid", "from": 6, "to": 14, "source": "camera_photo",
		"hello": "Look what was in the bin behind the auction cart! Dad says it's junk. Is it junk?",
		"clue": {"id": "photo", "from": "right", "at": Vector2(-0.1, -0.35), "part": "photo", "title": "A photograph",
			"text": "A developed photograph tucked behind the bellows: the Harlan pieces being packed into crates. The date on the calendar behind is a week before the burglary."}},
	"clock": {"kind": "carriage_clock", "seller": "widow", "from": 10, "to": 18, "source": "clock_receipt",
		"hello": "I've been sorting through his things. Thought some of this might be worth something.",
		"clue": {"id": "receipt", "from": "bottom", "at": Vector2(0.0, 0.45), "part": "paper", "title": "A hidden receipt",
			"text": "Folded flat under a loose plate in the base: a receipt to V. Mercer \"for authentication of five replacements\", signed R. Harlan and V. Mercer."}},
}

## Every piece of evidence: its category and what the ledger says.
const SOURCES := {
	"box_inscription": ["provenance", "The music box is engraved \"To Edward, Christmas 1931. E.H.\", as listed in the Harlan estate inventory."],
	"buyer_report": ["provenance", "The music box's new owner found a plate on it: \"To Edward, Christmas 1931\". It was Edward Harlan's."],
	"watch_serial": ["substitution", "The Harlan watch you handled is No. 18472. Mercer's appraisal, in your old auction house notes, gives a different serial for \"the original\"."],
	"vale_report": ["substitution", "Miss Vale's watchmaker's report: the watch insured as Edward Harlan's is not the one Mercer described. The serials differ."],
	"camera_photo": ["fraud", "A photograph shows the \"stolen\" pieces being crated a week before the burglary."],
	"toby_photo": ["fraud", "Toby's find: a photograph of the \"stolen\" pieces being crated a week before the burglary."],
	"compass_gift": ["fraud", "A compass listed as stolen was Edward Harlan's gift to Arthur Vale in 1946. The theft list was padded."],
	"vale_family": ["fraud", "Arthur Vale's letter home, 1948: \"They have put my own compass on the list of stolen goods.\""],
	"clock_receipt": ["mercer", "A receipt, signed by Richard Harlan and Victor Mercer, paying Mercer to vouch for five replacements."],
	"holt_records": ["mercer", "Mr. Holt's carbon copies: Richard Harlan's payment to V. Mercer, \"for five certificates\"."],
}

## Letters and newspapers. They stay in the ledger once they've come.
const POST := {
	"paper_estate": {"title": "THE VALLEY COURIER, 1956", "kind": "paper",
		"text": "HARLAN ESTATE TO BE LIQUIDATED\n\nFollowing the death of Richard Harlan, remaining household possessions and private property are being distributed and sold."},
	"paper_theft": {"title": "A CUTTING FROM 1948", "kind": "paper",
		"text": "VALUABLE ANTIQUES MISSING FROM HARLAN ESTATE\n\nAuthorities are investigating the disappearance of several valuable objects from the Harlan residence. A former estate employee has been questioned. The collection was reportedly insured for a considerable sum."},
	"letter_rep": {"title": "A letter, unsigned", "kind": "letter",
		"text": "Dear Proprietor,\nI represent a private collector interested in articles formerly belonging to the Harlan estate.\nShould any such pieces come into your possession, my client is prepared to offer considerably more than their market value.\nDiscretion would be appreciated.\n— A private representative"},
	"letter_vale": {"title": "A letter from Miss Vale", "kind": "letter",
		"text": "I owe you an explanation.\nMy father worked for the Harlan family. He was an honest man, although the newspapers would have had you believe otherwise.\nIf you find anything connected to the estate, please speak to me before selling it.\nI cannot promise you a fortune. Only the truth.\n— Miss Vale"},
	"letter_mercer": {"title": "A letter from Victor Mercer", "kind": "letter",
		"text": "My dear colleague,\nWord of your new enterprise has reached me. I always suspected you would eventually strike out on your own.\nI have business in the area and intend to pay you a visit.\nPerhaps we can help one another, just as we did in the old days.\n— Victor Mercer"},
	"letter_report": {"title": "Miss Vale: a watchmaker's report", "kind": "letter", "source": "vale_report",
		"text": "I asked a watchmaker in the county seat about the watch the insurers paid for. Its serial is not the one in Mr. Mercer's appraisal. I enclose his report. You'd know what that means better than I.\n— Miss Vale"},
	"letter_family": {"title": "Miss Vale: her father's letter", "kind": "letter", "source": "vale_family",
		"text": "I have kept this eight years. My father wrote it the week he was questioned: \"They have put my own compass on the list of stolen goods. Mr. Harlan gave it to me himself.\"\n— Miss Vale"},
	"paper_questions": {"title": "THE VALLEY COURIER", "kind": "paper",
		"text": "QUESTIONS RESURFACE OVER 1948 BURGLARY\n\nCounty authorities are reviewing information concerning the disappearance of the Harlan collection. Residents possessing relevant documents or merchandise are encouraged to contact the sheriff's office."},
	"paper_reopened": {"title": "THE VALLEY COURIER", "kind": "paper",
		"text": "EIGHT-YEAR HARLAN MYSTERY REOPENED\n\nNew evidence supplied by a local antique dealer has prompted authorities to reopen their investigation into the Harlan estate. Investigators are examining allegations of fraudulent appraisals and insurance claims."},
}

## Who calls, and when. Order is priority. `if`: a condition below ("" always).
const VISITS := [
	{"id": "mercer_final", "npc": "mercer", "from": 18, "to": 21, "if": "mercer_wants"},
	{"id": "reed_word", "npc": "sheriff", "from": 1, "to": 999, "if": "sent_word"},
	{"id": "reed_intro", "npc": "sheriff", "from": 2, "to": 8, "if": ""},
	{"id": "mercer_first", "npc": "mercer", "from": 10, "to": 17, "if": "involved"},
	{"id": "reed_final", "npc": "sheriff", "from": 17, "to": 21, "if": "unsubmitted"},
	{"id": "buyer_report", "npc": "", "from": 3, "to": 21, "if": "box_sold"},
	{"id": "amos_news", "npc": "trapper", "from": 8, "to": 17, "if": "box_elsewhere"},
	{"id": "vale_interest", "npc": "collector", "from": 3, "to": 10, "if": "vale_curious"},
	{"id": "stranger_ask", "npc": "drifter", "from": 4, "to": 8, "if": ""},
	{"id": "vale_father", "npc": "collector", "from": 9, "to": 16, "if": "vale_open"},
	{"id": "reed_info", "npc": "sheriff", "from": 9, "to": 15, "if": "involved"},
	{"id": "stranger_offer", "npc": "drifter", "from": 8, "to": 14, "if": "holding"},
	{"id": "stranger_again", "npc": "drifter", "from": 15, "to": 20, "if": "holding"},
	{"id": "holt_records", "npc": "widow", "from": 15, "to": 20, "if": "needs_mercer"},
	{"id": "toby_photo", "npc": "kid", "from": 15, "to": 20, "if": "needs_photo"},
]
const MAIL := [
	{"id": "paper_estate", "from": 2, "to": 21, "if": ""},
	{"id": "paper_theft", "from": 3, "to": 21, "if": "involved"},
	{"id": "letter_rep", "from": 6, "to": 14, "if": "involved"},
	{"id": "letter_vale", "from": 8, "to": 16, "if": "vale_open"},
	{"id": "letter_mercer", "from": 9, "to": 15, "if": "involved"},
	{"id": "letter_family", "from": 11, "to": 20, "if": "needs_family"},
	{"id": "letter_report", "from": 13, "to": 20, "if": "needs_report"},
	{"id": "paper_questions", "from": 12, "to": 20, "if": "stirred"},
]

const ENDINGS := {
	"honest": ["An Honest Living", "Three weeks ago, I came here hoping to leave my old life behind. Funny how the past finds its way back to you. I'm not sure I've made a fortune. But for the first time in years, everything behind this counter belongs to me. Including my conscience."],
	"silence": ["Worth a Fortune", "The rent is paid. The shelves are full. For the first time in months, I don't have to worry about tomorrow. Strange how something can cost so much without taking a single dollar from your pocket."],
	"dirty": ["Dirty Money", "Business has been good. Better than I ever imagined. Some customers don't ask for receipts, and some merchandise comes without a history. I suppose every successful business has its regulars."],
	"unfinished": ["An Unfinished Story", "There are still questions I can't answer. Perhaps the truth is sitting on someone's shelf, waiting for another pair of eyes."],
	"quiet": ["The Quiet Life", "Three weeks in the mountains. I've learned a few names, made a few mistakes and sold a few things I probably should have kept. It's not a bad life."],
}

var state := fresh()

static func fresh() -> Dictionary:
	var items := {}
	for id: String in ITEMS:
		items[id] = {"where": "unissued", "value": 0, "to": "", "day": 0, "log": []}
	return {"on": true, "items": items, "found": [], "submitted": [], "done": {}, "refused": {}, "mail": [], "read": 0,
		"deal": "", "met_mercer": false, "conclusion": "", "send_word": false, "epilogue": false}

## From a save's "story" entry. A week saved before the story existed picks it up from today, with nothing it hasn't been told; one
## already past the last day goes without it.
func load_state(d: Dictionary, day: int) -> void:
	state = fresh()
	if d.is_empty():
		state["on"] = day <= LAST_DAY
		return
	for k: String in d:
		state[k] = d[k]
	for id: String in ITEMS:
		if not (state["items"] as Dictionary).has(id):
			state["items"][id] = {"where": "unissued", "value": 0, "to": "", "day": 0, "log": []}

func on() -> bool:
	return bool(state["on"])

func over() -> bool:
	return String(state["conclusion"]) != ""

# ---- the pieces ----------------------------------------------------------------------------------------------------------------------

func where(id: String) -> String:
	return String(state["items"][id]["where"])

func held() -> Array:
	return ITEMS.keys().filter(func(id: String) -> bool: return where(id) == "owned")

## The piece itself, genuine, with its one extra detail.
func make_item(id: String, rng: RandomNumberGenerator) -> Dictionary:
	var spec: Dictionary = ITEMS[id]
	var it := Items.make(String(spec["kind"]), rng, 0.0, 0)
	var clue: Dictionary = (spec["clue"] as Dictionary).duplicate()
	clue["pos"] = Vector3.ZERO
	clue["story"] = id
	(it["clues"] as Array).append(clue)
	it["story"] = id
	state["items"][id]["value"] = int(it["value"])
	return it

## Records what became of a piece: "offered", "owned", "sold", "mercer" (he has it back), "stolen" or "elsewhere" (never bought).
func moved(id: String, to_where: String, day: int, to: String = "", price: int = 0) -> void:
	if not ITEMS.has(id):
		return
	var r: Dictionary = state["items"][id]
	r["where"] = to_where
	r["to"] = to
	r["day"] = day
	(r["log"] as Array).append({"day": day, "what": to_where, "to": to, "price": price})

## A piece was looked at: if its detail has now been found, the evidence is recorded (once). Returns the new source id, or "".
func looked(it: Dictionary) -> String:
	if not on() or not it.has("story"):
		return ""
	var spec: Dictionary = ITEMS[it["story"]]
	if not String(spec["clue"]["id"]) in (it.get("found", []) as Array):
		return ""
	return String(spec["source"]) if gain(String(spec["source"])) else ""

func gain(source: String) -> bool:
	if source in state["found"]:
		return false
	(state["found"] as Array).append(source)
	return true

func has_category(cat: String, list: String = "found") -> bool:
	return (state[list] as Array).any(func(s: String) -> bool: return SOURCES[s][0] == cat)

## Hands Reed everything found so far.
func submit() -> int:
	var n := 0
	for s: String in state["found"]:
		if not s in state["submitted"]:
			(state["submitted"] as Array).append(s)
			n += 1
	state["send_word"] = false
	return n

func case_made() -> bool:
	return CATEGORIES.all(func(c: String) -> bool: return has_category(c, "submitted"))

func unsubmitted() -> bool:
	return String(state["deal"]) == "" and (state["found"] as Array).any(func(s: String) -> bool: return not s in state["submitted"])

## Reed has called in person at least once (so he has told you he's the one to bring it to).
func reed_met() -> bool:
	return ["reed_intro", "reed_info", "reed_final"].any(func(k: String) -> bool: return (state["done"] as Dictionary).has(k) and int((state["refused"] as Dictionary).get(k, 0)) < 2)

## Word can only be sent to a sheriff you've met.
func can_send_word() -> bool:
	return on() and not over() and reed_met() and not bool(state["send_word"]) and unsubmitted()

# ---- who's due ----------------------------------------------------------------------------------------------------------------------

func _ok(cond: String, day: int, ctx: Dictionary) -> bool:
	var hostile: Array = ctx.get("hostile", [])
	match cond:
		"": return true
		"sent_word": return bool(state["send_word"])
		"involved":
			return not (state["found"] as Array).is_empty() or ITEMS.keys().any(func(id: String) -> bool: return where(id) in ["owned", "sold", "mercer", "stolen"])
		"unsubmitted": return unsubmitted()
		"stirred": return (state["found"] as Array).size() >= 2 or not (state["submitted"] as Array).is_empty()
		"holding": return not held().is_empty() and String(state["deal"]) == ""
		"mercer_wants":
			return String(state["deal"]) == "" and not case_made() and (bool(state["met_mercer"]) or not (state["found"] as Array).is_empty() or not held().is_empty())
		"vale_curious": return not "collector" in hostile and where("box") != "unissued"
		"vale_open": return not "collector" in hostile and state["done"].has("vale_interest")
		"box_sold": return where("box") == "sold" and day >= int(state["items"]["box"]["day"]) + 2 and not has_category("provenance")
		"box_elsewhere": return where("box") == "elsewhere" and day >= int(state["items"]["box"]["day"]) + 3 and not has_category("provenance")
		"needs_family": return not "collector" in hostile and state["done"].has("vale_interest") and not has_category("fraud")
		"needs_report": return not "collector" in hostile and state["done"].has("vale_interest") and not has_category("substitution")
		"needs_mercer": return not "widow" in hostile and not has_category("mercer") and _ok("involved", day, ctx)
		"needs_photo": return not "kid" in hostile and not has_category("fraud") and _ok("involved", day, ctx)
	return false

## The morning's story: {"callers": [queue entries], "mail": [post ids], "income": dollars}.
func plan(day: int, ctx: Dictionary) -> Dictionary:
	var out := {"callers": [], "mail": [], "income": 0}
	if not on():
		return out
	if over():
		if day > LAST_DAY and not bool(state["epilogue"]):
			out["callers"].append({"type": "seller", "id": "trapper", "legit": true, "epilogue": true})
		if String(state["deal"]) == "arrangement":
			out["income"] = ARRANGEMENT_DAILY
		return out
	if String(state["deal"]) == "arrangement":
		out["income"] = ARRANGEMENT_DAILY
	for m: Dictionary in MAIL:
		if out["mail"].size() >= 2:
			break
		if day >= int(m["from"]) and day <= int(m["to"]) and not m["id"] in state["mail"] and _ok(String(m["if"]), day, ctx):
			out["mail"].append(m["id"])
			deliver(String(m["id"]))
	var busy: Array = []
	var due: Array = []
	for id: String in ITEMS:                             ## a piece on its way comes before talk
		var spec: Dictionary = ITEMS[id]
		if where(id) == "unissued" and day >= int(spec["from"]) and day <= int(spec["to"]) and not String(spec["seller"]) in busy \
				and not String(spec["seller"]) in (ctx.get("hostile", []) as Array):
			if id == "compass" and where("box") == "unissued":
				continue
			due.append({"type": "seller", "id": spec["seller"], "legit": true, "story": id, "urgent": int(spec["to"]) - day})
			busy.append(spec["seller"])
			break                                        ## one Harlan piece a day
	for v: Dictionary in VISITS:
		if state["done"].has(v["id"]) and v["id"] != "reed_word":
			continue
		if day < int(v["from"]) or day > int(v["to"]) or not _ok(String(v["if"]), day, ctx):
			continue
		var npc := String(v["npc"])
		if v["id"] == "buyer_report":
			npc = String(state["items"]["box"]["to"])
		if npc == "" or npc in busy:
			continue
		var entry := {"type": "story", "id": npc, "enc": v["id"]}
		if v["id"] in ["mercer_final", "reed_word"]:
			due.push_front(entry)
		else:
			due.append(entry)
		busy.append(npc)
	out["callers"] = due.slice(0, PER_DAY)
	return out

func deliver(post: String) -> void:
	if post in state["mail"]:
		return
	(state["mail"] as Array).append(post)
	if POST[post].has("source"):
		gain(String(POST[post]["source"]))

## A story caller was turned away at the door. Twice, and they stop trying (a piece goes elsewhere).
func refused(entry: Dictionary, day: int) -> void:
	var key := String(entry.get("enc", entry.get("story", "")))
	if key == "":
		return
	state["refused"][key] = int(state["refused"].get(key, 0)) + 1
	if entry.has("story"):
		moved(String(entry["story"]), "elsewhere", day)    ## sold down the road
	elif int(state["refused"][key]) >= 2:
		state["done"][key] = day
		if key in ["holt_records", "toby_photo"]:
			return
	if key == "reed_word":
		state["send_word"] = false

## What the private buyer will pay for a piece.
func offer_for(id: String) -> int:
	return mini(OFFER_CAP, roundi(float(state["items"][id]["value"]) * OFFER_TIMES / 5.0) * 5)

func _dearest_held() -> String:
	var best := ""
	for id: String in held():
		if best == "" or int(state["items"][id]["value"]) > int(state["items"][best]["value"]):
			best = id
	return best

func _name_of(id: String) -> String:
	return String(Items.kind_info(String(ITEMS[id]["kind"]))["name"]).to_lower()

static func _c(id: String, label: String, kind: String = "wood") -> Dictionary:
	return {"id": id, "label": label, "kind": kind}

# ---- what they say ------------------------------------------------------------------------------------------------------------------

## The caller's words as they come in, and the answers open to you: {"say", "choices"} (no choices: they say it and go).
func open(enc: String, day: int) -> Dictionary:
	var say := ""
	var choices: Array = []
	match enc:
		"reed_intro":
			say = "\"Morning. I'm Sheriff Reed, county sheriff's office. I don't believe we've met.\"\n\"I'm calling on the shops in the valley. Some of what went missing from the old Harlan place has never been found, and things like that tend to turn up in a shop like yours.\"\n\"Keep a record of what comes through your door. Things have a habit of changing hands around here.\""
			choices = [_c("thanks", "I keep a ledger.", "go"), _c("why", "Anything I should look out for?")]
		"reed_info", "reed_final", "reed_word":
			if enc == "reed_word":
				say = "\"Got your message. What have you got for me?\""
			elif enc == "reed_final":
				say = "\"I'm closing my file at the end of the week. If there's anything about that Harlan business, now's the time.\""
			else:
				say = "\"Questions are going round about the old Harlan burglary. Anything cross your counter that I ought to know about?\""
			if unsubmitted():
				choices = [_c("submit", "Hand over your notes", "go"), _c("not_yet", "Not yet.")]
			else:
				choices = [_c("nothing", "Nothing I can show you.")]
		"vale_interest":
			var mine := held()
			if mine.is_empty():
				say = "\"I hear some of the Harlan things have been through the shops. I've seen their markings before. I'd appreciate knowing who brings them to you.\""
			else:
				say = "\"Where did you get this %s?\"\n\"I've seen that marking before. I'd appreciate knowing who brought it to you.\"" % _name_of(mine[0])
			choices = [_c("tell", "I'll let you know what I learn.", "go"), _c("auction", "I appraised for an auction house. I see all sorts."), _c("no", "I don't discuss my sellers.", "stop")]
		"vale_father":
			say = "\"My father looked after the Harlan collection. When it went missing, they decided he'd taken it. Nothing was ever proved, and nobody would hire him again.\"\n\"If you find anything from that house, speak to me before it goes.\""
			choices = [_c("promise", "I will.", "go"), _c("careful", "I can't promise anything.")]
		"stranger_ask":
			say = "\"My employer has a particular interest in pieces from the Harlan estate.\"\n\"He's prepared to pay considerably more than their estimated value.\""
			choices = [_c("note", "I'll bear it in mind."), _c("who", "Who is your employer?")]
		"stranger_offer", "stranger_again":
			var id := _dearest_held()
			if id == "":
				say = "\"Another time, then.\""
			else:
				say = "\"That %s. My employer would give you $%d for it. Today.\"" % [_name_of(id), offer_for(id)]
				choices = [_c("sell:" + id, "Sell the %s for $%d" % [_name_of(id), offer_for(id)], "go"), _c("keep", "It's not for sale.", "stop"), _c("why_much", "Why pay so much?")]
		"mercer_first":
			state["met_mercer"] = true
			say = "\"Well, I'll be damned. When I heard who'd opened this little shop, I had to see it for myself.\"\n\"Independence suits you.\"\n\"I hear you've acquired some interesting pieces.\""
			choices = [_c("how", "How do you know what I've purchased?"), _c("offer", "They're available, if you're interested."),
				_c("house", "What happened to the auction house?"), _c("mistaken", "I'm afraid you're mistaken.", "stop")]
		"mercer_final":
			state["met_mercer"] = true
			var what := "the Harlan business"
			say = "\"Let's not be coy. You've been turning over %s, and you have a good eye. Too good.\"\n\"$%d, and you never noticed a thing. Or $%d now and $%d a day, and now and then I send you something to sell without asking where it's been.\"" % [what, SILENCE_PAY, ARRANGEMENT_PAY, ARRANGEMENT_DAILY]
			choices = [_c("silence", "Take $%d and say nothing" % SILENCE_PAY), _c("arrange", "Agree to the arrangement"), _c("refuse", "Not at any price.", "stop")]
		"amos_news":
			say = "\"That music box you passed on? Fella who took it found a little brass plate on the back. 'To Edward, Christmas 1931.' Harlan's, it was. Thought you'd want to hear.\""
			gain("buyer_report")
		"buyer_report":
			say = "\"That music box I had from you: there's a little plate on it. 'To Edward, Christmas 1931. E.H.' I asked about. It was old Edward Harlan's own.\""
			gain("buyer_report")
		"holt_records":
			say = "\"My husband kept the Harlans' books. Receipts, letters, little scraps of paper. One of these is a payment to a Mr. Mercer, 'for five certificates'. I thought someone who knows antiques should see it.\""
			gain("holt_records")
		"toby_photo":
			say = "\"I found a picture in a crate from the Harlan sale! It's all their fancy stuff getting packed up. There's a calendar on the wall. You can keep it. Is it a clue?\""
			gain("toby_photo")
	return {"say": say, "choices": choices}

## Your answer. Returns {"say", "choices" (more to answer, or none), "sell": {"item", "price"} to sell a held piece, "pay": dollars}.
func answer(enc: String, choice: String, day: int) -> Dictionary:
	var out := {"say": "", "choices": [], "sell": {}, "pay": 0}
	if choice.begins_with("sell:"):
		var id := choice.substr(5)
		out["sell"] = {"item": id, "price": offer_for(id)}
		out["say"] = "\"Pleasure. I would prefer that we keep this transaction between ourselves.\""
	elif choice == "why_much":
		out["say"] = "\"Sentiment, I'm told. I would prefer that we keep this between ourselves.\""
		out["choices"] = (open(enc, day)["choices"] as Array).filter(func(c: Dictionary) -> bool: return c["id"] != "why_much")
		return out
	else:
		match [enc, choice]:
			["reed_intro", "thanks"]: out["say"] = "\"Good habit. If something ever looks wrong, write it in your private notes and send word to me. I'll call round.\""
			["reed_intro", "why"]: out["say"] = "\"Estate lots, mostly, and anything with a maker's mark filed off or a story that changes in the telling.\"\n\"If anything turns up that bears on it, write it in your private notes and send word. I'll call round.\""
			["vale_interest", "tell"]: out["say"] = "\"Thank you. Truly.\""
			["vale_interest", "auction"]: out["say"] = "\"You worked there? I see. Perhaps we should speak another time.\""
			["vale_interest", "no"]: out["say"] = "\"As you like.\""
			["vale_father", "promise"]: out["say"] = "\"I'll hold you to that.\""
			["vale_father", "careful"]: out["say"] = "\"No. I don't suppose you can. Think about it.\""
			["stranger_ask", "note"]: out["say"] = "\"Do. I'll be about.\""
			["stranger_ask", "who"]: out["say"] = "\"A private man. He'd rather stay one.\""
			["stranger_offer", "keep"], ["stranger_again", "keep"]: out["say"] = "\"He'll be disappointed.\""
			["mercer_first", "how"], ["mercer_first", "offer"], ["mercer_first", "house"], ["mercer_first", "mistaken"]:
				var reply: String = {"how": "\"Small towns talk, and I listen.\"", "offer": "\"All in good time. I like to know what a thing is before I pay for it.\"",
					"house": "\"Debts, dear colleague. Not everyone knows when to close a door.\"", "mistaken": "\"Am I? I rarely am. Neither were you.\""}[choice]
				out["say"] = reply + "\n\"You always did have a remarkable eye for detail. Just remember, knowing what something is worth and knowing when to sell it are two very different talents.\""
			["mercer_final", "silence"]:
				state["deal"] = "silence"
				out["pay"] = SILENCE_PAY
				_recover(day)
				out["say"] = "\"Sensible. I always said you had a head for value.\""
			["mercer_final", "arrange"]:
				state["deal"] = "arrangement"
				out["pay"] = ARRANGEMENT_PAY
				_recover(day)
				out["say"] = "\"Splendid. Just like the old days.\""
			["mercer_final", "refuse"]:
				state["deal"] = "refused"
				out["say"] = "\"A pity. Principles are so expensive to keep.\""
			_:
				if choice == "submit":
					submit()
					out["say"] = "Reed reads every page twice.\n" + ("\"That's the whole of it. Provenance, the swap, the claim, and Mercer. I'll take it from here.\"" if case_made() else "\"It's a start. It won't stand up on its own yet. If you come across more, send word.\"")
				elif choice == "not_yet":
					out["say"] = "\"Don't sit on it too long.\""
				else:
					out["say"] = "\"All right. You know where I am.\""
	finish(enc, day)
	return out

## The pieces Mercer takes back as part of a deal go with him.
func _recover(day: int) -> void:
	for id: String in held():
		(state["items"][id] as Dictionary)["recover"] = true

func finish(enc: String, day: int) -> void:
	state["done"][enc] = day
	if enc == "reed_word":
		state["send_word"] = false

# ---- the end of it ------------------------------------------------------------------------------------------------------------------

## Settles how the affair ends (once). Independent of how the shop's money stands.
func conclude(day: int) -> Dictionary:
	if not on():
		return {}
	if not over():
		var key := "quiet"
		if String(state["deal"]) == "arrangement":
			key = "dirty"
		elif String(state["deal"]) == "silence":
			key = "silence"
		elif case_made():
			key = "honest"
			deliver("paper_reopened")
		elif not (state["found"] as Array).is_empty() or state["met_mercer"]:
			key = "unfinished"
		state["conclusion"] = key
	var e: Array = ENDINGS[state["conclusion"]]
	return {"title": e[0], "text": e[1]}
