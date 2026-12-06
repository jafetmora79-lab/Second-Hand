extends SceneTree
## The web's two-pack flow on the desktop: the menu is ready after only the core cast and piece are drawn, the late pack mounts,
## and the first caller that isn't the tutorial's comes in with no curtain once the pack is here (the rest is prepared a stage at a time).
## Run: godot --path . -s tests/tiered_flow.gd -- --tiered-test --late-pack=build/tier/late.pck
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.title_menu = false
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	await create_timer(1.0).timeout
	g.tiered = true                                   ## (the web's two-pack build, on the desktop: the core cast and piece only so far)
	g.late_warm = false
	g.prep_on = false
	var pack := LatePack.ensure(self)
	var w := Time.get_ticks_msec()
	while not pack.mounted and Time.get_ticks_msec() - w < 20000:
		await process_frame
	check(pack.mounted, "the late pack mounted")
	g.tutorial = -1                                   ## no guided first caller: the first one is an ordinary caller
	g.skip_tutorial()
	g.queue.clear()
	g.queue.append({"type": "seller", "id": "widow", "legit": true})
	g.state = "idle"
	var t1 := Time.get_ticks_msec()
	g._next_visitor()
	check(g.late_warm and not g._late_gating and g.prep_on, "with the pack already here, no curtain: the rest is prepared quietly")
	check(g.stock_ready() or g.prep.urgent_pending(Prep.LATER) > 0, "the stock is reported ready only once the next callers are prepared")
	g.tutor.start([{"id": "ledger", "hold": true, "text": "x", "done": func() -> bool: return false}], "tour")
	var waited := Time.get_ticks_msec()
	while g.prep.urgent_pending(Prep.LATER) > 0 and Time.get_ticks_msec() - waited < 60000:
		await process_frame
	check(g.stock_ready(), "behind the ledger lesson the next callers' work is done (%d ms)" % (Time.get_ticks_msec() - waited))
	print("[tiered] left after the lesson: SOON ", g.prep.urgent_pending(Prep.SOON), " LATER ", g.prep.urgent_pending(Prep.LATER), " copies ", g.prep.urgent_pending(Prep.LATER + 1) - g.prep.urgent_pending(Prep.LATER), " cur ", g.prep._cur.get("key", ""))
	g.tutor.drop()
	await create_timer(1.0).timeout
	check(not g.visitor.is_empty(), "and the caller came in (%d ms)" % (Time.get_ticks_msec() - t1))
	print("[tiered] %d failures" % fails)
	quit(1 if fails > 0 else 0)
