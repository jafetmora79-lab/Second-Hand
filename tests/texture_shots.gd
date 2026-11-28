extends SceneTree
## Before/after shots for texture compression: items at the closest zoom, and the shop from the counter (lamp, ledger, mat), the
## monitor, and to either side (the clock, the bench, the counter's shell). Run windowed:
##   godot --path . -s tests/texture_shots.gd -- --tag=before      (shots go to tools/shots/tex_<tag>_*.png)
var g: Node3D
var tag := "now"

func _initialize() -> void:
	call_deferred("run")

func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame

func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/tex_%s_%s.png" % [tag, n])

func run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tag="):
			tag = a.substr(6)
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	root.add_child(g)
	g.set_process_unhandled_input(false)
	g.ui.set_process_input(false)
	await wait(1.5)
	g.skip_tutorial()
	g.queue.clear()
	g.ui.visible = false
	await wait(0.5)
	await snap("counter")
	g._aim_at(g.monitor_screen)
	await wait(1.2)
	await snap("monitor")
	for side in [["left", Vector3(-3.5, 1.4, -0.5)], ["right", Vector3(3.5, 1.4, -0.5)], ["back", Vector3(0, 1.6, -4.0)]]:
		g._aim_at(side[1])
		await wait(1.2)
		await snap(side[0])
	g._aim_at(Vector3.ZERO)
	await wait(1.0)
	for kind in ["toy_car", "music_box", "duck_decoy", "candlestick_phone"]:
		var r := RandomNumberGenerator.new()
		r.seed = 5
		g.item = Items.make(kind, r, 0.0, 0)
		g.state = "talk"
		g._place_item()
		g.pivot.basis = Basis.IDENTITY
		g.rest_q = Quaternion.IDENTITY
		g.want_q = Quaternion(Vector3.UP, 0.5) * Quaternion(Vector3.RIGHT, 0.2)
		g.start_inspect()
		g.want_q = Quaternion(Vector3.UP, 0.5) * Quaternion(Vector3.RIGHT, 0.2)
		g.zoom = 0.28
		await wait(1.2)
		g.state = "inspect"
		await snap(kind)
	quit()
