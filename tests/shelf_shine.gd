extends SceneTree
## A restored piece back on its shelf keeps its aura and stars; Expert Insight on a clean piece at the bench shows no loose specks.
## Run windowed: godot --path . --resolution 1280x720 -s tests/shelf_shine.gd; shots go to tools/shots/ss_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/ss_%s.png" % n)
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
	g.tools_owned = ["soft_brush", "cloth", "screwdriver", "rust_brush", "tweezers", "oiler", "adhesive", "pliers"]
	g.bench_tools.set_owned(g.tools_owned)
	for k in ["pocket_watch", "canteen"]:
		g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
		g.item = Items.make(k, g.rng, 0.0)
		g._place_item()
		g._buy(50)
		await wait(0.3)
	g.state = "idle"
	g.figure = null
	await wait(0.8)
	g.to_bench()
	await wait(1.2)
	var st: Dictionary = g.stock[0]
	g.start_restore(st)
	if g.tutor.active():
		g.tutor.skip()
	await wait(3.0)
	for d: Dirt in Dirt.all(st["node"], st["item"]):
		d.set_all(0.0)
		st["item"][Condition.KEYS[d.layer][0]] = 0.0
	g._rubbed = true
	await wait(0.8)
	g.set_seek(true)
	await wait(0.8)
	await snap("insight_clean")
	g.set_seek(false)
	await wait(4.0)
	g.queue.clear()
	g.stop_restore()
	await wait(2.0)
	print("restored ", st["item"].get("restored", false), " unfinished ", Restore.unfinished(st["item"]), " shiners ", g.ui._shelf_shiners().size())
	g.state = "shots"
	var at: Vector3 = (st["node"] as Node3D).global_position
	var from := at + Vector3(0, 0.25, 0.9) if at.z < 0.0 else at + Vector3(0, 0.25, -0.9)
	if absf(at.x) > 2.0:
		from = at + Vector3(-signf(at.x) * 0.9, 0.25, 0)
	g.cam.global_transform = Transform3D(Basis.looking_at(at - from), from)
	g.cam.fov = 55.0
	g.ui.hide_speech()
	g.ui.hide_actions()
	await wait(0.5)
	await snap("shelf_after")
	await wait(0.4)
	await snap("shelf_after2")
	quit()
