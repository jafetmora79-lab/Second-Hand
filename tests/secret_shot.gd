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
	Dirt.show(st["node"], st["item"])
	for l: String in Condition.LAYERS:
		if st["item"].has(Condition.KEYS[l][0]):
			Dirt.of(st["node"], st["item"], l).set_all(0.0)
	g._restored(st, true)
	await create_timer(2.0).timeout
	for c: Dictionary in st["item"]["clues"]:
		print("secret clue ", c["id"], " pos ", c.get("pos"), " on ", c.get("on_surface"), " at_screen ", g.cam.unproject_position(ClueMount.at(st["node"], c)) if c.has("pos") else null)
	print("secret ring ", g.ui._secret.get_child_count() if g.ui._secret != null else -1, " ", g.ui._secret.get_child(1).position if g.ui._secret != null and g.ui._secret.get_child_count() > 1 else null)
	for ch in st["node"].get_children():
		print("secret child ", ch.name, " ", ch.get_class(), " ", ch.get_meta("clue_id", ""))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			root.get_texture().get_image().save_png(a.substr(7))
	quit()
