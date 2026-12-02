extends SceneTree
## Selling to someone who came to sell, and the day's balance of callers. Windowed it saves tools/shots/of_*.
## Run: godot --headless -s tests/offer.gd
var g: Node3D
var fails := 0
func _initialize() -> void:
	Mechanism.all_needs = true                              ## (every piece needs everything, so the whole of each repair is exercised)
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok:
		fails += 1
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func buttons() -> Array:
	return g.ui._actions.get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion()).map(func(c: Node) -> String: return (c as Button).text)
func snap(n: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tools/shots/of_%s.png" % n)
func call_in(id: String, kind: String) -> void:
	g.queue = [{"type": "seller", "id": id, "legit": true, "piece": Items.make(kind, g.rng, 0.0, 0)}]
	g._next_visitor()
	var t0 := Time.get_ticks_msec()
	Engine.time_scale = 6.0
	while g.state != "at_door" and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
	g.answer_door()
	g.buzz_in()
	while g.state != "talk" and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	Engine.time_scale = 1.0
	await wait(0.5)
func gone() -> void:
	Engine.time_scale = 6.0
	var t0 := Time.get_ticks_msec()
	while g.state != "idle" and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	Engine.time_scale = 1.0
	g.visits.next_in = 9999.0
func run() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await wait(0.5)
	g.skip_tutorial()
	g.hints["off"] = true
	g.queue.clear()
	g.state = "idle"
	g.money = 2000
	g.visits.next_in = 9999.0
	# the day's callers
	for d: int in [2, 3, 4]:
		g.day = d
		g._start_day()
		var sellers: int = g.queue.filter(func(v: Dictionary) -> bool: return v["type"] == "seller").size()
		var buyers: int = g.queue.filter(func(v: Dictionary) -> bool: return v["type"] == "buyer").size()
		check(buyers >= 3 and sellers <= 6, "day %d: %d selling, %d buying" % [d, sellers, buyers])
		g.queue.clear()
		g.visits.next_in = 9999.0
		await wait(0.2)
	g.state = "idle"
	g.day = 3
	# stock a lantern (curios or household) to sell on
	for kind: String in ["jug", "compass", "music_box"]:
		g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
		g.item = Items.make(kind, g.rng, 0.0, 0)
		g.item["seller"] = "drifter"
		g._place_item()
		g._buy(30)
		await wait(0.3)
		g.state = "idle"
	g.visitor = {}
	g.ui.hide_actions()
	await call_in("widow", "jug")
	g.decline()
	await wait(1.0)
	var can: Array = g.offerable()
	check(g.state == "sell" and "Offer something" in buttons() and not can.is_empty(), "turned down, she looks along the shelves: %s (%s)" % [buttons(), can.map(func(s: Dictionary) -> String: return s["item"]["kind"])])
	check(can.all(func(s: Dictionary) -> bool: return s["item"]["cat"] in g.TASTES["widow"]["cats"] and g.offer_price(s) <= 130), "only her kind of thing, within her purse")
	await snap("1_offer")
	g.offer_choose()
	await wait(0.3)
	await snap("2_pieces")
	var st: Dictionary = can[0]
	var price: int = g.offer_price(st)
	var money: int = g.money
	var n: int = g.stock.size()
	st["item"]["fake"] = false
	g.offer_piece(st)
	await wait(0.3)
	var gain := price - int(st["paid"])
	check(("Sell for $%d (profit $%d)" % [price, gain]) in buttons() and "Ask for more" in buttons(), "a price is named, with the profit, and asking for more: %s" % [buttons()])
	await snap("3_price")
	g.offer_accept()
	check(g.money == money + price and g.stock.size() == n - 1 and not st in g.stock, "sold once: $%d, one piece fewer" % price)
	g.offer_accept()
	check(g.money == money + price, "and not twice")
	await gone()
	check(g.state == "idle", "she leaves")
	await call_in("widow", "jug")
	g._buy(20)
	await wait(0.5)
	check(g.offerable().all(func(s: Dictionary) -> bool: return s != g.visitor.get("just_bought", {})), "never what was just bought from them")
	if g.state == "sell":
		g.offer_end()
	await gone()
	check(g.state == "idle", "goodbye ends the visit")
	# asking for more: once; either about 15% more (still within the purse) or she puts it down and goes
	await call_in("widow", "jug")
	g.decline()
	await wait(1.0)
	var can2: Array = g.offerable()
	if not can2.is_empty():
		var st2: Dictionary = can2[0]
		var first: int = g.offer_price(st2)
		g.offer_piece(st2)
		await wait(0.3)
		g._rec("widow")["trust"] = 100                       ## a friend: the likelier answer, though never certain
		g.offer_more()
		await wait(0.3)
		var raised: bool = g.visitor.has("deal") and int(g.visitor["deal_price"]) > first
		var left: bool = not g.visitor.has("deal")
		check(raised or left, "asking for more: a better price or a polite goodbye (%s)" % [buttons()])
		if raised:
			check(int(g.visitor["deal_price"]) <= int(g.TASTES["widow"]["purse"]) and not "Ask for more" in buttons(), "never past her purse, and only once")
			g.offer_end()
		await gone()
	print("RESULT: offer, %d failures" % fails)
	DirAccess.remove_absolute("user://week.save")
	quit(1 if fails > 0 else 0)
