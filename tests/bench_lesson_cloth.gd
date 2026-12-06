extends SceneTree
## The bench lesson, brush then cloth: once the brush has done what it can (the haze), the lesson says to take the cloth; the cloth's last specks come clean by
## themselves; nobody is called in during the lesson.  Run: godot --path . -s tests/bench_lesson_cloth.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1
func _initialize() -> void:
	call_deferred("run")
func until(cond: Callable, secs: float) -> bool:
	var t := Time.get_ticks_msec()
	while not cond.call() and Time.get_ticks_msec() - t < secs * 1000.0:
		await process_frame
	return cond.call()
func run() -> void:
	DirAccess.remove_absolute("user://week.save")
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await create_timer(2.0).timeout
	g.skip_tutorial()
	g.craft.delivered = ["cleaning"]
	g.craft.legacy = false
	g.tools_owned = g.craft.tools()
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
	g.item = Items.make("music_box", g.rng, 0.0, 0)
	g.item["seller"] = "trapper"
	g._place_item()
	g._buy(50)
	g.queue = [{"type": "buyer", "id": "decorator"}]
	g.visits.next_in = -1.0
	g.state = "idle"
	await create_timer(1.0).timeout
	g.hints["off"] = false
	g.tutorial = -1
	g.to_bench()
	check(await until(func() -> bool: return g.tutor.active() and g.tutor.tag == "bench", 8.0), "the bench lesson starts at the bench")
	check(g.tutor.holds_callers(), "the lesson holds the callers back")
	var st: Dictionary = g.stock[-1]
	g.start_restore(st)
	await create_timer(2.0).timeout
	g.select_tool("soft_brush")
	await create_timer(1.0).timeout
	var n: Node3D = st["node"]
	Dirt.of(n, st["item"], "dirt").set_all(0.32)
	st["item"][Condition.KEYS["dirt"][0]] = 0.32
	for i in 8:                                              ## (the steps that need real hands, e.g. the music box's key, are passed over here)
		if g.tutor.step_id() == "cloth":
			break
		g.tutor.complete()
		await create_timer(1.3).timeout
	check(await until(func() -> bool: return g.tutor.step_id() == "cloth", 5.0), "the brush has done what it can: the lesson says cloth (at '%s')" % g.tutor.step_id())
	g.select_tool("cloth")
	await create_timer(0.5).timeout
	Dirt.of(n, st["item"], "dirt").set_all(0.04)
	st["item"][Condition.KEYS["dirt"][0]] = 0.04
	g._finish_specks(n, st["item"], ["dirt"], {"dirt": 0.6})
	check(Condition.amount(st["item"], "dirt") == 0.0, "the last specks come clean by themselves")
	check(await until(func() -> bool: return g.tutor.step_id() != "cloth", 8.0), "the lesson moves on")
	print("[lesson] %d failures" % fails)
	quit(1 if fails > 0 else 0)
