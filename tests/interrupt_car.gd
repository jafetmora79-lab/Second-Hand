extends "res://tests/repairs.gd"
## Amos's music box comes with Ned's tool roll, and the first bench lesson goes on from the cleaning to the click spring.
func run() -> void:
	DirAccess.remove_absolute("user://week.save")
	Mechanism.all_needs = false
	_scrubbed_one = true                                     ## (cleaning is wiped, not scrubbed: tests/bench.gd covers it)
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await wait(2.0)
	g.skip_tutorial()
	g.craft.delivered = ["cleaning"]
	g.craft.legacy = false
	g.tools_owned = g.craft.tools()
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"], "legit": true}
	g.item = Items.make("toy_car", RandomNumberGenerator.new(), 0.0, 0)
	g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"], "trap": true, "legit": false}
	g.item = g._roll_piece()                                 ## the second caller's piece, as the game makes it
	check(g.item["kind"] == "toy_car" and g.item.has("secret_mark") and not g.item["fake"], "the second piece is real and carries writing")
	g._place_item()
	g._buy(10)
	var st: Dictionary = g.stock[-1]
	g.queue = []
	g.visits.next_in = -1.0
	g.state = "idle"
	g.hints["off"] = true
	g.to_bench()
	await wait(3.0)
	g.start_restore(st)
	await wait(2.5)
	var it: Dictionary = st["item"]
	for d: Dirt in Dirt.all(st["node"], it):
		if d.layer == "dirt":
			d.set_all(0.6 * d.amount)
			d.store(it)
	print("car half brushed: ", Condition.amount(it, "dirt"), " / rust ", Condition.amount(it, "corrosion"))
	g.suspend_restore()                                      ## (the door)
	await wait(2.0)
	check(g.restore_state(st) == "", "set aside half cleaned, it can be taken up again ('%s')" % g.restore_state(st))
	g.resume_restore()
	await wait(2.5)
	check(g.restoring, "and it is")
	for d: Dirt in Dirt.all(st["node"], it):
		if d.layer == "dirt":
			d.set_all(0.0)
			d.store(it)
	await wait(1.5)
	check(it.has("secret"), "the grime off, the writing is found, rust or no rust (%.2f)" % Condition.amount(it, "corrosion"))
	g.stop_restore()
	await wait(1.5)
	check(not "toys" in g.wants("decorator") and g._looks_at("decorator", it), "Jo asked for the car, so she looks at it, toys or not")
	g.visitor = {"type": "buyer", "id": "decorator", "info": People.BUYERS["decorator"]}
	check(g._rent_choices().any(func(c: Dictionary) -> bool: return c["item"] == it), "and it is among the pieces you can offer her")
	print("dirt gone: says '", g.restore_state(st), "' with tools ", g.tools_owned)
	check("rust brush" in g.restore_state(st), "and it says what is left and what it needs")
	quit()
