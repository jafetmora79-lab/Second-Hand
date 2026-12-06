extends SceneTree
## The cloth finishes what the brush leaves: on caked dirt it takes nothing; after the brush, it does.  Run: godot --path . -s tests/cloth_gate.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1
func _initialize() -> void:
	call_deferred("run")
func rub(g: Node3D, st: Dictionary, tool_: String, passes: int) -> void:
	g.select_tool(tool_)
	for i in 4:
		await process_frame
	var box: Rect2 = g.screen_rect_of(st["node"])
	for p in passes:
		var y := box.position.y + 10.0 + float(p % 12) * 20.0
		for k in 10:
			var x := lerpf(box.position.x, box.end.x, float(k) / 9.0)
			g.bench_mouse = Vector2(x, y)
			g._scrub(Vector2(40, 0), g.bench_mouse)
			await process_frame
func run() -> void:
	DirAccess.remove_absolute("user://week.save")
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await create_timer(2.0).timeout
	g.skip_tutorial()
	g.hints["off"] = true
	g.state = "idle"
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
	await create_timer(1.0).timeout
	g.to_bench()
	await create_timer(1.0).timeout
	var st: Dictionary = g.stock[-1]
	g.start_restore(st)
	await create_timer(2.0).timeout
	var d0 := Condition.amount(st["item"], "dirt")
	await rub(g, st, "cloth", 12)
	var d1 := Condition.amount(st["item"], "dirt")
	check(d0 > Restore.HAZE and absf(d1 - d0) < 0.02, "the cloth takes no caked dirt (%.2f -> %.2f)" % [d0, d1])
	await rub(g, st, "soft_brush", 30)
	var d2 := Condition.amount(st["item"], "dirt")
	check(d2 < d0 - 0.1, "the brush lifts the loose dirt (%.2f -> %.2f)" % [d1, d2])
	print("[cloth] %d failures" % fails)
	quit(1 if fails > 0 else 0)
