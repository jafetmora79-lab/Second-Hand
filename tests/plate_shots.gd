extends SceneTree
## The Harlan music box's plate with the lid open, part way and shut, seen from behind and from above-behind (tools/shots/plate_*).
## PREFIX=before|after names them. Windowed: godot --resolution 1280x720 -s tests/plate_shots.gd
var g: Node3D
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://tools/shots")
	var prefix := OS.get_environment("PREFIX")
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await wait(0.5)
	g.skip_tutorial()
	g.queue.clear()
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	g.item = Story.new().make_item("box", rng)
	g.item["seller"] = "trapper"
	g._place_item()
	g.state = "talk"
	g.start_inspect()
	await wait(1.0)
	var lv: Living = g._living()
	var lid: Dictionary = lv.parts.filter(func(p: Dictionary) -> bool: return p["type"] == "hinge")[0]
	for view: Array in [["back", Quaternion(Vector3.UP, PI * 0.86)], ["side", Quaternion(Vector3.UP, PI * 0.6)]]:
		g.want_q = view[1]
		g.pivot.quaternion = view[1]
		for t: float in [0.0, 0.5, 1.0]:
			lid["t"] = t
			lid["target"] = t
			lv._pose(lid)
			lv._follow(lid)
			await wait(0.8)
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.get_region(Rect2i(340, 90, 600, 520)).save_png("res://tools/shots/plate_%s_%s_%d.png" % [prefix, view[0], int(t * 100)])
	quit()
