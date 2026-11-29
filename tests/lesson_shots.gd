extends SceneTree
## The restoration lessons on screen: the bench before the first lesson, the morning lesson, the list of what's learned, the practice
## piece on the bench with tools still locked, a watch held back as precision work.
## Run windowed: godot --path . -s tests/lesson_shots.gd; shots go to tools/shots/learn_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/learn_%s.png" % n)
func run() -> void:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(0.5)
	g.ui.set_process_input(false)
	g.skip_tutorial()
	g.visits.next_in = 999.0
	await wait(3.5)
	g.to_bench()
	await wait(2.2)
	await snap("1_not_set_up")
	g.show_techniques()
	await wait(0.5)
	await snap("2_what_you_learned")
	g.to_counter()
	await wait(2.0)
	g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
	g.item = Items.make("jug", g.rng, 0.0)
	g._place_item()
	g._buy(20)                                               ## the first purchase brings the lesson
	g.visits.next_in = 999.0
	await wait(3.0)
	await snap("3_lesson")
	g.ui.hide_speech()
	g.to_bench()
	await wait(2.2)
	g.start_restore(g.stock[-1])
	await wait(4.5)
	await snap("4_practice_bear")
	g.stop_restore()
	await wait(0.5)
	g.craft.level = 3
	g._grant_tools()
	g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
	g.item = Items.make("pocket_watch", g.rng, 0.0)
	g._place_item()
	g._buy(20)
	await wait(0.4)
	g.state = "idle"
	g.visits.next_in = 999.0
	g.to_bench()
	await wait(2.0)
	g.start_restore(g.stock[-1])
	g.stock[-1]["item"]["grime"] = 0.0
	for d: Dirt in Dirt.all(g.stock[-1]["node"], g.stock[-1]["item"]):
		d.set_all(0.0)
		g.stock[-1]["item"][Condition.KEYS[d.layer][0]] = 0.0
	(g.stock[-1]["item"]["repair"]["done"] as Array).clear()
	await wait(4.5)
	await snap("5_precision_held_back")
	quit()
