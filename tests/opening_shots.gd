extends SceneTree
## The day's opening shot from the lane, filmed at a few moments: what's behind and around the shop as the day starts.
## Run windowed; shots go to tools/shots/opening_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/opening_%s.png" % n)
func run() -> void:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false                                  ## no menu, no save touched: the opening is started by hand below
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(0.5)
	g.queue.clear()
	g.cinematics = true
	g._open_day()
	await wait(0.4)
	await snap("a_start")
	await wait(1.4)
	await snap("b_mid")
	await wait(2.0)
	await snap("c_near")
	quit()
