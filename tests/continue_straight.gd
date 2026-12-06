extends SceneTree
## Continue past day 1 goes straight into the shop (no establishing shot): the player camera is current, no cinema bars, the day running and the veil lifts.
## Run: godot --path . -s tests/continue_straight.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1
func _initialize() -> void:
	call_deferred("run")
func make() -> Node3D:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	return g
func run() -> void:
	DirAccess.remove_absolute("user://week.save")
	var a := make()
	await create_timer(1.5).timeout
	a.day = 3
	a.skip_tutorial()
	a._write_save(a._save_data())
	check(a.saved_day() == 3, "a day-3 week is saved")
	a.queue_free()
	await process_frame
	var g := make()
	await create_timer(1.5).timeout
	g.menu_continue()
	await create_timer(0.3).timeout
	check(g.ui._veil.color.a > 0.5 and not g.cine_cam.current, "straight in: dark, then the shop (not the establishing shot)")
	await create_timer(2.5).timeout
	check(g.day == 3 and g.cam.current and not g.ui.cinema, "day 3, the player's own camera, no cinema bars")
	check(g.ui._veil.color.a < 0.05, "the shop faded in (%.2f)" % g.ui._veil.color.a)
	check(g.state in ["idle", "walking", "at_door"], "the day is running (%s)" % g.state)
	DirAccess.remove_absolute("user://week.save")
	print("[straight] %d failures" % fails)
	quit(1 if fails > 0 else 0)
