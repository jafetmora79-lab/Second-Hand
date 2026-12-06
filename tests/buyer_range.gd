extends SceneTree
## A buyer's piece buttons carry what was paid and the range the piece could fetch.  Run: godot --path . -s tests/buyer_range.gd
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	DirAccess.remove_absolute("user://week.save")
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await create_timer(1.5).timeout
	g.skip_tutorial()
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
	g.item = Items.make("music_box", g.rng, 0.0, 0)
	g._place_item()
	g._buy(50)
	await create_timer(0.5).timeout
	g.ui.show_present_choices([g.stock[-1]])
	await process_frame
	var labels: Array = []
	for b in g.ui._actions.get_children():
		if b is Button:
			labels.append((b as Button).text)
	print("LABELS ", labels)
	var ok := false
	for t: String in labels:
		if t.begins_with("Show the") and "paid $50" in t and "worth $" in t:
			ok = true
	print(("ok   " if ok else "FAIL ") + "the piece button shows what was paid and its range")
	quit(0 if ok else 1)
