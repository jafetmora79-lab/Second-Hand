extends "res://tests/repairs.gd"
## Amos's music box comes with Ned's tool roll, and the first bench lesson goes on from the cleaning to the click spring.
func run() -> void:
	DirAccess.remove_absolute("user://week.save")
	Mechanism.all_needs = false
	_scrubbed_one = true                                     ## (cleaning is wiped, not scrubbed: tests/bench.gd covers it)
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await wait(2.0)
	g.skip_tutorial()
	g.craft.delivered = ["cleaning"]
	g.craft.legacy = false
	g.tools_owned = g.craft.tools()
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"], "tutorial": true, "legit": true}
	g.item = g._roll_piece()
	g._place_item()
	check(not g.item.has("secret_mark"), "Amos's box is left as it was")
	g._buy(50)
	check("mechanical" in g.craft.delivered and "screwdriver" in g.tools_owned, "the tool roll comes with the box")
	var st: Dictionary = g.stock[-1]
	var it: Dictionary = st["item"]
	var ids_: Array = Mechanism.steps_of(it).map(func(s: Dictionary) -> String: return s["id"])
	check(ids_ == ["case", "lid", "click", "play"], "one repair to do: %s" % [ids_])
	g.queue = []
	g.visits.next_in = -1.0
	g.state = "idle"
	await wait(1.0)
	g.hints["off"] = false
	g.tutorial = -1
	g.to_bench()
	await wait(3.0)
	await start(st)
	await wait(1.0)
	for i in 6:                                              ## (the lesson's cleaning notes, passed over)
		if g.tutor.step_id() == "repair":
			break
		g.tutor.complete()
		await wait(1.3)
	check(g.tutor.step_id() == "repair" and g.restoring, "the lesson goes on to the repair (at '%s')" % g.tutor.step_id())
	while g.restoring and not Mechanism.next_step(it).is_empty():
		var id := String(Mechanism.next_step(it)["id"])
		await do_step(st)
		if not Mechanism.done(it, id):
			break
	check(Mechanism.fixed(it), "the box is repaired and plays")
	await wait(3.0)
	check(not g.tutor.active() or g.tutor.step_id() != "repair", "the lesson ends (at '%s')" % g.tutor.step_id())
	g.stock.clear()                                          ## the other way: the player sends Amos off without buying
	g.purchases.clear()
	g.day_log["bought"] = 0
	g.craft.delivered = ["cleaning"]
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"], "tutorial": true, "legit": true}
	g.item = g._roll_piece()
	g.item["floor"] = 40
	g._place_item()
	g.state = "talk"
	g.decline()
	await wait(1.0)
	check(g.stock.size() == 1 and "mechanical" in g.craft.delivered, "declined: he leaves the box and the tool roll all the same")
	check(g.visitor.get("parting", []).any(func(l: String) -> bool: return "tool roll" in l) and g.ui._speech.visible, "Amos says so in his own speech box")
	print("[tool roll] done")
	quit()
