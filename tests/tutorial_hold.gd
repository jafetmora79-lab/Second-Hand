extends SceneTree
## A tutorial step the player has just done stays up for about a second, then fades and the next one comes: it no longer vanishes the
## moment the thing is done. A step that only needs reading (a button, an explanation) still goes quickly.
## Run: godot --headless -s tests/tutorial_hold.gd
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
func until(f: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if f.call():
			return true
		await process_frame
	return false
func run() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.seed_override = 21
	g.cinematics = false
	g.title_menu = false
	root.add_child(g)
	await wait(0.5)
	var ok := await until(func() -> bool: return g.tutor.active() and g.tutor.steps[g.tutor.at].has("done") and g.tutor._done_for < 0.0 and g.tutor._ui_alpha > 0.9, 30.0)
	check(ok, "a step that waits for the player is showing (%s)" % g.tutor.step_id())
	if not ok:
		quit(1)
		return
	var id: String = g.tutor.step_id()
	g.tutor.complete()                                       ## the player has done it
	await wait(0.5)
	check(g.tutor.step_id() == id and g.tutor._ui_alpha > 0.9, "half a second after it is done the note is still up (%s, alpha %.2f)" % [g.tutor.step_id(), g.tutor._ui_alpha])
	await wait(0.4)
	check(g.tutor.step_id() == id, "and still the same step at 0.9 s")
	var moved := await until(func() -> bool: return g.tutor.step_id() != id or not g.tutor.active(), 2.0)
	check(moved, "then it moves on (%s)" % g.tutor.step_id())
	print("FAILS ", fails)
	quit(1 if fails > 0 else 0)
