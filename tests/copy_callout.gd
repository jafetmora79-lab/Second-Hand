extends SceneTree
## A copy whose tell you've found can be called out from the negotiation box, and it goes as it does from the counter.
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var g: Node3D = load("res://scripts/main.gd").new()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await create_timer(2.0).timeout
	g.skip_tutorial()
	g.queue = []
	g.visits.next_in = -1.0
	g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
	g.day = 5
	g.town["secrets"] = 1
	for i in 300:
		g.item = g._roll_piece()
		if g.item["fake"] and g.item["clues"].any(func(c: Dictionary) -> bool: return c.get("fake", false)):
			break
	g._place_item()
	g.figure = People.figure(g.visitor["info"], "widow")
	g.add_child(g.figure)
	g.ask = 260
	g.patience = 5
	g.state = "talk"
	g.start_haggle()
	var fails := 0
	if g.ui._tactic_row.get_node_or_null("CallOut") != null:
		fails += 1
		print("FAIL offered before the tell is found")
	for c: Dictionary in g.item["clues"]:
		if c.get("fake", false):
			g.item["found"].append(c["id"])
	g.start_haggle()
	await create_timer(1.0).timeout
	var b: Button = null
	for n in g.ui._tactic_row.get_children():
		if n.text == "\"This is a copy.\"" and not n.is_queued_for_deletion():
			b = n
	if b == null:
		fails += 1
		print("FAIL no button in the negotiation box")
	else:
		if OS.get_cmdline_user_args().size() > 0:
			await create_timer(1.0).timeout
			root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
		var money: int = g.money
		b.pressed.emit()
		await process_frame
		if g.state != "refused" or g.money != money or g.ui._haggle.visible:
			fails += 1
			print("FAIL calling it out: ", g.state, " ", g.ui._haggle.visible)
	print("copy_callout fails: ", fails)
	quit(1 if fails else 0)
