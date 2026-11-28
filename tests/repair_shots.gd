extends SceneTree
var g: Node3D
## The folding camera and the brass compass in the game, every variant (0 the real one, 1-4 the copies): the camera from the front,
## three-quarter and its lens at full zoom; the compass open, its lid at 0/25/50/75/100% shut, shut from the front, side and hinge side,
## its dial at full zoom and its underside (the maker's mark, real or not). Run windowed; shots go to tools/shots/fix_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	print(n, " state ", g.state, " cam ", g.cam.global_position, " pivot ", g.pivot.global_position, " zoom ", g.zoom, " current ", g.get_viewport().get_camera_3d().name)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/fix_%s.png" % n)
func show(kind: String, v: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	g.item = Items.make(kind, r, 0.0, v)
	for c: Dictionary in g.item["clues"]:
		g.item["found"].append(c["id"])                  ## every detail drawn
	g.state = "talk"
	g._place_item()
	g.pivot.basis = Basis.IDENTITY
	g.rest_q = Quaternion.IDENTITY
	g.want_q = Quaternion.IDENTITY
	g.start_inspect()
	await wait(0.8)
func turn(q: Quaternion, zoom: float) -> void:
	g.state = "inspect"                                  ## (the empty day would otherwise close the shop under the test)
	g.want_q = q
	g.zoom = zoom
	await wait(0.9)
	g.state = "inspect"
func hinge(t: float) -> void:
	var lv: Living = g._living()
	if lv == null:
		return
	for p: Dictionary in lv.parts:
		if p["type"] == "hinge":
			p["t"] = t
			p["target"] = t
			lv._pose(p)
	await wait(0.15)
func run() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(1.5)
	g.skip_tutorial()
	g.queue.clear()                                      ## nobody rings mid-shot (the empty day closing is undone by turn())
	g.ui.visible = false
	var variants := [0, 1, 2, 3, 4]
	if only == "" or only == "camera":
		for v in variants:
			await show("camera", v)
			var face := Quaternion(Vector3.RIGHT, -0.57)
			await turn(face, 0.6)
			await snap("camera%d_front" % v)
			if v == 0:
				await turn(Quaternion(Vector3.UP, 0.7) * face, 0.6)
				await snap("camera0_threequarter")
			await turn(face, 0.26)
			await snap("camera%d_lens" % v)
	if only == "" or only == "compass":
		for v in variants:
			await show("compass", v)
			await turn(Quaternion(Vector3.RIGHT, -0.3), 0.34)
			if v == 0:
				for t in [0.0, 0.25, 0.5, 0.75, 1.0]:
					await hinge(t)
					await snap("compass0_shut%d" % int(t * 100))
				await hinge(1.0)
				await turn(Quaternion(Vector3.RIGHT, 0.45), 0.3)
				await snap("compass0_shut_front")
				await turn(Quaternion(Vector3.RIGHT, 0.45) * Quaternion(Vector3.UP, PI * 0.5), 0.3)
				await snap("compass0_shut_side")
				await turn(Quaternion(Vector3.RIGHT, 0.45) * Quaternion(Vector3.UP, PI), 0.3)
				await snap("compass0_shut_hinge")
				await hinge(0.0)
			await turn(Quaternion(Vector3.RIGHT, 0.99), 0.24)          ## its top turned to face the view
			await snap("compass%d_dial" % v)
			await turn(Quaternion(Vector3.RIGHT, PI + 0.99), 0.26)     ## its underside, where the maker engraved (or didn't)
			await snap("compass%d_mark" % v)
	if only == "" or only == "music_box":
		for v in variants:
			await show("music_box", v)
			await hinge(0.0)                                    ## open
			var down := Quaternion(Vector3.RIGHT, 0.75)        ## looking down in, its lid standing open beyond
			await turn(down, 0.36)
			await snap("music%d_open" % v)
			if v == 0 or v == 3:
				var lv: Living = g._living()
				lv.wind()
				g.zoom = 0.3
				for k in 4:
					await wait(0.45)
					g.state = "inspect"
					await snap("music%d_playing%d" % [v, k])
				await turn(down, 0.2)
				await snap("music%d_drum_close" % v)
				await turn(Quaternion(Vector3.RIGHT, 0.45) * Quaternion(Vector3.UP, PI - 0.8), 0.3)
				await snap("music%d_drum_side" % v)
	if only == "" or only == "dog_bank":
		for v in variants:
			await show("dog_bank", v)
			await turn(Quaternion(Vector3.RIGHT, 0.2) * Quaternion(Vector3.UP, -0.6), 0.6)
			await snap("dog%d_whole" % v)
			await turn(Quaternion(Vector3.RIGHT, 1.0), 0.28)                                  ## its back turned up to the view, full zoom
			await snap("dog%d_back_top" % v)
			await turn(Quaternion(Vector3.RIGHT, 0.75) * Quaternion(Vector3.UP, PI * 0.5), 0.28)
			await snap("dog%d_back_side" % v)
			await turn(Quaternion(Vector3.RIGHT, 0.75) * Quaternion(Vector3.UP, -PI * 0.5), 0.28)
			await snap("dog%d_back_side2" % v)
			await turn(Quaternion(Vector3.RIGHT, 0.6) * Quaternion(Vector3.UP, PI), 0.28)
			await snap("dog%d_back_rear" % v)
	quit()
