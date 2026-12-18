extends SceneTree
## Closing time: with something to work on, a prompt asks whether to stay at the bench; with nothing, the shop says so and closes itself.
## Run: godot --headless -s tests/night.gd
var fails := 0
var g: Node3D

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame

func fresh() -> void:
	if g != null:
		g.queue_free()
		await wait(0.3)
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 5
	root.add_child(g)
	await wait(0.3)
	g.skip_tutorial()
	g.visits.next_in = -1.0
	g.queue.clear()
	g.state = "idle"

func run() -> void:
	# nothing to work on: the shop says so and closes by itself
	await fresh()
	check(not g._work_waiting(), "an empty shop has nothing to work on")
	g.set_hours("closed")
	check(g.ui.actions_owner != "night", "no question is asked when there is nothing to work on")
	await wait(3.8)
	check(g.state == "day_end", "and the shop closes up for the night by itself (%s)" % g.state)
	# something to work on: the prompt, and both of its answers
	await fresh()
	g.money = 2000
	g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
	g.item = Items.make("music_box", g.rng, 0.0, 0)
	g.item["seller"] = "drifter"
	g._place_item()
	g._buy(30)
	await wait(0.8)
	g.state = "idle"
	g.craft.delivered = ["cleaning"]
	g._equip()
	check(g._work_waiting(), "a bought, dirty piece with a kit is work waiting")
	g.visits.hours = "open"                                  ## (buying ended the last caller's visit: the day was already shut)
	g.visitor = {"id": "drifter", "type": "seller", "info": People.FOLK["drifter"]}
	g.ui.say("Cal", "Goodnight.")
	g.ui._update_portrait()
	check(g.ui._portrait_frame.visible and g.ui._babble_npc == "drifter", "the departing seller has a portrait and voice")
	g.set_hours("closed")
	check(not g.ui._portrait_frame.visible and g.ui._babble_npc == "", "closing time has no caller on the first frame")
	check(g.ui.actions_owner == "night", "closing for the day asks whether to stay at the bench")
	if g.ui.actions_owner != "night":
		quit(1)
		return
	await wait(0.5)
	check(not g.ui._portrait_frame.visible and g.ui._babble_npc == "", "the prompt stays anonymous after refresh")
	g.ui._actions.get_node("Act_Stayandworkatthebench").emit_signal("pressed")
	await wait(0.3)
	check(g.ui.actions_owner == "" and g.state == "idle" and g.visits.hours == "closed", "staying leaves the bench yours, the day not over")
	g.finish_day()
	check(g.state == "day_end", "and the day ends when you finish it")
	quit(1 if fails > 0 else 0)
