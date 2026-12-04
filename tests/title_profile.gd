extends SceneTree
## Time startup milestones on either source revision, including the original curtain.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var start := Time.get_ticks_msec()
	var resource: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	var loaded := Time.get_ticks_msec()
	var scene := resource.instantiate()
	var instantiated := Time.get_ticks_msec()
	root.add_child(scene)
	current_scene = scene
	var attached := Time.get_ticks_msec()
	await process_frame
	while scene.get_children().any(func(child: Node) -> bool: return child is CanvasLayer and child.layer == 100):
		await process_frame
	await RenderingServer.frame_post_draw
	print("[title] engine_to_script=%d scene_load=%d instantiate=%d attach_ready=%d menu_frame=%d static_MiB=%.1f" % [
		start, loaded-start, instantiated-loaded, attached-instantiated, Time.get_ticks_msec(), OS.get_static_memory_usage()/1048576.0])
	quit()
