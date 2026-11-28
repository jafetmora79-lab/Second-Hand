extends SceneTree
## The banker's lamp from behind the counter, on and then pulled off: the difference should be plain to see.
## Run windowed; shots go to tools/shots/lamp_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/lamp_%s.png" % n)
func run() -> void:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(0.3)
	g.queue.clear()
	g.skip_tutorial()
	g.ui.visible = false
	g.look_pitch = -0.35
	await wait(4.0)                                      ## the morning light settles first
	await snap("on")
	g.pull_lamp()
	await wait(1.2)
	await snap("off")
	g.pull_lamp()
	await wait(1.2)
	await snap("on_again")
	quit()
