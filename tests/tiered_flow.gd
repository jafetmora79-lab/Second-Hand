extends SceneTree
## The web's two-pack flow on the desktop: the menu is ready after only the core cast and piece are drawn, the late pack mounts,
## and the first caller that isn't the tutorial's waits behind the curtain until the rest is drawn, then comes in.
## Run: godot --path . -s tests/tiered_flow.gd -- --tiered-test --late-pack=build/tier/late.pck
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var t0 := Time.get_ticks_msec()
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	while Perf.menu_ready < 0 and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	check(Perf.menu_ready > 0, "the menu came up (%d ms)" % (Time.get_ticks_msec() - t0))
	check(g.tiered, "tiered mode is on")
	check(not g.late_warm, "the rest isn't drawn yet")
	var pack := LatePack.ensure(self)
	var w := Time.get_ticks_msec()
	while not pack.mounted and Time.get_ticks_msec() - w < 20000:
		await process_frame
	check(pack.mounted, "the late pack mounted")
	g.tutorial = -1                                   ## no guided first caller: the first one is an ordinary caller
	g._leave_title()
	g._start_day()
	await create_timer(1.0).timeout
	var t1 := Time.get_ticks_msec()
	g._next_visitor()
	check(not g.late_warm and g._late_gating, "an ordinary caller waits behind the curtain")
	while g._late_gating and Time.get_ticks_msec() - t1 < 120000:
		await process_frame
	check(g.late_warm, "the rest was drawn behind the curtain (%d ms)" % (Time.get_ticks_msec() - t1))
	await create_timer(1.0).timeout
	check(not g.visitor.is_empty(), "and then the caller came in")
	print("[tiered] %d failures" % fails)
	quit(1 if fails > 0 else 0)
