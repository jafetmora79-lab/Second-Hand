extends SceneTree
## A caller ringing while you work, and the shop's timing and hours.
##  - the bell leaves you at the bench (nothing snaps away, the stroke stops, what's done is kept); you check the door when you choose;
##  - the door's buttons, letting them in, their words, their buttons, inspecting, haggling, their leaving, and the job taken up again
##    just as it was; with the view left on the bench as they walk in (the reported softlock) and from every moment of a job;
##  - a caller who isn't answered gives up; a robber; one ring after another; saving with a job set aside;
##  - one countdown at a time, the gaps in range, closing for a while losing callers, closing for the day, finishing it yourself.
## Run: godot --headless -s tests/interrupt.gd
var fails := 0
var g: Node3D

func _initialize() -> void:
	Mechanism.all_needs = true                              ## (every piece needs everything, so the whole of each repair is exercised)
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await process_frame

func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame

## Waits (at four times speed) until the game is in state `want`.
func until(want: String, t: float = 20.0) -> bool:
	Engine.time_scale = 4.0
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while g.state != want and Time.get_ticks_msec() < end:
		await process_frame
	Engine.time_scale = 1.0
	return g.state == want

func buttons() -> Array:
	return g.ui._actions.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()).map(func(c: Node) -> String: return (c as Button).text)

func new_game(seed_value: int) -> void:
	if g != null:
		g.queue_free()
		await frames(3)
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = seed_value
	root.add_child(g)
	await frames(5)
	g.skip_tutorial()
	g.queue.clear()
	g.state = "idle"
	g.visits.next_in = -1.0
	g.equip_all()
	g.money = 3000

func buy(kind: String) -> Dictionary:
	g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
	g.item = Items.make(kind, g.rng, 0.0, 0)
	g.item["seller"] = "drifter"
	g._place_item()
	g._buy(40)
	await until("idle")
	g.queue.clear()
	g.visits.next_in = -1.0
	g.visits.hours = "open"
	return g.stock[-1]

## Rings the bell now with this caller.
func ring(v: Dictionary) -> bool:
	g.queue = [v.duplicate(), {"type": "seller", "id": "widow"}]      ## (one more after, so the day isn't over)
	g._next_visitor()
	return await until("at_door")

## A caller through the whole visit: door, in, words, buttons, a look, an offer, gone. Returns true if every part worked.
func see_to_caller(tag: String) -> void:
	check(buttons() == ["Let them in", "Turn them away"], "%s: the door's buttons are there (%s)" % [tag, buttons()])
	g.buzz_in()
	g._aim_at(g.BENCH_SPOT)                                ## the view left on the bench as they walk in
	var came := await until("talk")
	check(came and not g.restoring, "%s: they come to the counter" % tag)
	await wait(0.4)
	var guard := 0
	while (g.ui.speaking() or g.ui.more_to_read()) and guard < 30:
		guard += 1
		g.ui.advance()
		await frames(3)
	check(not g.ui.speaking() and not g.ui.more_to_read(), "%s: their words can be read to the end" % tag)
	await frames(10)
	check("Take a closer look" in buttons() and "Make an offer" in buttons(), "%s: their buttons are there (%s)" % [tag, buttons()])
	g.start_inspect()
	await frames(5)
	check(g.state == "inspect", "%s: the piece can be looked at" % tag)
	g.stop_inspect()
	await frames(5)
	g.start_haggle()
	await frames(5)
	check(g.state == "haggle" and g.ui._haggle.visible, "%s: and haggled over" % tag)
	g.decline()
	var gone := await until("idle", 30.0)
	check(gone, "%s: they leave" % tag)

func run() -> void:
	await new_game(31)
	var jug: Dictionary = await buy("jug")
	var car: Dictionary = await buy("toy_car")
	var box: Dictionary = await buy("compass")
	var n_stock: int = g.stock.size()
	# ---------------- the bell at every moment of a job
	var moments := ["choosing", "carried to the bench", "brushing", "polishing", "turning it", "a cover half off", "the screwdriver held",
		"changing tools", "the job just finished", "reading the instructions"]
	for i in moments.size():
		var tag: String = moments[i]
		var st: Dictionary = [jug, car, box][i % 3]
		if tag in ["a cover half off", "the screwdriver held"]:
			st = car
		g.suspended = {}
		g.state = "idle"
		match tag:
			"choosing":
				g.to_bench()
				await wait(2.0)
				check(g.ui.actions_owner == "bench", "choosing: the bench offers its pieces")
			_:
				g.start_restore(st)
				await wait(0.1 if tag == "carried to the bench" else 0.9)
		var it: Dictionary = st["item"]
		match tag:
			"brushing", "polishing":
				g.select_tool("soft_brush" if tag == "brushing" else "cloth")
				await wait(0.9)
				g._scrubbing = true
				for k in 10:
					g._scrub(Vector2(8, 0), g.get_viewport().get_visible_rect().size * 0.5)
					await process_frame
			"turning it":
				g._turning = true
				g._turn_bench(Vector2(60, 20))
			"a cover half off":
				it["repair"]["done"] = ["case", "listen"]
				g.select_tool("screwdriver")
				await wait(0.9)
				Mechanism.of(st["node"])._hold = 0.3
				Mechanism.of(st["node"])._dabbed = {"tab0": true}
			"the screwdriver held":
				g.select_tool("screwdriver")
				g._scrubbing = true
			"changing tools":
				g.select_tool("oiler")
			"the job just finished":
				for d: Dirt in Dirt.all(st["node"], it):
					d.set_all(0.0)
				g._rubbed = true
				await frames(4)
		var grime := float(it.get("grime", 0.0))
		var done_before: Array = (it.get("repair", {}) as Dictionary).get("done", []).duplicate()
		var was_restoring: bool = g.restoring
		if was_restoring:
			g.talk_focus = true                               ## (as it's left by whoever spoke last)
		var rang := await ring({"type": "seller", "id": "kid", "legit": true})
		check(rang, "%s: the caller rings" % tag)
		if was_restoring and g.restoring:
			check(not g._scrubbing and not g._turning and not g.door_engaged, "%s: you stay at the bench, the stroke stopped" % tag)
			await frames(3)
			check(g.ui._notice.visible and "door" in g.ui._notice.text.to_lower(), "%s: you're told someone is waiting" % tag)
			await wait(1.0)
			var off: float = (-g.cam.global_transform.basis.z).angle_to((g.BENCH_SPOT - g.cam.global_position).normalized())
			check(off < 0.2, "%s: and the view stays on your work (%.2f rad off)" % [tag, off])
			g.answer_door()
		if g.at_bench and not g.door_engaged:
			g.answer_door()                               ## (standing at the bench: check the door)
		await frames(4)
		check(g.door_engaged and not g.restoring, "%s: you can turn to the door" % tag)
		await see_to_caller(tag)
		check(g.stock.size() == n_stock, "%s: nothing lost or doubled on the shelves" % tag)
		if was_restoring and g.suspended == st:
			await frames(3)
			check(g.ui._notice.visible and "Resume" in g.ui._notice.text, "%s: the job can be taken up again" % tag)
			g.resume_restore()
			await wait(0.8)
			check(g.restoring and g.restore_st == st and (it.get("repair", {}) as Dictionary).get("done", []) == done_before and absf(float(it.get("grime", 0.0)) - grime) < 0.02,
				"%s: it comes back just as it was (%s)" % [tag, done_before])
			check(g.visits.next_in < 0.0 or g.visits.next_in >= Visits.PACE["resume"] - 2.0, "%s: no caller hard on its heels" % tag)
			g.stop_restore()
		await wait(0.8)
	# ---------------- nobody answers; a robber; turned away; twice in a row
	g.start_restore(jug)
	await wait(0.9)
	await ring({"type": "seller", "id": "widow"})
	g.visits.wait_left = 0.5
	await wait(1.0)
	check(g.state != "at_door" and g.restoring, "an unanswered caller gives up and goes; the job goes on")
	await until("idle", 30.0)
	check(g.restoring and g.stock.size() == n_stock, "...and nothing is lost")
	await ring({"type": "robber", "id": "robber"})
	g.answer_door()
	g.buzz_in()
	g._aim_at(g.BENCH_SPOT)
	await until("robbery")
	await wait(0.5)
	check(buttons() == ["Hand over the cash", "Hit the alarm"], "a robber let in mid-job: his buttons are there (%s)" % [buttons()])
	g.rob_pay()
	await until("idle", 30.0)
	for k in 2:
		g.resume_restore()
		await wait(0.7)
		await ring({"type": "seller", "id": "trapper"})
		g.answer_door()
		g.turn_away()
		await frames(4)
		check(g.state == "walking" and buttons().is_empty(), "turned away (%d): the door's buttons go" % (k + 1))
		await until("idle", 30.0)
	check(g._can_resume() and g.suspended == jug, "after two interruptions the job still waits")
	# ---------------- saved with a job set aside
	g.cinematics = true
	g.save_game()
	g.cinematics = false
	var progress := float(jug["item"]["grime"])
	await new_game(4)
	check(g.load_game() and not g.suspended.is_empty() and g.suspended["item"]["kind"] == "jug" and absf(float(g.suspended["item"]["grime"]) - progress) < 0.001,
		"saved and loaded, the job set aside is still waiting, as it was")
	g.delete_save()
	# ---------------- the pacing
	await new_game(7)
	var v := Visits.new(5)
	var lo := 999.0
	var hi := 0.0
	var quiet := 0
	for k in 400:
		v.schedule(true)
		if v.next_in >= Visits.PACE["quiet"][0]:
			quiet += 1
		else:
			lo = minf(lo, v.next_in)
			hi = maxf(hi, v.next_in)
	check(lo >= 33.0 and hi <= 50.5 and quiet > 20 and quiet < 120, "gaps run %.0f-%.0f s, with quiet spells now and then (%d of 400)" % [lo, hi, quiet])
	v.open_day(false)
	check(v.next_in >= 4.0 and v.next_in <= 8.0, "the first caller comes %.1f s after opening" % v.next_in)
	v.ring()
	check(v.wait_left >= 45.0 and v.wait_left <= 60.0 and v.next_in < 0.0, "they wait %.0f s, and no other countdown runs" % v.wait_left)
	g.day = 2
	g._start_day()
	await frames(3)
	var first: float = g.visits.next_in
	check(g.state == "idle" and first > 3.0 and g.queue.size() >= 3, "a new day: the first caller in %.0f s" % first)
	await ring({"type": "seller", "id": "kid", "legit": true})
	check(g.visits.next_in < 0.0, "while someone's at the door, nobody else is on the way")
	g.buzz_in()
	await until("talk")
	check(g.visits.next_in < 0.0, "nor while they're in the shop")
	g.decline()
	await until("walking")
	check(g.visits.next_in < 0.0, "nor while they're leaving")
	await until("idle", 30.0)
	check(g.visits.next_in >= Visits.PACE["gap"]["idle"][0] - 1.0 and g.visits.next_in <= Visits.PACE["gap"]["idle"][1], "the next wait starts once they're gone, short with no equipment (%.0f s)" % g.visits.next_in)
	for tier: String in Visits.PACE["gap"]:
		var want: Array = Visits.PACE["gap"][tier]
		v.tier = tier
		var least := 999.0
		var most := 0.0
		for k in 200:
			v.schedule(true)
			if v.next_in < Visits.PACE["quiet"][0]:
				least = minf(least, v.next_in)
				most = maxf(most, v.next_in)
		check(least >= want[0] and most <= want[1], "%s: %.0f-%.0f s between callers" % [tier, least, most])
	var kept: Array = [g.craft.delivered, g.tools_owned, g.stock]
	g.craft.delivered = ["cleaning", "mechanical"]
	g.tools_owned = g.craft.tools()
	g.stock = []
	check(g._pace_tier() == "idle", "equipment but nothing to work on: callers come sooner")
	var dirty := Items.make("music_box", RandomNumberGenerator.new(), 0.0)
	dirty["grime"] = 1.0
	g.stock = [{"item": dirty, "paid": 1, "node": null}]
	check(g._pace_tier() == "mechanical", "with work waiting, the repair kit's gap (%s)" % g._pace_tier())
	g.visits.hours = "paused"
	check(g._pace_tier() == "precision", "shut for a while: the long gap")
	g.visits.hours = "open"
	g.craft.delivered = kept[0]
	g.tools_owned = kept[1]
	g.stock = kept[2]
	# ---------------- the bench's choices don't wait for the lane to empty
	g.visits.next_in = -1.0
	g.queue = [{"type": "seller", "id": "kid", "legit": true}]
	g._next_visitor()
	await frames(2)
	check(g.state == "walking" and g.figure.global_position.z <= -3.9, "a caller is still out in the lane")
	g.to_bench()
	var asked := Time.get_ticks_msec()
	await wait(1.4)
	check(g.station() == g.Station.BENCH and g.state == "walking" and g.ui.actions_owner == "bench",
		"the bench's choices are up on arrival (%.1f s), without waiting for them" % ((Time.get_ticks_msec() - asked) / 1000.0))
	g.to_counter()
	await until("at_door", 30.0)
	g.turn_away()
	await wait(0.3)
	g.to_bench()
	await wait(1.4)
	check(g.state == "walking" and g.ui.actions_owner == "bench", "and while one is going back up it")
	g.to_counter()
	await until("idle", 30.0)
	await wait(1.4)
	# ---------------- hours
	g.visits.hours = "open"
	g.queue = [{"type": "seller", "id": "widow"}, {"type": "seller", "id": "trapper"}, {"type": "buyer", "id": "decorator", "many": true}]
	g.set_hours("paused")
	g.visits.next_in = 0.05
	await wait(0.3)
	check(g.visits.hours == "paused" and g.state == "idle" and g.queue.size() == 2, "shut for a while: whoever calls is lost to the day")
	g.visits.next_in = 0.05
	await wait(0.3)
	g.visits.next_in = 0.05
	await wait(0.3)
	check(g.queue.size() == 1 and g.queue[0].get("many", false), "rent day's buyer isn't lost, only kept waiting")
	g.set_hours("open")
	check(g.visits.hours == "open" and g.visits.next_in > 0.0, "reopened, callers come again")
	g.start_restore(jug) if jug in g.stock else null
	await ring({"type": "seller", "id": "widow"})
	g.set_hours("closed")
	check(g.visits.hours == "closed" and g.queue.is_empty(), "closing with someone on the step sends them off; nobody else is coming")
	await until("idle", 30.0)
	await wait(1.0)
	check(g.state in ["idle", "day_end"] and g.visits.next_in < 0.0, "after hours nobody else comes (with nothing to work on, the shop closes itself; else it waits for you)")
	g.set_hours("open")
	check(g.visits.hours == "closed", "closed for the day stays closed")
	var d0: int = g.day
	g.finish_day()
	await wait(0.5)
	check(g.state == "day_end" and g.day == d0, "you finish the day when you choose")
	await new_game(9)
	g.queue.clear()
	g._next_visitor()
	await frames(3)
	check(g.state == "idle" and g.visits.hours == "closed", "with nobody left to come, the shop closes and waits for you")
	print("RESULT: interrupt, %d failures" % fails)
	quit(1 if fails > 0 else 0)
