extends SceneTree
## Continue on the title menu: the screen is dark the moment it is pressed, even while the second pack's curtain is up and goes (no flash of the
## default first morning behind it).  Run: godot --path . -s tests/continue_seamless.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	DirAccess.remove_absolute("user://week.save")
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await create_timer(1.5).timeout
	g.ui._veil.color.a = 0.0
	g.tiered = true
	g.late_warm = false
	g.menu_continue()
	for i in 3:
		await process_frame
	check(g.ui._veil.color.a > 0.99, "dark at once with the curtain gate pending (%.2f)" % g.ui._veil.color.a)
	print("[continue] %d failures" % fails)
	quit(1 if fails > 0 else 0)
