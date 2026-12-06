extends SceneTree
## Someone rings while the shelves are being browsed at the bench: answering the door must leave its choices up (Let them in / Turn them away).
## Run: godot --path . -s tests/door_from_shelves.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	DirAccess.remove_absolute("user://week.save")
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await create_timer(2.0).timeout
	g.skip_tutorial()
	g.hints["off"] = true
	g.queue.clear()
	g.state = "idle"
	g.visits.next_in = 99999.0
	g.craft.delivered = ["cleaning"]
	g.tools_owned = g.craft.tools()
	g.queue = [{"type": "seller", "id": "trapper", "legit": true, "tutorial": false}]
	g._next_visitor()
	await create_timer(1.0).timeout
	g.state = "idle"
	var it := Items.make("music_box", g.rng, 0.0, 0)
	g.item = it
	g._place_item()
	g._buy(10)
	g.visitor = {}
	await create_timer(1.0).timeout
	g.to_bench()
	await create_timer(1.0).timeout
	g.open_selection()
	await create_timer(0.5).timeout
	check(g.browsing != "", "the shelves are being browsed at the bench")
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"], "legit": true}
	g.state = "at_door"
	g.door_engaged = false
	g.look_at_porch()
	for i in 20:
		await process_frame
	check(g.door_engaged, "the door was answered")
	check(g.ui.actions_owner == "door", "and the door's choices are up (owner: %s)" % g.ui.actions_owner)
	check(g.browsing == "", "and the shelves are closed")
	print("[door] %d failures" % fails)
	quit(1 if fails > 0 else 0)
