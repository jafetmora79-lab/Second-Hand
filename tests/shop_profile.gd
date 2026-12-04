extends SceneTree
## Profile the shop alone, then measure the preparation camera's extra pass.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var shop: Node = load("res://main.tscn").instantiate()
	shop.title_menu = false
	root.add_child(shop)
	paused = true
	shop.cam.current = true
	var lights := shop.find_children("*", "Light3D", true, false)
	var shadows := lights.filter(func(light: Light3D) -> bool: return light.shadow_enabled)
	var meshes := shop.find_children("*", "MeshInstance3D", true, false)
	var materials := {}
	var transparent := 0
	var surfaces := 0
	for instance: MeshInstance3D in meshes:
		if instance.mesh == null: continue
		for surface in instance.mesh.get_surface_count():
			var material := instance.get_active_material(surface)
			if material == null: continue
			materials[material] = true
			surfaces += 1
			if material is BaseMaterial3D and material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				transparent += 1
	print("[shop] mesh instances=%d material resources=%d material uses=%d transparent uses=%d lights=%d shadow lights=%d shapes=%d camera_mask=%d" % [
		meshes.size(), materials.size(), surfaces, transparent, lights.size(), shadows.size(),
		shop.find_children("*", "CollisionShape3D", true, false).size(), shop.cam.cull_mask])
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
