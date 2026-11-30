extends SceneTree
## The frontier collection's writing (needs docs/frontier/integration.patch): the supplied lines are in the game's dialogue data,
## each said only by its caller, about its kind, at its moment; none twice before the others; story and tutorial lines keep
## their place; buyers take the frontier pieces; the bench's messages follow the work.
## Run: godot --headless -s tests/frontier_dialogue.gd

const SELLERS := ["trapper", "collector", "widow", "kid", "drifter"]
const BUYERS := ["collector_b", "decorator"]
var fails := 0
var g: Node3D

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL ", what)

func ctx(kind: String, extra := {}) -> Dictionary:
	var c := {"seed": 7, "day": 3, "turn": randi() % 9999, "item_kind": kind, "item_cat": "frontier"}
	c.merge(extra, true)
	return c

func heard(id: String, part: String) -> Array:
	return (g._rec(id)["heard"] as Dictionary).keys().filter(func(k: String) -> bool: return part in k)

func run() -> void:
	check(DialogueManager.validate().is_empty(), "the dialogue data is sound: %s" % str(DialogueManager.validate()))
	var total := 0
	for npc: String in SELLERS + BUYERS + ["sheriff"]:
		total += FrontierText.lines(npc).size()
	check(total == 95, "all 95 supplied lines are present (%d)" % total)
	check(not "sheriff" in DialogueManager.NPCS, "Reed's three remarks wait in data: nothing says them")
	# every line: its own caller, its own kind, its own moment
	for npc: String in SELLERS + BUYERS:
		for e: Dictionary in FrontierText.lines(npc):
			var cat: String = e["cat"]
			check((npc in BUYERS) == (cat in ["frontier_request", "frontier_restored", "frontier_mended"]), "%s %s: seller and buyer lines stay apart" % [npc, e["id"]])
		for kind: String in FrontierItems.KINDS:
			for cat: String in ["frontier_intro", "frontier_request", "frontier_observe", "frontier_haggle", "frontier_restored", "frontier_mended"]:
				var all_lines := DialogueManager.lines_of(npc, cat).filter(func(e: Dictionary) -> bool: return e["when"]["kind"] == [kind])
				var rec := {}
				NpcMemory.merge(rec)
				var plain := DialogueManager.pick(npc, cat, rec, ctx(kind, {"restored": false, "repaired": []}), false)
				if cat in ["frontier_restored", "frontier_mended"]:
					check(plain.is_empty(), "%s %s %s: not said of unfinished work" % [npc, kind, cat])
				var done := ctx(kind, {"restored": true, "repaired": ["strap_on", "stitch"]})
				var said: Array = []
				for i in all_lines.size():
					done["turn"] = i + 1
					var e := DialogueManager.pick(npc, cat, rec, done)
					if not e.is_empty():
						check(e["when"]["kind"] == [kind], "%s: asked about %s, got %s" % [npc, kind, e["id"]])
						said.append(e["id"])
				var unique := {}
				for s: String in said:
					unique[s] = true
				check(unique.size() == all_lines.size(), "%s %s %s: every line once before any repeats (%d of %d)" % [npc, kind, cat, unique.size(), all_lines.size()])
		check(DialogueManager.pick(npc, "frontier_intro", {"heard": {}}, ctx("jug"), false).is_empty(), "%s: no frontier line about other pieces" % npc)
	# ---- in the shop
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 5
	root.add_child(g)
	for i in 5:
		await process_frame
	g.skip_tutorial()
	g.queue.clear()
	g.state = "idle"
	g.money = 2000
	for id: String in BUYERS:
		check("frontier" in g.wants(id), "%s collects frontier pieces" % id)
	# a seller who has called before
	g.figure = Node3D.new()
	g.add_child(g.figure)
	var seen_kinds := {}
	for n in 120:
		g.stock.clear()
		var id: String = SELLERS[n % SELLERS.size()]
		var rec: Dictionary = g._rec(id)
		rec["visits"] = 6
		rec["heard"] = {}
		rec["last_heard"] = {}
		for e: Dictionary in DialogueManager.lines_of(id, "greet"):
			if int(e.get("priority", 0)) > 0:
				rec["heard"][e["id"]] = 1                            ## (their story hellos already said)
		g.visitor = {"type": "seller", "id": id, "info": People.FOLK[id]}
		g.state = "walking"
		g._arrived()
		var kind: String = g.item["kind"]
		var has := FrontierText.lines(id).any(func(e: Dictionary) -> bool: return e["cat"] == "frontier_intro" and e["when"]["kind"] == [kind])
		var got := heard(id, ".frontier_intro.")
		if FrontierItems.has_kind(kind):
			if has and not got.is_empty():
				seen_kinds[kind] = true
			check(has or got.is_empty(), "%s: no intro written for %s, none said" % [id, kind])
		else:
			check(got.is_empty(), "%s brought a %s: no frontier intro" % [id, kind])
		check(heard(id, ".frontier_request.").is_empty(), "%s: a seller never makes a buyer's request" % id)
	check(seen_kinds.size() == 5, "sellers introduce each frontier kind (%s)" % str(seen_kinds.keys()))
	# haggling: once a visit; story pieces keep their own words
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
	g.item = FrontierItems.make("canteen", g.rng, 0.0, "canteen_ranchers")
	var first: String = g._haggle_line("trapper")
	check(first == "It's seen better days. So have I, but neither of us is worthless.", "Amos grumbles about the canteen (%s)" % first)
	check(g._haggle_line("trapper") == "", "...once a visit")
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"], "story": "x"}
	check(g._frontier_line("trapper", "frontier_intro", g.item) == "", "a story caller says only the story's words")
	# a buyer: asks after what's on the shelf; remarks only on work done
	for stage in ["worn", "restored"]:
		g.stock.clear()
		var it := FrontierItems.make("canteen", g.rng, 0.0, "canteen_ranchers", true)
		Condition.ensure(it)
		Mechanism.ensure(it)
		if stage == "restored":
			for s: Dictionary in Mechanism.steps_of(it):
				(it["repair"]["done"] as Array).append(s["id"])
			it["repair"]["fixed"] = true
		var st := {"item": it, "paid": 20, "node": null, "slot": Vector3.ZERO, "record": {}}
		g.stock.append(st)
		var rec: Dictionary = g._rec("collector_b")
		rec["heard"] = {}
		rec["last_heard"] = {}
		rec["active_requests"] = []
		g.visitor = {"type": "buyer", "id": "collector_b", "info": People.BUYERS["collector_b"]}
		g.state = "walking"
		g._buyer_arrived(g.visitor["info"])
		var asked := heard("collector_b", ".frontier_request.canteen")
		check(asked.size() == 1 or not heard("collector_b", ".request.").is_empty(), "%s: Pell asks after a canteen" % stage)
		g.present(st)
		check(heard("collector_b", ".frontier_intro.").is_empty(), "%s: a buyer never makes a seller's introduction" % stage)
		check((heard("collector_b", ".frontier_restored.canteen").size() == 1) == (stage == "restored"), "%s: restored remark only when restored" % stage)
		check((heard("collector_b", ".frontier_mended.canteen").size() == 1) == (stage == "restored"), "%s: strap remark only when the strap was replaced" % stage)
	# bench messages
	var flask := FrontierItems.make("flask", g.rng, 0.0, "flask_longhorn_leather", true)
	for s: Dictionary in Mechanism.steps_of(flask):
		var msg := FrontierText.step_message(flask, s["id"])
		check((msg == "") == String(s["id"]).ends_with("_off"), "%s: its bench message (%s)" % [s["id"], msg])
	for key: String in ["complete", "counterfeit", "equipment", "cash", "waiting", "resuming"]:
		check(FrontierText.message(key) != "", "message %s" % key)
	var supplied: Array = ((load("res://data/frontier/expert_insight.json") as JSON).data["lines"] as Array).map(func(l: Dictionary) -> String: return l["text"])
	for id: String in FrontierItems.ITEMS:
		for c: Dictionary in FrontierItems.make_exact(id, ["*"], ["*"], true)["clues"]:
			var line := FrontierText.insight(id, c["id"])
			check(line == "" or supplied.has(line), "%s/%s: no Expert Insight line is invented" % [id, c["id"]])
	print("RESULT: frontier_dialogue, %d failures" % fails)
	quit(1 if fails > 0 else 0)
