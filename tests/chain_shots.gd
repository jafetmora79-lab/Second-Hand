extends SceneTree
## The watch's chain on screen: settled on the mat, held, during a quick turn, a moment after, settled again, upside down, on the bench.
## It also checks the links stay together and out of the case. Run windowed: godot --path . -s tests/chain_shots.gd
var g: Node3D
var fails := 0
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/chain_%s.png" % n)
func check(n: String) -> void:
	var lv: Living = g.item_node.get_node("Living")
	var c := lv.chain
	var p := c.points()
	var seg: float = c.length / c.count * c.global_transform.basis.get_scale().x
	var worst := 0.0
	var inside := 0
	var inv := c.global_transform.affine_inverse()
	for i in p.size() - 1:
		worst = maxf(worst, absf(p[i].distance_to(p[i + 1]) - seg) / seg)
	for i in range(3, p.size()):
		var m: Vector3 = inv * p[i] + c.position
		if Vector2(m.x, m.y).length() < c.case_radius * 0.9 and absf(m.z) < c.case_half * 0.8:
			inside += 1
	var low := INF
	for q in p:
		low = minf(low, q.y)
	var ok := worst < 0.2 and inside == 0 and p[0].distance_to(c.global_position) < 0.001 and low >= c.floor_y - 0.003
	if not ok:
		fails += 1
	print("CHAIN %-10s stretch %.1f%% inside %d lowest %.3f floor %.3f asleep %s %s" % [n, worst * 100.0, inside, low, c.floor_y, c.asleep(), "ok" if ok else "FAIL"])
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
	g.item = Items.make("pocket_watch", g.rng, 0.0, 0)
	g.item["grime"] = 0.0
	g._place_item()
	g.ui.visible = false
	g.rest_q = Quaternion(Vector3.UP, 0.25)
	g.want_q = g.rest_q
	await wait(2.5)
	check("mat")
	await snap("1_mat")
	g.start_inspect()
	g.ui.visible = false
	g.zoom = 0.6
	await wait(2.5)
	check("held")
	await snap("2_held")
	for k in 6:
		g.turn_item("left" if k % 2 == 0 else "tip_up")
		await wait(0.09)
		check("turning%d" % k)
	await snap("3_turning")
	await wait(0.25)
	await snap("4_swinging")
	check("swinging")
	await wait(4.0)
	await snap("5_settled")
	check("settled")
	g.turn_item("reset")
	await wait(0.5)
	g.turn_item("flip")
	await wait(0.2)
	await snap("6_flipping")
	check("flipping")
	await wait(3.5)
	await snap("7_upside_down")
	check("upside")
	g.zoom = 0.4
	await wait(0.6)
	check("zoomed")
	g.turn_item("reset")
	g.stop_inspect()
	await wait(2.5)
	check("back")
	await snap("8_back")
	print("RESULT: chain, %d failures" % fails)
	quit()
