extends SceneTree
## Cleaning as the player does it: strokes of the mouse over the piece through the game's own _scrub, turned to every side, brush first,
## then cloth. The brush must take its half (no less, wherever it has been before) and the cloth must finish the job.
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
## One pass: every side turned to the eye, rubbed in lines across the screen.
func pass_over(n: Node3D) -> void:
	for turn: Vector2 in [Vector2(0, 0), Vector2(PI / 2, 0), Vector2(PI, 0), Vector2(-PI / 2, 0), Vector2(0, PI / 2), Vector2(0, -PI / 2), Vector2(0, PI), Vector2(0, 2.3), Vector2(0, -2.3), Vector2(PI / 2, PI / 2), Vector2(PI, 2.3)]:
		g.bench_q = Quaternion(Vector3.UP, turn.x) * Quaternion(Vector3.RIGHT, turn.y)
		await wait(0.35)
		var r: Rect2 = g.screen_rect_of(n)
		var y := r.position.y
		while y < r.end.y:
			var x := r.position.x
			while x < r.end.x:
				g._scrub(Vector2(14, 0), Vector2(x, y))
				x += 14.0
			y += 14.0
			await process_frame
func run() -> void:
	g = load("res://scripts/main.gd").new()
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
	g._buy(50)
	g.queue = []
	g.visits.next_in = -1.0
	g.state = "idle"
	g.hints["off"] = true
	await wait(1.0)
	g.to_bench()
	await wait(3.0)
	var st: Dictionary = g.stock[-1]
	g.start_restore(st)
	await wait(2.5)
	var n: Node3D = st["node"]
	var it: Dictionary = st["item"]
	g.select_tool("soft_brush")
	g.skip_tool_card("soft_brush")
	await wait(0.5)
	for i in 4:
		await pass_over(n)
		print("brush pass ", i + 1, ": ", roundi(100.0 * Restore.clean_share(it, g.tools_owned)), "% clean")
	var after_brush := Restore.clean_share(it, g.tools_owned)
	check(after_brush >= 0.5 and after_brush <= 0.6, "the brush takes about half (%.0f%%)" % (after_brush * 100.0))
	g.select_tool("cloth")
	g.skip_tool_card("cloth")
	await wait(0.5)
	for i in 3:
		await pass_over(n)
		print("cloth pass ", i + 1, ": ", roundi(100.0 * Restore.clean_share(it, g.tools_owned)), "% clean")
	check(Restore.clean_share(it, g.tools_owned) >= 0.99, "the cloth finishes it")
	quit()
