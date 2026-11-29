extends SceneTree
## Phase 5 on screen: the bench's choices with the tool catalogue, the catalogue itself, a repair card waiting on a tool the bench hasn't
## got, and the roll once the tools are bought. Run windowed: godot --path . -s tests/catalogue_shots.gd; shots to tools/shots/cat_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/cat_%s.png" % n)
func run() -> void:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(0.5)
	g.ui.set_process_input(false)
	g.skip_tutorial()
	g.queue = [{"type": "buyer", "id": "decorator"}]
	g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
	g.item = Items.make("compass", g.rng, 0.0, 0)
	g._place_item()
	g._buy(50)
	await wait(0.5)
	var t0 := Time.get_ticks_msec()
	while g.state != "at_door" and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	await wait(1.0)
	g.ui.hide_speech()
	g.ui.hide_actions()
	g.ui.hide_feed()
	g.ui.set_tag("")
	g.state = "idle"
	g.talk_focus = false
	g._aim_at(g.BENCH_SPOT)
	await wait(2.0)
	await snap("bench_choices")
	g.show_catalogue()
	await wait(0.3)
	await snap("catalogue")
	var st: Dictionary = g.stock[0]
	(st["item"]["repair"]["done"] as Array).append_array(["dial", "case", "pin_out"])
	g.start_restore(st)
	await wait(4.0)
	await snap("locked_step")
	g.stop_restore()
	await wait(1.0)
	g.buy_tool("oiler")
	g.buy_tool("tweezers")
	g._aim_at(g.BENCH_SPOT)
	await wait(1.5)
	g.show_catalogue()
	await wait(0.3)
	await snap("bought")
	quit()
