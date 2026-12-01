extends SceneTree
## The closing page and the corner notices, for screenshots. Windowed: godot --resolution 1280x720 -s tests/closing_shot.gd
var g: Node3D
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tools/shots/cl_%s.png" % n)
func run() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await wait(0.6)
	g.skip_tutorial()
	g.hints["off"] = true
	g.queue.clear()
	g.state = "idle"
	g.visits.next_in = 9999.0
	g.day_log.merge({"bought": 1, "spent": 210, "equipment": 45}, true)
	g.money = 290
	g.ui.veil_to(0.88, 0.05)
	g._close_books("", 0, false)
	await wait(1.2)
	await snap("1_day1")
	g.ui._summary.queue_free()
	g.ui.show_closing({"day": 14, "bought": 3, "sold": 4, "spent": 1250, "earned": 2180, "profit": -35, "robbed": 120, "equipment": 130,
		"rent_paid": 900, "money": 10240, "pieces": 12, "stock_value": 14850, "opinion": "well liked", "good": true}, func() -> void: pass)
	await wait(1.0)
	await snap("2_busy")
	g.ui._summary.queue_free()
	g.ui.veil_to(0.0, 0.05)
	g.state = "idle"
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
	g.item = Items.make("music_box", g.rng, 0.0, 0)
	g.item["seller"] = "trapper"
	g._place_item()
	await wait(0.2)
	g._buy(40)
	await wait(1.0)
	g.state = "idle"
	g.visitor = {}
	g.visits.next_in = 9999.0
	g.equip_all()
	g.to_bench()
	await wait(2.0)
	g.start_restore(g.stock[-1])
	await wait(1.0)
	# the notices over the bench: a caller at the door, then the job set aside
	g.suspend_restore()
	await wait(1.2)
	var n: Button = g.ui._notice
	print("NOTICE '", n.text, "' shown ", n.visible, " width ", n.size.x, " needs ", n.get_combined_minimum_size().x)
	await snap("4_resume")
	g.queue = [{"type": "seller", "id": "widow"}]
	g._next_visitor()
	var t0 := Time.get_ticks_msec()
	while g.state != "at_door" and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
	await wait(0.6)
	print("NOTICE '", n.text, "' shown ", n.visible, " width ", n.size.x, " needs ", n.get_combined_minimum_size().x, " state ", g.state)
	await snap("3_door")
	quit()
