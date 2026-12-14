extends SceneTree
## Cleaning late: after closing, two minutes at the bench, the masked man forces in and it goes as the daytime robbery does.
var g: Node3D
var fails := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok:
		fails += 1
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func until(f: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end and not f.call():
		await process_frame
	return f.call()
func run() -> void:
	g = load("res://scripts/main.gd").new()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await wait(2.0)
	g.skip_tutorial()
	g.craft.delivered = ["cleaning"]
	g.craft.legacy = false
	g.tools_owned = g.craft.tools()
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"], "tutorial": true, "legit": true}
	g.item = g._roll_piece()
	g._place_item()
	g._buy(50)
	g.queue = []
	g.visits.next_in = -1.0
	g.state = "idle"
	g.hints["off"] = true
	await wait(1.0)
	g.set_hours("closed")
	await wait(0.5)
	g.to_bench()
	await wait(3.0)
	var st: Dictionary = g.stock[-1]
	g.start_restore(st)
	await wait(2.5)
	check(g.restoring and g.state == "idle" and g.visits.hours == "closed", "cleaning after closing")
	g.night_risk = 1.0
	await wait(1.0)
	check(g.state == "idle", "nothing before two minutes")
	g._night_work = g.NIGHT_WORK - 0.2
	check(await until(func() -> bool: return g.state == "robbery", 30.0), "he forces his way in and makes his demand (%s)" % g.state)
	check(not g.restoring and st in g.stock, "the job is set aside, the piece kept")
	var money: int = g.money
	g.rob_pay()
	check(g.money < money, "paying him costs money from the till")
	check(await until(func() -> bool: return g.state == "idle", 40.0), "he leaves")
	await wait(2.0)
	check(g.visits.hours == "closed" and g.state == "idle", "still night, the shop still shut")
	g.to_bench()
	await wait(3.0)
	g.resume_restore()
	await wait(2.0)
	check(g.restoring, "and the job can be taken up again")
	g._night_work = g.NIGHT_WORK + 5.0
	await wait(1.0)
	check(g.state == "idle", "only once a night")
	quit()
