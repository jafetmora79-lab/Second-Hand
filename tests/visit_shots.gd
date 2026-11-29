extends SceneTree
## Callers and opening hours on screen: the shop's hours buttons, a ring while you're at the bench, the door on the monitor, the caller
## let in, the offer to take the job up again, closed for a while, and closed for the day.
## Run windowed: godot --path . -s tests/visit_shots.gd; shots go to tools/shots/visit_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/visit_%s.png" % n)
func until(g: Node, want: String, secs: float) -> void:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while g.state != want and Time.get_ticks_msec() < end:
		await process_frame
	print("state ", g.state, " (wanted ", want, ")")
func run() -> void:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(0.5)
	g.ui.set_process_input(false)
	g.skip_tutorial()
	g.money = 2000
	# a piece on the shelf to work on
	g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
	g.item = Items.make("compass", g.rng, 0.0)
	g._place_item()
	g._buy(50)
	await wait(1.0)
	g.visits.open_day(false)
	g.visits.next_in = 999.0
	g.queue = [{"type": "seller", "id": "drifter"}, {"type": "seller", "id": "widow"}, {"type": "buyer", "id": "decorator"}]
	g.ui.hide_speech()
	g.ui.hide_actions()
	g._aim_at(Vector3.ZERO)
	await wait(1.5)
	await snap("1_open")
	g.start_restore(g.stock[0])
	await wait(2.5)
	g.visits.next_in = 0.2
	await until(g, "at_door", 20.0)
	await wait(1.0)
	await snap("2_ring_at_bench")
	g.answer_door()
	await wait(2.0)
	await snap("3_monitor")
	g.buzz_in()
	await until(g, "talk", 30.0)
	await wait(1.0)
	await snap("4_talk_first")
	for i in 6:                                              ## read on, as a player would, to the choices
		var ev := InputEventKey.new()
		ev.keycode = KEY_SPACE
		ev.pressed = true
		g.ui.set_process_input(true)
		Input.parse_input_event(ev)
		await wait(0.5)
	g.ui.set_process_input(false)
	await snap("5_talk_choices")
	g.decline()
	Engine.time_scale = 4.0
	await until(g, "idle", 30.0)
	Engine.time_scale = 1.0
	g.visits.next_in = 999.0
	g._aim_at(Vector3.ZERO)
	await wait(2.0)
	await snap("6_resume_offered")
	g.set_hours("paused")
	await wait(1.0)
	await snap("7_closed_a_while")
	g.set_hours("closed")
	await wait(1.0)
	await snap("8_closed_for_day")
	g.resume_restore()
	await wait(2.5)
	await snap("9_after_hours_bench")
	quit()
