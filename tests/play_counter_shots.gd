extends SceneTree
## The counter's playthings on screen: the banker's lamp on and off, the cash register where it stands and close up, its drawer open.
## Lit as a real week is (after the day's opening shot). Run windowed: godot --resolution 1280x720 -s tests/play_counter_shots.gd
var g: Node3D
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tools/shots/ct_%s.png" % n)
## Looks about from the counter.
func look(yaw: float, pitch: float) -> void:
	g.look_yaw = yaw
	g.look_pitch = pitch
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://tools/shots")
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await wait(0.5)
	g.skip_tutorial()
	g.hints["off"] = true
	g.queue.clear()
	g.state = "idle"
	g.visits.next_in = 9999.0
	Shop.light_front(g.shop["node"], true)
	Shop.set_room_lights(g.shop["node"], 0.15)
	Shop.light_front(g.shop["node"], false)
	await wait(2.5)
	await snap("1_counter_lamp_on")
	var lr: Rect2 = g.screen_rect_of(g.shop["desk_lamp"]["node"])
	var tr: Rect2 = g.screen_rect_of(g.shop["node"].find_child("CashRegister", true, false))
	print("RESULT: lamp ", lr, " register ", tr, " gap ", tr.position.x - lr.end.x, " of screen ", root.get_visible_rect().size)
	g.pull_lamp()
	await wait(1.2)
	await snap("2_counter_lamp_off")
	g.pull_lamp()
	await wait(1.2)
	for k: Array in [["3_right", -0.55, -0.35], ["4_right_far", -0.95, -0.45]]:
		look(k[1], k[2])
		await wait(1.5)
		await snap(k[0])
	g.use_till("Key_ns")
	await wait(0.8)
	await snap("5_drawer_open")
	# close up, from where your hand would be
	var holder: Node3D = g.shop["node"].find_child("CashRegister", true, false)
	var c := Camera3D.new()
	g.add_child(c)
	c.fov = 38.0
	var at := holder.global_position + Vector3(0, 0.12, 0)
	var eye := at + holder.global_transform.basis * Vector3(-0.6, 0.32, 0.24)
	c.transform = Transform3D(Basis.looking_at(at - eye), eye)
	c.current = true
	g.ui.visible = false
	await wait(2.0)
	await snap("6_register")
	g.use_till("Drawer")
	await wait(0.5)
	await snap("7_register_open")
	g.use_till("Drawer")
	c.queue_free()
	g.cam.current = true
	g.ui.visible = true
	look(0.0, 0.0)
	await wait(1.0)
	# clicked as the player would: every part that can be pointed at from the counter
	var found := {}
	var size := root.get_visible_rect().size
	for y in range(int(size.y * 0.45), int(size.y), 4):
		for x in range(int(size.x * 0.6), int(size.x), 4):
			var p: String = g.till_at(Vector2(x, y))
			if p != "" and not found.has(p):
				found[p] = Vector2(x, y)
	print("RESULT: pointable from the counter %d of 22: %s" % [found.size(), found.keys()])
	var key: Node3D = holder.find_child("Key_5", true, false)
	var rest := key.position
	var money: int = g.money
	g.use_till("Key_5")
	var down := 0.0
	for i in 12:
		await process_frame
		down = maxf(down, key.position.distance_to(rest))
	await wait(0.5)
	var drawer: Node3D = holder.find_child("Drawer", true, false)
	var shut := drawer.position
	g.use_till("Key_ns")
	await wait(0.8)
	var out := drawer.position.distance_to(shut)
	await wait(1.4)
	print("RESULT: key down %.4f and back %s; drawer out %.3f and shut %s; money unchanged %s" % [down, key.position.is_equal_approx(rest), out, drawer.position.is_equal_approx(shut), g.money == money])
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
	g.item = Items.make("music_box", g.rng, 0.0, 0)
	g.item["seller"] = "trapper"
	g._place_item()
	g.state = "talk"
	g.start_inspect()
	await wait(1.8)
	await snap("8_appraising")
	g.stop_inspect()
	await wait(1.2)
	g._buy(40)
	await wait(0.7)
	await snap("9_sale")
	quit()
