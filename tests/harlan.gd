extends SceneTree
## The Harlan affair: ownership of the five pieces, evidence, alternative routes, offers and deals, endings, saves, and the shop floor's
## handling of story callers. The calendar is run on the controller alone; nothing plays three weeks through.
## godot --headless --path . -s tests/harlan.gd
var g: Node3D
var fails := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok:
		fails += 1
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func until(f: Callable, secs: float = 40.0) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if f.call():
			return true
		await process_frame
	return false

## Runs days 1..last on the controller. `buy`: what happens to a piece offered ("refuse", "keep", "sell"); `pick`: encounter -> answer.
func calendar(s: Story, buy: String, pick: Dictionary, last: int = 21, ctx: Dictionary = {}) -> Dictionary:
	var seen := {"items": [], "calls": [], "most": 0, "mail": []}
	var rng := RandomNumberGenerator.new()
	for day in range(1, last + 1):
		var plan := s.plan(day, ctx)
		seen["most"] = maxi(seen["most"], plan["callers"].size())
		seen["mail"].append_array(plan["mail"])
		for e: Dictionary in plan["callers"]:
			if e.has("story"):
				var id: String = e["story"]
				seen["items"].append(id)
				s.make_item(id, rng)
				s.moved(id, "offered", day)
				if buy == "refuse":
					s.moved(id, "elsewhere", day)
				else:
					s.moved(id, "owned", day)
					if buy == "sell":
						s.moved(id, "sold", day, "collector_b", 100)
			elif e.has("enc"):
				var enc: String = e["enc"]
				seen["calls"].append(enc)
				var open := s.open(enc, day)
				var ids: Array = (open["choices"] as Array).map(func(c: Dictionary) -> String: return c["id"])
				if ids.is_empty():
					s.finish(enc, day)
					continue
				var want: String = pick.get(enc, "")
				if want == "sell":
					want = ids[0]
				if not want in ids:
					want = ids[ids.size() - 1]
				var r := s.answer(enc, want, day)
				if not (r["sell"] as Dictionary).is_empty():
					s.moved(String(r["sell"]["item"]), "mercer", day)
		if s.can_send_word() and pick.get("send", false):
			s.state["send_word"] = true
	return seen

func once(a: Array) -> bool:
	for x in a:
		if a.count(x) > 1:
			return false
	return true

const HONEST := {"reed_info": "submit", "reed_final": "submit", "reed_word": "submit", "mercer_final": "refuse", "send": true}

func run() -> void:
	DirAccess.remove_absolute("user://week.save")
	# ---------------- refuse everything: the other routes
	var s := Story.new()
	var seen := calendar(s, "refuse", HONEST)
	check(seen["items"].size() == 5 and once(seen["items"]), "refused: each piece is offered exactly once (%s)" % [seen["items"]])
	check(seen["most"] <= Story.PER_DAY and once(seen["mail"]), "never more than %d story callers a day, no letter twice" % Story.PER_DAY)
	check(s.held().is_empty() and not "stranger_offer" in seen["calls"], "nobody offers for what you don't own")
	check(s.case_made(), "the case can be made without one piece bought (%s)" % [s.state["submitted"]])
	check(s.conclude(21)["title"] == "An Honest Living" and "paper_reopened" in s.state["mail"], "all four handed to Reed: An Honest Living, and the paper says so")
	# ---------------- sell everything, uninvolved
	s = Story.new()
	seen = calendar(s, "sell", {})
	check(seen["items"].size() == 5 and s.held().is_empty() and once(seen["items"]), "sold: never offered again")
	check("buyer_report" in seen["calls"] and s.has_category("provenance"), "the buyer reports the music box's inscription")
	check(not s.case_made() and s.conclude(21)["title"] == "An Unfinished Story", "nothing handed in: An Unfinished Story")
	check(not "paper_reopened" in s.state["mail"], "no reopened case in the paper")
	# ---------------- keep everything, sell to the private buyer
	s = Story.new()
	seen = calendar(s, "keep", {"stranger_offer": "sell", "stranger_again": "sell"})
	var gone: Array = Story.ITEMS.keys().filter(func(id: String) -> bool: return s.where(id) == "mercer")
	check(gone.size() >= 1 and String(s.state["deal"]) in ["", "refused"] and s.conclude(21)["title"] != "Dirty Money", "private sales go to Mercer, and don't make you his (%s)" % [gone])
	check(s.offer_for("watch") > int(s.state["items"]["watch"]["value"]) and s.offer_for("watch") <= Story.OFFER_CAP, "the offer is well over value ($%d)" % s.offer_for("watch"))
	# ---------------- the deals
	for deal: Array in [["silence", "Worth a Fortune"], ["arrange", "Dirty Money"]]:
		s = Story.new()
		seen = calendar(s, "keep", {"mercer_final": deal[0]})
		check("mercer_final" in seen["calls"] and s.conclude(21)["title"] == deal[1], "%s: %s" % [deal[0], deal[1]])
		check(not s.can_send_word(), "%s: nothing more goes to Reed" % deal[0])
		var after := s.plan(22, {})
		check((int(after["income"]) == Story.ARRANGEMENT_DAILY) == (deal[0] == "arrange"), "%s: the envelope comes only under the arrangement" % deal[0])
	s = Story.new()
	for src: String in ["box_inscription", "watch_serial", "camera_photo", "clock_receipt"]:
		s.gain(src)
	s.submit()
	check(not s._ok("mercer_wants", 18, {}), "with the whole case handed in, Mercer has nothing to buy")
	s.state["deal"] = "refused"
	check(s.conclude(21)["title"] == "An Honest Living", "submitted evidence stands")
	check(s.conclude(25)["title"] == "An Honest Living", "the conclusion is locked")
	# ---------------- nothing at all
	s = Story.new()
	check(s.conclude(21)["title"] == "The Quiet Life", "no part in it: The Quiet Life")
	# ---------------- past the end, epilogue once
	var p := s.plan(22, {})
	check(p["callers"].size() == 1 and p["callers"][0].get("epilogue", false), "day 22: Old Amos with something ordinary")
	s.state["epilogue"] = true
	check(s.plan(23, {})["callers"].is_empty() and s.plan(23, {})["mail"].is_empty(), "then the story is quiet")
	# ---------------- turned away, hostile, postponed
	s = Story.new()
	var first := s.plan(2, {})
	check(s.plan(3, {})["callers"].any(func(e: Dictionary) -> bool: return e.get("enc", "") == "reed_intro"), "a call that never happened comes another day")
	s.refused({"enc": "reed_intro"}, 3)
	check(not s.state["done"].has("reed_intro"), "turned away once: he tries again")
	s.refused({"enc": "reed_intro"}, 4)
	check(s.state["done"].has("reed_intro"), "twice: he stops")
	s.refused({"story": "box"}, 4)
	check(s.where("box") == "elsewhere", "a piece turned away at the door is sold down the road")
	s = Story.new()
	seen = calendar(s, "refuse", {}, 21, {"hostile": ["collector", "widow", "kid"]})
	check(not "vale_father" in seen["calls"] and not "letter_vale" in seen["mail"] and not "holt_records" in seen["calls"], "people you've wronged don't confide")
	# ---------------- saves
	s = Story.new()
	calendar(s, "keep", {}, 9)
	var back := Story.new()
	back.load_state(bytes_to_var(var_to_bytes(s.state)), 10)
	check(var_to_str(back.state) == var_to_str(s.state), "the story survives a save as it was")
	back.load_state({}, 10)
	check(back.on() and (back.state["found"] as Array).is_empty(), "an older week joins from today, with nothing found")
	back.load_state({}, 25)
	check(not back.on() and back.plan(25, {})["callers"].is_empty(), "an older week past day 21 goes without")
	# ---------------- the pieces themselves
	s = Story.new()
	var rng := RandomNumberGenerator.new()
	for id: String in Story.ITEMS:
		var it := s.make_item(id, rng)
		var node := Models.build(it)
		root.add_child(node)
		var c: Dictionary = (it["clues"] as Array).filter(func(x: Dictionary) -> bool: return x.has("story"))[0]
		check(not it["fake"] and (c["pos"] as Vector3).length() > 0.01, "%s: genuine, its detail placed on the model (%s)" % [id, c["pos"]])
		check(not Expert.points(it).any(func(q: Dictionary) -> bool: return q["id"] == c["id"]), "%s: Expert Insight leaves it to you" % id)
		check(s.looked(it) == "", "%s: no evidence until it's seen" % id)
		it["found"].append(c["id"])
		check(s.looked(it) != "" and s.looked(it) == "", "%s: seen, recorded once" % id)
		node.queue_free()
	# ---------------- on the shop floor
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.seed_override = 21
	g.cinematics = false
	root.add_child(g)
	await wait(0.5)
	g.visits.scale = 0.05
	check(g.queue[0]["id"] == "trapper" and g.queue[0].get("story", "") == "box" and g.queue[0].get("tutorial", false), "day 1: Old Amos first, with the music box")
	check(g.queue.filter(func(q: Dictionary) -> bool: return q["id"] == "trapper").size() == 1, "and only once")
	g.skip_tutorial()                                      ## (the first morning's tour holds the callers: tests/tutorial.gd has it)
	check(await until(func() -> bool: return g.state == "at_door"), "he rings")
	g.buzz_in()
	check(await until(func() -> bool: return g.state == "talk"), "he comes in")
	check(g.item.get("story", "") == "box" and g.story.where("box") == "offered", "with the Harlan music box")
	g.item["found"].append("dedication")
	await wait(0.2)
	check("box_inscription" in g.story.state["found"], "finding the plate writes it in the notes")
	g.accept_ask()
	check(g.story.where("box") == "owned", "bought: yours")
	await until(func() -> bool: return g.state == "idle")
	g.cinematics = true
	g.save_game()
	g.cinematics = false
	g.story = Story.new()
	check(g.load_game() and g.story.where("box") == "owned" and g.stock[0]["item"]["story"] == "box" and "box_inscription" in g.story.state["found"], "saved and loaded: piece, owner and evidence")
	# a story caller who talks
	g.day = 9
	g.queue = [{"type": "story", "id": "drifter", "enc": "stranger_offer"}]
	g.visits.hours = "open"
	g._next_visitor()
	check(await until(func() -> bool: return g.state == "at_door"), "the stranger rings")
	g.buzz_in()
	check(await until(func() -> bool: return g.state == "story"), "and comes in to talk")
	check(g.ui.actions_owner == "story" and g.talk_choices().is_empty(), "with his own answers")
	var money: int = g.money
	var offer: int = g.story.offer_for("box")
	g.story_answer("sell:box")
	check(g.money == money + offer and g.stock.is_empty() and g.story.where("box") == "mercer", "sold to him for $%d, off the shelf" % offer)
	check(await until(func() -> bool: return g.state == "idle"), "he leaves")
	# turned away
	g.queue = [{"type": "story", "id": "sheriff", "enc": "reed_intro"}]
	g._next_visitor()
	await until(func() -> bool: return g.state == "at_door")
	g.turn_away()
	check(int(g.story.state["refused"].get("reed_intro", 0)) == 1, "the sheriff turned away is counted")
	await until(func() -> bool: return g.state == "idle")
	# sending word
	g.queue = []
	g.story.gain("clock_receipt")
	g.visits.hours = "open"
	g.story.state["done"].erase("reed_intro")
	g.story.state["done"].erase("reed_info")
	check(not g.story.can_send_word(), "no word can go to a sheriff you have not met")
	g.send_word()
	check(g.queue.is_empty(), "and nothing is queued")
	g.story.state["done"]["reed_intro"] = 2
	g.send_word()
	check(g.queue.size() == 1 and g.queue[0]["enc"] == "reed_word", "send word: Reed calls today")
	g._next_visitor()
	await until(func() -> bool: return g.state == "at_door")
	g.buzz_in()
	await until(func() -> bool: return g.state == "story")
	g.story_answer("submit")
	check("clock_receipt" in g.story.state["submitted"], "and takes your notes")
	await until(func() -> bool: return g.state == "idle")
	# closing early postpones
	g.story = Story.new()
	g.day = 3
	g._start_day()
	var due: Array = g.queue.filter(func(q: Dictionary) -> bool: return q.has("story") or q.has("enc"))
	g.set_hours("closed")
	check(not due.is_empty() and Story.ITEMS.keys().all(func(id: String) -> bool: return g.story.where(id) == "unissued"), "closing early: nothing is used up")
	g.day = 4
	g._start_day()
	check(g.queue.any(func(q: Dictionary) -> bool: return q.has("story")), "and the piece comes another day")
	# the last day
	g.day = Story.LAST_DAY
	g.money = 5000
	g.queue = []
	g.visits.hours = "closed"
	g.state = "idle"
	g.finish_day()
	await wait(0.3)
	check(g.story.over(), "day 21's closing settles the affair")
	var buttons := func() -> Array: return g.ui.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.is_queued_for_deletion() and b.text == "Close the ledger")
	check(buttons.call().size() == 1, "its ending is shown first")
	(buttons.call()[0] as Button).pressed.emit()
	await wait(0.3)
	check(g.ending == "A Place in Town" or g.ending == "Open for Business", "then the shop's own ending (%s)" % g.ending)
	g.ui.toggle_ledger()
	for tab in ["case", "post", "customers"]:
		g.ui._ledger_tab = tab
		g.ui._fill_ledger()
		await wait(0.1)
	g.ui.toggle_ledger()
	g.ui.show_post(["paper_estate", "letter_vale"])
	check(g.ui.reading(), "the post opens")
	g.visits.next_in = 0.01
	g.state = "idle"
	await wait(0.3)
	check(g.visits.next_in > 0.0, "and nobody rings while you read")
	DirAccess.remove_absolute("user://week.save")
	print("RESULT: harlan, %d failures" % fails)
	quit(1 if fails > 0 else 0)
