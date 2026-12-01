extends SceneTree
## The picture on the closing page: the shop from the lane at dusk, lamplit, the mountain behind (what stands in front is hidden for
## it). Run windowed, then bring it down to pixel art:  godot --resolution 920x880 -s tools/render_closing_night.gd
##                                                      python tools/make_closing_art.py
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func run() -> void:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	root.add_child(g)
	await wait(1.0)
	g.skip_tutorial()
	g.queue.clear()
	g.state = "idle"
	g.visits.next_in = 9999.0
	g._shot_begin()
	g.ui.visible = false
	Outside.clear_pan(g.get_node("Outside"))
	Shop.set_sign(g.shop.get("sign"), 1.0)
	# for the picture, clear what stands between the lane and the shop
	var hidden := 0
	for n in g.get_node("Outside").find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.mesh == null:
			continue
		var box: AABB = m.global_transform * m.get_aabb()
		var c := box.get_center()
		if c.z < -5.2 and c.z > -40.0 and absf(c.x) < 15.0 and (box.size.y > 0.7 and box.size.x < 14.0 or (box.size.y < 0.4 and c.y > 0.2 and box.size.x > 1.2)):
			m.visible = false
			hidden += 1
	print("hidden ", hidden)
	var views := [[Vector3(5.2, 3.0, -15.0), Vector3(-0.9, 2.75, -2.5), 50.0]]
	Outside.set_time(0.78)
	g.cine_cam.fov = views[0][2]
	g.cine_cam.transform = Transform3D(Basis.looking_at((views[0][1] as Vector3) - views[0][0]), views[0][0])
	var w: Rect2 = Shop.FRONT_WINDOW
	var lamp := func(at: Vector3, energy: float, reach: float) -> void:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.42)
		l.light_energy = energy
		l.omni_range = reach
		l.position = at
		g.add_child(l)
	# the shop itself, lamplit, seen through its own glass
	lamp.call(Vector3(w.get_center().x - 0.5, 2.0, -3.0), 2.2, 3.2)
	lamp.call(Vector3(w.get_center().x + 0.7, 1.4, -3.3), 1.2, 2.2)
	lamp.call(Vector3(Shop.DOOR.x, 1.9, -3.4), 1.4, 2.2)
	lamp.call(Vector3(w.get_center().x, 1.2, -4.8), 0.5, 2.4)                       ## its spill on the snow
	await wait(0.8)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tools/shots/far_pick.png")
	quit()
