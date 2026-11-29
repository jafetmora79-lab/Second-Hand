extends SceneTree
## The equipment on screen: the empty bench, the catalogue, confirming an order, orders on their way, a delivery, the bench filling up.
## Run windowed: godot --path . -s tests/supplies_shots.gd; shots go to tools/shots/supply_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/supply_%s.png" % n)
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
	await wait(3.0)
	g.to_bench()
	await wait(2.2)
	await snap("1_empty")
	g.open_catalogue()
	await wait(0.4)
	await snap("2_catalogue")
	g.money = 165                                         ## (short of the rent after ordering: the warning in red)
	g.ui._confirming = "cleaning"
	g.ui._redraw_supplies()
	await wait(0.4)
	await snap("3_confirm")
	g.money = 500
	g.order_kit("cleaning")
	g.ui.close_supplies()
	g._bench_shown = false
	await wait(4.0)
	await snap("4_ordered")
	g.open_catalogue(true)
	await wait(0.4)
	await snap("5_orders")
	g.ui.close_supplies()
	g.to_counter()
	await wait(1.8)
	g.day = 2
	g._start_day()
	g.visits.next_in = 999.0
	await wait(3.2)
	await snap("6_arrived")
	g.to_bench()
	await wait(2.4)
	await snap("7_bench_cleaning")
	g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
	g.item = Items.make("carved_bear", g.rng, 0.0)
	g._place_item()
	g._buy(20)
	await wait(0.4)
	g.state = "idle"
	g.visits.next_in = 999.0
	g.ui.hide_speech()
	g.to_bench()
	await wait(2.0)
	g.start_restore(g.stock[-1])
	await wait(4.0)
	await snap("8_first_use")
	g.stop_restore()
	await wait(0.5)
	g.equip_all()
	g._bench_shown = false
	g.ui.hide_actions()
	await wait(1.0)
	await snap("9_bench_full")
	quit()
