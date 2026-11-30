extends SceneTree
## The speech box and the questions above it, for checking by eye and for overlap (windowed): tools/shots/talk_*.png
## godot --audio-driver Dummy --resolution 1280x720 --path . -s tests/choice_shots.gd
var g: Node3D
var fails := 0
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func until(f: Callable, secs: float = 40.0) -> void:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end and not f.call():
		await process_frame
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tools/shots/talk_%s.png" % n)
	var speech: Rect2 = g.ui._speech.get_global_rect()
	var asked: Rect2 = g.ui._choices.get_global_rect()
	## the questions touch neither the speech box nor the middle of the view, where the caller stands
	var caller := Rect2(Vector2(root.size.x * 0.42, root.size.y * 0.2), Vector2(root.size.x * 0.16, root.size.y * 0.5))
	var clear: bool = not g.ui._choices.visible or (not asked.intersects(caller) and (not g.ui._speech.visible or not asked.intersects(speech)))
	if not clear:
		fails += 1
	print("shot ", n, " clear" if clear else " OVERLAP", "  questions ", asked, "  speech ", speech if g.ui._speech.visible else "hidden")
func read_all() -> void:
	var n := 0
	while g.ui.more_to_read() and n < 12:
		g.ui.advance()
		n += 1
		await process_frame
	g.ui.advance()                                          ## finish typing the last page
	await wait(0.8)
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/shots"))
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.seed_override = 21
	g.cinematics = false
	root.add_child(g)
	await wait(0.5)
	g.skip_tips()
	g.visits.scale = 0.05
	for who: Array in [["seller", "collector"], ["seller", "trapper"]]:
		g.queue = [{"type": who[0], "id": who[1], "legit": true}]
		g.visits.hours = "open"
		g._next_visitor()
		await until(func() -> bool: return g.state == "at_door")
		await wait(0.8)
		g.buzz_in()
		await until(func() -> bool: return g.state == "talk")
		await wait(1.6)
		await shot(who[1] + "_first")
		var turns := 0
		while g.ui.more_to_read() and turns < 12:
			g.ui.advance()
			if g.ui.speaking():
				g.ui.advance()
			turns += 1
			await process_frame
		if g.ui.speaking():
			g.ui.advance()
		await wait(0.9)
		await shot(who[1] + "_last_page")
		await read_all()
		if not g.ui._speech.visible:
			await shot(who[1] + "_read")
		var asked: Array = g.talk_choices()
		if not asked.is_empty():
			g.talk(asked[0]["slot"])
			await wait(0.2)
			g.ui.advance()
			await wait(1.0)
			await shot(who[1] + "_answer")
		g.decline()
		await until(func() -> bool: return g.state == "idle")
	# the longest question there is, on a narrow window's worth of box
	g.queue = [{"type": "seller", "id": "widow", "legit": true}]
	g.visits.hours = "open"
	g._next_visitor()
	await until(func() -> bool: return g.state == "at_door")
	g.buzz_in()
	await until(func() -> bool: return g.state == "talk")
	await wait(1.0)
	g.ui.show_choices()
	for b: Node in g.ui._choices.get_children():
		if not b.is_queued_for_deletion():
			(b as Button).text = "1   Did you know about the damage on this candlestick telephone?"
	g.ui.say("Mrs. Holt", "\"A short line.\"")
	await wait(0.2)
	g.ui.advance()
	await wait(1.0)
	await shot("long_question")
	print("RESULT: talk, %d overlaps" % fails)
	quit(1 if fails > 0 else 0)
