extends SceneTree
## The music box for review: shut, half open, open, the works from above, resting on the mat, held, and playing (the cylinder turned),
## with a check that the shut lid sits square on the body. Run windowed: godot --path . -s tests/lid_shots.gd
var g: Node3D
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/lid_%s.png" % n)
func run() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(0.5)
	g.ui.set_process_input(false)
	g.skip_tutorial()
	g.visits.next_in = 999.0
	await wait(1.0)
	g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
	g.item = Items.make("music_box", g.rng, 0.0, 0)
	g.item["grime"] = 0.0
	g._place_item()
	g.ui.visible = false
	g.rest_q = Quaternion(Vector3.UP, -0.45)
	g.want_q = g.rest_q
	await wait(1.2)
	await snap("1_on_mat_open")
	var lv := g.item_node.get_node("Living") as Living
	lv.toggle("Lid")
	await wait(1.0)
	await snap("2_on_mat_shut")
	var body := g.item_node.find_child("Body", true, false) as MeshInstance3D
	var lid := g.item_node.find_child("Lid", true, false) as MeshInstance3D
	var b: AABB = Models._rel(g.item_node, body) * body.get_aabb()
	var l: AABB = Models._rel(g.item_node, lid) * lid.get_aabb()
	print("SHUT lid x %.4f..%.4f body x %.4f..%.4f  front z lid %.4f body %.4f  seam %.4f" % [l.position.x, l.end.x, b.position.x, b.end.x, l.end.z, b.end.z, l.position.y])
	g.start_inspect()
	g.ui.visible = false
	g.zoom = 0.5
	g.want_q = Quaternion(Vector3.UP, -0.55)
	await wait(1.0)
	await snap("3_held_shut")
	lv.toggle("Lid")
	await wait(Living.HINGE_TIME * 0.5)
	for p: Dictionary in lv.parts:
		if p["name"] == "Lid":
			p["t"] = 0.5
			p["target"] = 0.5
			lv._pose(p)
	await wait(0.3)
	await snap("4_held_half")
	g.want_q = Quaternion(Vector3.UP, -PI * 0.5)
	await wait(0.7)
	await snap("5_side_half")
	for p: Dictionary in lv.parts:
		if p["name"] == "Lid":
			p["target"] = 0.0
	await wait(0.8)
	g.want_q = Quaternion(Vector3.UP, -0.55)
	await wait(0.7)
	await snap("6_held_open")
	g.zoom = 0.38
	g.want_q = Quaternion(Vector3.RIGHT, 0.99)
	await wait(0.9)
	await snap("7_works_top")
	lv.wind()
	await wait(2.6)
	await snap("8_playing")
	var drum := g.item_node.find_child("Drum", true, false) as Node3D
	var a := drum.transform.basis
	await wait(0.4)
	print("PLAYING running %.1f drum turned %s" % [lv.running, not a.is_equal_approx(drum.transform.basis)])
	g.turn_item("reset")
	g.stop_inspect()
	await wait(1.5)
	await snap("9_back_on_counter")
	quit()
