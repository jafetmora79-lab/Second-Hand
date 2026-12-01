extends SceneTree
## A week with three pieces on the shelves and the cleaning kit, written as user://week.save, for trying a web build: copy it next
## to the exported index.html as _test.save, then tools/web_drive.mjs ... putsave.  godot --headless -s tools/make_test_save.gd
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func run() -> void:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await wait(0.5)
	g.skip_tutorial()
	g.queue.clear()
	g.state = "idle"
	for kind: String in ["music_box", "lantern", "compass"]:
		g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
		g.item = Items.make(kind, g.rng, 0.0, 0)
		g.item["seller"] = "trapper"
		g._place_item()
		await wait(0.2)
		g._buy(40)
		await wait(0.8)
		g.state = "idle"
	g.craft.delivered = ["cleaning"]
	g._equip()
	g.hints["off"] = false
	g.cinematics = true
	g.save_game()
	print("saved ", FileAccess.file_exists("user://week.save"), " ", ProjectSettings.globalize_path("user://week.save"))
	quit()
