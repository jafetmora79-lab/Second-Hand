extends SceneTree
## Cleans a music box and pictures the hidden engraving on the bench: -- --shot=<path>.
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	DirAccess.remove_absolute("user://week.save")
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await create_timer(2.0).timeout
	g.skip_tutorial()
	g.craft.delivered = ["cleaning"]
	g.tools_owned = g.craft.tools()
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
	g.item = Items.make("music_box", g.rng, 0.0, 0)
	g.item["secret_mark"] = Secrets.mark("music_box")
	g._place_item()
	g._buy(50)
	g.queue = []
	g.visits.next_in = -1.0
	g.state = "idle"
	await create_timer(3.0).timeout
	g.to_bench()
	await create_timer(3.0).timeout
	var st: Dictionary = g.stock[-1]
	g.start_restore(st)
	await create_timer(2.5).timeout
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			out = a.substr(7)
	var n: Node3D = st["node"]
	var it: Dictionary = st["item"]
	Dirt.show(n, it)
	var c: Dictionary = it["secret_mark"]
	var now := Basis.looking_at(-ClueMount.facing(n, c), (n.global_transform.basis * Vector3.UP).normalized())
	var want := Basis.looking_at(-(g.cam.global_position - n.global_position).normalized(), g.cam.global_transform.basis.y)
	g.bench_q = (want * now.inverse()).get_rotation_quaternion() * g.bench_q
	await create_timer(1.0).timeout
	root.get_texture().get_image().save_png(out.replace(".png", "_1.png"))
	var side := Models._frame(c["normal"]).x * float(c["w"])
	for i in 14:                                             ## a few strokes over the left half of the writing
		for layer: Dirt in Dirt.all(n, it):
			layer.rub((c["pos"] as Vector3) - side * (0.45 - 0.03 * i), c["normal"], 0.022, 0.5)
	for layer: Dirt in Dirt.all(n, it):
		layer.flush()
		layer.store(it)
	await create_timer(1.0).timeout
	root.get_texture().get_image().save_png(out.replace(".png", "_2.png"))
	for layer: Dirt in Dirt.all(n, it):
		layer.set_all(0.0)
		layer.store(it)
	await create_timer(2.0).timeout
	root.get_texture().get_image().save_png(out.replace(".png", "_3.png"))
	print("secret found: ", it.has("secret"))
	quit()
