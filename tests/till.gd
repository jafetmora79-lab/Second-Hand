extends SceneTree
## The cash register's sums: the arithmetic, the keys' layout, the window going back to the balance after three seconds or a sale,
## and nothing in the shop changed by playing with it. Windowed it saves tools/shots/till_*. Run: godot --headless -s tests/till.gd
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
func sum(keys: String) -> String:
	var c := TillCalc.new()
	for k: String in keys.split(" "):
		c.press(k)
	return c.text()
func window() -> String:
	return (g.shop["node"].find_child("Amount", true, false) as Label3D).text
func tap(keys: String) -> void:
	for k: String in keys.split(" "):
		g.use_till("Key_" + k)
		await wait(0.05)
func run() -> void:
	for case: Array in [["2 add 2 eq", "4"], ["1 2 add 7 eq", "19"], ["9 sub 1 5 eq", "-6"], ["6 mul 7 eq", "42"], ["1 div 4 eq", "0.25"],
			["1 2 dot 5 mul 4 eq", "50"], ["dot 1 add dot 2 eq", "0.3"], ["2 add 3 mul 4 eq", "20"], ["2 add 3 add", "5"], ["5 00", "500"],
			["5 div 0 eq", "Error"], ["5 div 0 eq 7", "7"], ["1 2 3 back", "12"], ["1 2 clear", "0"], ["2 add 2 eq 9", "9"],
			["2 add 2 eq add 1 eq", "5"], ["8 add sub 3 eq", "5"], ["9 9 9 9 9 mul 9 9 9 9 9 eq", "Error"], ["0 0 7", "7"],
			["1 2 3 4 5 6 7 8 9", "12345678"], ["1 dot dot 5", "1.5"], ["1 div 3 eq", "0.3333"]]:
		check(sum(case[0]) == case[1], "%s -> %s (%s)" % [case[0], case[1], sum(case[0])])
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
	await wait(0.3)
	var holder: Node3D = g.shop["node"].find_child("CashRegister", true, false)
	var keys: Array = holder.find_children("Key_*", "Node3D", true, false)
	check(keys.size() == 20, "twenty keys (%d)" % keys.size())
	# laid out as a ten-key machine: seen from your seat, rows from back to front, left to right
	var local := func(n: String) -> Vector3: return holder.to_local((holder.find_child("Key_" + n, true, false) as Node3D).global_position)
	var rows := [["7", "8", "9", "div", "clear"], ["4", "5", "6", "mul", "back"], ["1", "2", "3", "sub", "ns"], ["0", "00", "dot", "add", "eq"]]
	var laid := true
	for r in 4:
		for c in 5:
			var p: Vector3 = local.call(rows[r][c])
			if c > 0 and not p.z > (local.call(rows[r][c - 1]) as Vector3).z + 0.02:      ## (+z is the player's right)
				laid = false
			if r > 0 and not p.y < (local.call(rows[r - 1][c]) as Vector3).y - 0.01:
				laid = false
	check(laid, "7 8 9 at the top, 1 2 3 below, 0 at the front, left to right")
	var money: int = g.money
	check(window() == "$%d" % money, "at rest the window shows the money in the till (%s)" % window())
	await tap("2 add 2")
	check(window() == "2", "typing shows the number (%s)" % window())
	await tap("eq")
	check(window() == "4", "2 + 2 = 4 in the window (%s)" % window())
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tools/shots/till_sum.png")
	await wait(2.3)
	check(window() == "4", "still there before three seconds")
	await wait(1.0)
	check(window() == "$%d" % money and not g.till_calc.active, "left alone, back to the balance (%s)" % window())
	await tap("7")
	await wait(2.0)
	await tap("8")
	await wait(2.0)
	check(window() == "78", "each key gives another three seconds (%s)" % window())
	check(g.money == money and g.stock.is_empty(), "nothing in the shop changed")
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
	g.item = Items.make("music_box", g.rng, 0.0, 0)
	g.item["seller"] = "trapper"
	g._place_item()
	g.state = "talk"
	await tap("5 5")
	g._buy(40)
	await process_frame
	check(window() == "$%d" % (money - 40), "a purchase clears the sum and shows the new balance (%s)" % window())
	await wait(0.5)
	var drawer: Node3D = holder.find_child("Drawer", true, false)
	check(drawer.position.distance_to(holder.get_meta("shut")) > 0.03, "and the drawer rings open")
	await wait(2.0)
	g.use_till("Key_ns")
	await wait(0.7)
	check(drawer.position.distance_to(holder.get_meta("shut")) > 0.03 and not g.till_calc.active, "NO SALE opens the drawer")
	# ---------------- holding Z: a closer look, toward what the mouse was over
	g.visitor = {}
	g.state = "idle"
	g.ui.hide_speech()
	g.ui.hide_actions()
	g.talk_focus = false
	await wait(2.5)
	var plain_fov: float = g.cam.fov
	var spot: Vector3 = holder.global_position + Vector3(0, 0.12, 0)
	var before: Rect2 = g.screen_rect_of(holder)
	var down := InputEventKey.new()
	down.keycode = KEY_Z
	down.physical_keycode = KEY_Z
	down.pressed = true
	Input.parse_input_event(down)
	Input.flush_buffered_events()
	g._zoom_dir = (spot - g.cam.global_position).normalized()          ## (the pointer put over the register, in the game only)
	g._zoom_state = "shop"
	await wait(1.5)
	var near: Rect2 = g.screen_rect_of(holder)
	var screen := root.get_visible_rect()
	check(g.cam.fov < plain_fov * 0.5 and near.size.y > before.size.y * 1.4, "holding Z brings it closer (%.0f -> %.0f px tall)" % [before.size.y, near.size.y])
	check(screen.encloses(near), "the whole register in view %s" % near)
	var key: Node3D = holder.find_child("Key_5", true, false)
	var at: Vector2 = g.cam.unproject_position(key.global_transform * Vector3(0, 0.017, 0))
	check(g.till_at(at) == "Key_5", "and its keys can be pointed at there (%s)" % g.till_at(at))
	g.use_till("Key_5")
	await wait(0.1)
	check(window() == "5", "and pressed")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tools/shots/till_zoom.png")
	down.pressed = false
	Input.parse_input_event(down)
	Input.flush_buffered_events()
	await wait(1.5)
	check(absf(g.cam.fov - plain_fov) < 1.0 and g._zoom_dir == Vector3.ZERO, "let go, the view steps back (%.1f)" % g.cam.fov)
	down.pressed = true
	Input.parse_input_event(down)
	Input.flush_buffered_events()
	g._zoom_dir = (spot - g.cam.global_position).normalized()
	g._zoom_state = "shop"
	await wait(0.3)
	g._aim_at(g.monitor_screen)                                ## the view turned to the door (a ring)
	await wait(0.3)
	check(g._zoom_dir == Vector3.ZERO, "the view turned elsewhere lets the zoom go, Z still down")
	g._aim_at(Vector3.ZERO)
	await wait(0.3)
	check(g._zoom_dir == Vector3.ZERO, "until Z is pressed again")
	down.pressed = false
	Input.parse_input_event(down)
	Input.flush_buffered_events()
	await wait(0.3)
	g.to_bench()
	await wait(2.5)
	var bench_fov: float = g.cam.fov
	down.pressed = true
	Input.parse_input_event(down)
	Input.flush_buffered_events()
	await wait(0.8)
	check(absf(g.cam.fov - bench_fov) < 0.5, "no zoom at the workbench")
	down.pressed = false
	Input.parse_input_event(down)
	print("RESULT: till, %d failures" % fails)
	DirAccess.remove_absolute("user://week.save")
	quit(1 if fails > 0 else 0)
