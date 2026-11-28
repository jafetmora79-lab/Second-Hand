extends SceneTree
## The people and their stories, played directly against the game: what's said at the door, the things you can say (up to three, once
## each, never required), arguing a price (damage only once you've found it, each argument once, never below a seller's floor), calling
## out a copy only with evidence, stories that only move forward and wait for what has happened (Old Amos's roof, Toby's sled, the
## stranger's job, Mr. Pell's orders), the stranger's robbery odds, the weekly rent, the town's calendar, an old save carrying on, and
## the ledger. Run: godot --headless -s tests/story.gd
var fails := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL: ", what)
func frames(n: int) -> void:
	for i in n:
		await process_frame
func run() -> void:
	check(DialogueManager.validate().is_empty(), "the dialogue data is clean: %s" % str(DialogueManager.validate().slice(0, 5)))
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 3
	root.add_child(g)
	await frames(5)
	g.skip_tutorial()
	g.queue.clear()
	# --- the door: everyone answers in their own words
	g.state = "at_door"
	g.visitor = {"type": "robber", "id": "robber", "info": People.ROBBERS["robber"]}
	g.ask_door()
	check(g.ui._speech_text.text.length() > 20, "the masked man answers at the door")
	check(g.visitor.get("asked", false), "asking is remembered (once per caller)")
	g.state = "at_door"
	g.visitor = {"type": "seller", "id": "kid", "info": People.FOLK["kid"]}
	g.ask_door()
	check(String(g.visitor.get("hello", "")) != "", "Toby says hello at the door (and won't repeat it inside)")
	# --- talking: up to three things, each once, never needed
	g.item = Items.make("lantern", g.rng, 0.0)
	g.item["floor"] = 40
	g.ask = 100
	g.patience = 3
	g.state = "talk"
	g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
	var ch: Array = g.talk_choices()
	check(ch.size() >= 2 and ch.size() <= 3, "two or three things to say to Mrs. Holt (got %d)" % ch.size())
	var slots := {}
	for e: Dictionary in ch:
		slots[e["slot"]] = true
		check(String(e["player_say"]) != "" and not String(e["player_say"]).contains("{"), "a choice reads as plain words: %s" % e["player_say"])
	check(slots.size() == ch.size(), "one choice per subject")
	var first: String = ch[0]["slot"]
	var heard0: int = (g._rec("widow")["heard"] as Dictionary).size()
	g.talk(first)
	check((g._rec("widow")["heard"] as Dictionary).size() == heard0 + 1, "her answer is remembered as heard")
	for e: Dictionary in g.talk_choices():
		check(e["slot"] != first, "the same subject isn't offered twice in a visit")
	for e: Dictionary in g.talk_choices():
		g.talk(e["slot"])
	check(g.talk_choices().is_empty(), "nothing left to say after three")
	# --- arguing the price
	g.state = "haggle"
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
	g.ask = 100
	g.patience = 4
	var kinds: Array = g.tactics().map(func(t: Array) -> String: return t[0])
	check(not "damage" in kinds, "no pointing out damage you haven't found")
	check("history" in kinds and "margin" in kinds, "asking its history and needing a margin are always there")
	var dmg := ""
	for c: Dictionary in g.item["clues"]:
		if c.get("damage", false):
			dmg = c["id"]
	if dmg != "":
		g.item["found"].append(dmg)
		check("damage" in g.tactics().map(func(t: Array) -> String: return t[0]), "found damage: you can point it out")
		g.use_tactic("damage")
		check(g.ask == 90, "Amos takes 10%% off for the damage (got %d)" % g.ask)
		check(not "damage" in g.tactics().map(func(t: Array) -> String: return t[0]), "each argument once")
	g.ask = 42
	g.use_tactic("margin")
	check(g.ask >= int(g.item["floor"]), "never below the floor (ask %d, floor %d)" % [g.ask, g.item["floor"]])
	# --- calling out a copy: only with the evidence found
	g.item = Items.make("pocket_watch", g.rng, 1.0)
	check(g.item["fake"], "a copy for the test")
	g.state = "talk"
	g.visitor = {"type": "seller", "id": "collector", "info": People.FOLK["collector"]}
	check(not g.can_confront(), "no calling it a copy before finding the tell")
	for c: Dictionary in g.item["clues"]:
		if c.get("fake", false):
			g.item["found"].append(c["id"])
	g.item["seller"] = "collector"
	check(g.can_confront(), "calling it a copy once the tell is found")
	var s0: int = g.standing
	g.confront()
	check(int(g.town["fakes_exposed"]) == 1 and g.standing == s0 + 2 and int(g._rec("collector")["fake_exposed"]) == 1, "exposing a copy is remembered")
	await frames(2)
	# --- Old Amos's roof: only in week two, only once you know him, and only forward
	var amos: Dictionary = g._rec("trapper")
	amos["visits"] = 3
	g.day = 5
	g.item = Items.make("lantern", g.rng, 0.0)
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
	g.state = "talk"
	var them := DialogueManager.pick("trapper", "them", amos, g._ctx("trapper"), false)
	check(them.get("id", "") != "trapper.them.roof", "no roof talk in week one")
	g.day = 9
	them = DialogueManager.pick("trapper", "them", amos, g._ctx("trapper"), false)
	check(them.get("id", "") == "trapper.them.roof", "the roof, once winter bites (got %s)" % them.get("id", ""))
	DialogueManager.remember(them, amos, g.day)
	check(int(amos["story_stage"]) == 1 and NpcMemory.has_flag(amos, "roof"), "his story moves on")
	NpcMemory.advance(amos, 0)
	check(int(amos["story_stage"]) == 1, "stories never go back")
	check(DialogueManager.pick("trapper", "them", amos, g._ctx("trapper"), false).get("id", "") != "trapper.them.roof", "a story beat is said once")
	# --- Toby's sled waits for the money
	var kid: Dictionary = g._rec("kid")
	kid["visits"] = 4
	kid["paid_total"] = 20
	g._story_tick()
	check(not NpcMemory.has_flag(kid, "sled"), "no sled before he has the money")
	kid["paid_total"] = 95
	g._story_tick()
	check(NpcMemory.has_flag(kid, "sled"), "the sled once you've paid him enough")
	g.visitor = {"type": "seller", "id": "kid", "info": People.FOLK["kid"]}
	check(DialogueManager.pick("kid", "greet", kid, g._ctx("kid"), false).get("id", "") == "kid.greet.sled", "and he tells you first thing")
	# --- greetings don't repeat back to back
	var a := DialogueManager.pick("kid", "greet", kid, g._ctx("kid"))
	var b := DialogueManager.pick("kid", "greet", kid, g._ctx("kid"))
	check(a.get("id", "") != b.get("id", ""), "never the same line twice running")
	# --- the stranger: work for a man who trusts you, and then he's no risk
	var d: Dictionary = g._rec("drifter")
	d["visits"] = 5
	d["trust"] = 20
	check(is_equal_approx(g._drifter_risk(), 0.65), "a hostile stranger is a real risk")
	d["trust"] = 50
	g.day = 6
	check(is_equal_approx(g._drifter_risk(), 0.15), "a wary one, less so")
	d["trust"] = 70
	d["story_stage"] = 2
	g.day = 15
	g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
	g.state = "talk"
	g.item = Items.make("lantern", g.rng, 0.0)
	var job: Array = g.talk_choices().filter(func(e: Dictionary) -> bool: return e["id"] == "drifter.them.employed")
	check(job.size() == 1, "you can ask about work, and he has some")
	if job.size() == 1:
		g.talk("them")
	check(d["employed"] and g._drifter_risk() == 0.0, "a man with work doesn't rob you")
	# --- Mr. Pell's order: asked for, paid over the odds, struck off
	var pell: Dictionary = g._rec("collector_b")
	pell["visits"] = 2
	g.visitor = {"type": "buyer", "id": "collector_b", "info": People.BUYERS["collector_b"]}
	g.state = "sell"
	var req: String = g._try_line("collector_b", "request")
	check(req.contains("pocket watch") and (pell["active_requests"] as Array).size() == 1, "he asks you to find a pocket watch")
	var watch := Items.make("pocket_watch", g.rng, 0.0)
	check(not g._request_for("collector_b", watch).is_empty(), "a real watch fills it")
	var fake_watch := Items.make("pocket_watch", g.rng, 1.0)
	check(g._request_for("collector_b", fake_watch).is_empty(), "a copy doesn't")
	g.day = 30
	g._story_tick()
	check((pell["active_requests"] as Array).is_empty(), "an order runs out")
	# --- rent every week, rising, then steady
	check(g.rent_for(7) == 600 and g.rent_for(14) == 750 and g.rent_for(21) == 900 and g.rent_for(28) == 900 and g.rent_for(8) == 0, "the rent schedule")
	check(g.next_rent_day(8) == 14 and g.next_rent_day(14) == 14 and g.next_rent_day(22) == 28, "the next rent day")
	# --- the town's calendar: fixed by the seed, the same for everyone
	var ev1 := TownEvents.new(7)
	var ev2 := TownEvents.new(7)
	check(ev1.days == ev2.days, "one seed, one winter")
	var storm: Array = ev1.days["snowstorm"]
	check(int(storm[0]) >= 8 and int(storm[1]) <= 12 and ev1.weather(int(storm[0])) == "storm", "the storm comes in week two")
	check(ev1.is_on("pass_closed", int(storm[0])) and not ev1.has_happened("winter_festival", 10), "the pass shuts with the storm; nothing before its day")
	# --- an old save carries on
	var old := {"version": 1, "day": 5, "money": 700, "rep": {"trapper": {"visits": 2, "trust": 60, "notes": ["x"]}}, "town": {"fakes_exposed": 1}}
	var m: Dictionary = g.migrate(old)
	check(int(m["version"]) == 2 and int(m["rep"]["trapper"]["visits"]) == 2 and (m["rep"]["trapper"]["heard"] as Dictionary).is_empty(), "a version-1 save gets the new memory, keeping the old")
	check(int(m["town"]["robberies"]) == 0 and int(m["town"]["fakes_exposed"]) == 1, "and the town's new tallies")
	check(g.migrate({"version": 99}).is_empty(), "a save from a newer game is refused")
	# --- the ledger
	check(not g.ledger_customers().is_empty(), "the ledger lists customers")
	check(not g.ledger_accounts().is_empty(), "the ledger has today's accounts")
	g.ui.toggle_ledger()
	for tab in ["customers", "antiques", "accounts"]:
		g.ui._ledger_tab = tab
		g.ui._fill_ledger()
		await frames(1)
	g.ui.toggle_ledger()
	# --- the speech box: long lines turn into pages
	var rest := "\"Morning. Name's Amos. Found this in my late brother's cabin. Thought you might know what it's worth.\"\n\"Snow's soft today. Good for tracks, bad for knees.\"\n\"I'd want $230 for this music box.\""
	var n := 0
	while rest != "" and n < 10:
		var cut: Array = g.ui._fit(rest)
		check(g.ui._fits(cut[0]), "a page fits the box: %s" % cut[0])
		check(not String(cut[0]).begins_with("Good for"), "pages break between remarks, not mid-remark")
		rest = cut[1]
		n += 1
	check(n >= 2 and n <= 3, "a long greeting takes two or three pages (%d)" % n)
	check(g.fallbacks == 0, "nobody was lost for words (%d fallbacks)" % g.fallbacks)
	print("RESULT: story, %d failures" % fails)
	quit(1 if fails > 0 else 0)
