extends SceneTree
## Every antique in the catalog under the game's own inspection camera and light: six sides and a three-quarter view, shut and then with
## whatever opens opened. Run windowed: godot --path . -s tests/catalog_shots.gd -- <tag> [kind] ; shots go to tools/shots/cat_<tag>_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
var tag := "before"
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/cat_%s_%s.png" % [tag, n])
## How each side is turned to the eye (the inspection camera looks down at about 33 degrees).
const VIEWS := {"q": Vector3(0.0, -0.6, 0), "front": Vector3.ZERO, "back": Vector3(0, PI, 0), "left": Vector3(0, PI * 0.5, 0),
	"right": Vector3(0, -PI * 0.5, 0), "top": Vector3(0.99, 0, 0), "bottom": Vector3(-2.15, 0, 0)}
func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		tag = args[0]
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(0.5)
	g.ui.set_process_input(false)
	g.skip_tutorial()
	g.visits.next_in = 999.0
	await wait(1.0)
	var kinds: Array = Items.KINDS.keys() if args.size() < 2 else Array(args[1].split(","))
	for kind: String in kinds:
		g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
		g.item = Items.make(kind, g.rng, 0.0, 0)
		g.item["grime"] = 0.0
		g._place_item()
		await wait(0.5)
		g.ui.visible = false
		g.rest_q = Quaternion.IDENTITY
		g.want_q = g.rest_q
		await wait(0.6)
		await snap("%s_mat" % kind)
		g.start_inspect()
		g.ui.visible = false
		g.zoom = 0.55
		var lv: Living = g.item_node.get_node_or_null("Living")
		var states := ["shut"]
		if lv != null and lv.has_hinges():
			states.append("open")
		for s: String in states:
			if s == "open":
				lv.toggle()
				await wait(1.0)
			for v: String in VIEWS:
				var e: Vector3 = VIEWS[v]
				g.want_q = (Quaternion(Vector3.RIGHT, e.x) * Quaternion(Vector3.UP, e.y)).normalized()
				await wait(0.55)
				await snap("%s_%s_%s" % [kind, s, v])
		g.stop_inspect()
		g.state = "idle"
		g.ui.hide_actions()
		g.ui.hide_speech()
		print("SHOT ", kind, " parts=", [] if lv == null else lv.parts.map(func(p: Dictionary) -> String: return p["name"]))
	quit()
