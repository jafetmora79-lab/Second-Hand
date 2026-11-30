extends SceneTree
## The passers-by who sell odds and ends: scheduled over and above the townsfolk, each walks in, speaks in their own words, haggles
## and sells. Headless: godot --headless -s tests/passers.gd   Windowed, it also saves tools/shots/passer_*.png.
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
func until(want: String, secs: float = 40.0) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while g.state != want and Time.get_ticks_msec() < end:
		await process_frame
	return g.state == want
func run() -> void:
	DirAccess.remove_absolute("user://week.save")
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	await wait(0.5)
	check(DialogueManager.validate().is_empty(), "the dialogue data is clean %s" % str(DialogueManager.validate().slice(0, 3)))
	check(g.queue[0].get("tutorial", false) and g.queue[0]["id"] == "trapper", "day 1 still opens with Old Amos")
	for d: int in [1, 2, 3, 6, 7, 12, 14]:
		g.day = d
		g.tutorial = 0 if d == 1 else -1
		g._start_day()
		var extra: Array = g.queue.filter(func(q: Dictionary) -> bool: return People.PASSERS.has(q["id"]))
		var first_many: int = g.queue.size()
		var last_extra := -1
		for k in g.queue.size():
			if g.queue[k].get("many", false):
				first_many = mini(first_many, k)
			if People.PASSERS.has(g.queue[k]["id"]):
				last_extra = k
		var storm: bool = "snowstorm" in g.events.active(d, g.town)
		var want := (1 if d == 1 else 2) - (1 if storm else 0)
		check(extra.size() == want and last_extra < first_many and (d > 1 or not People.PASSERS.has(g.queue[0]["id"])),
			"day %d: %d passers-by, never first nor after the rent buyers (%s)" % [d, extra.size(), g.queue.map(func(q: Dictionary) -> String: return q["id"])])
	g.skip_tips()
	g.visits.scale = 0.05
	g.day = 4
	for id: String in People.PASSERS:
		g.queue = [{"type": "seller", "id": id, "legit": true}]
		g.visits.hours = "open"
		g.state = "idle"
		g.money = 2000
		g._next_visitor()
		check(await until("at_door"), "%s rings" % id)
		check(g.figure.find_children("*", "Skeleton3D", true, false).size() > 0, "%s: their own model" % id)
		g.buzz_in()
		check(await until("talk"), "%s comes in with a %s" % [id, g.item.get("name", "?")])
		await wait(1.6)
		check(ResourceLoader.exists("res://assets/ui/portraits/%s.png" % id) and g.talk_choices().size() == 3, "%s: a portrait and three things to ask" % id)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://tools/shots/passer_%s.png" % id)
		g.talk("them")
		g.start_haggle()
		g.make_offer(maxi(1, int(g.item["floor"]) - 5))
		if g.state == "haggle":
			g.use_tactic("margin") if g.has_method("use_tactic") else null
		var before: int = g.stock.size()
		if g.state in ["haggle", "talk"]:
			g.accept_ask()
		check(g.stock.size() == before + 1, "%s: sold you the piece" % id)
		check(await until("idle"), "%s leaves" % id)
		g.ui.toggle_ledger()
		g.ui.toggle_ledger()
	check(g.ledger_customers().any(func(r: Dictionary) -> bool: return r["name"] == "A peddler"), "they are in the ledger")
	check(g.fallbacks == 0, "nobody was lost for words (%d)" % g.fallbacks)
	DirAccess.remove_absolute("user://week.save")
	print("RESULT: passers, %d failures" % fails)
	quit(1 if fails > 0 else 0)
