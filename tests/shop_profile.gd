extends SceneTree
## Profile the shop alone, then measure the preparation camera's extra pass.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var shop: Node = load("res://main.tscn").instantiate()
	shop.title_menu = false
	root.add_child(shop)
	shop.set_process(false)
	await create_timer(1.0).timeout
	for enabled: bool in [true, false]:
		shop.prep._view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_DISABLED
		await process_frame
		var start := Time.get_ticks_usec()
		var last := start
		var worst := 0
		for i in 20:
			await process_frame
			var now := Time.get_ticks_usec()
			worst = maxi(worst, now - last)
			last = now
		print("[shop] prep_view=%s mean_ms=%.1f worst_ms=%.1f calls=%d primitives=%d texture_MiB=%.1f" % [
			enabled, (last - start) / 20000.0, worst / 1000.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0])
	quit()
