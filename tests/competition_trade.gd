extends SceneTree

var failures := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var g: Node = load("res://main.tscn").instantiate()
	g.title_menu = false
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	await process_frame
	var receipt := {"name": "Music box", "paid": 85, "status": "shelf"}
	var box: Dictionary = g.story.make_item("box", RandomNumberGenerator.new())
	var st := {"item": box, "record": receipt, "paid": 85}
	g.purchases.append(receipt)
	g.stock.append(st)
	g.restore_st = st
	check(g.piece_cost(st) == 85, "older receipt without parts")
	var cash: int = g.money
	check(g._pay_materials(10, "spring"), "buy parts")
	check(not g._pay_materials(cash, "oil"), "unaffordable materials")
	check(g.piece_cost(st) == 95 and g.money == cash - 10, "parts charged once")
	g.visitor = {"type": "seller", "id": "trapper"}
	g.queue = [{"type": "seller", "id": "kid"}, {"type": "buyer", "id": "decorator"}]
	g._schedule_next()
	check(g.queue[0]["type"] == "buyer" and g.visits.next_in > 0 and g.visits.next_in <= 5 * g.visits.scale, "first buyer follows the purchase")
	check(g.trade_notes()[0].contains("Music box"), "stock estimate")
	box["found"].append("dedication")
	g._case_frame()
	g._case_frame()
	check(g.story.state["found"].count("box_inscription") == 1, "one entry for the inscription")
	g.stock.clear()
	receipt.merge({"sold_for": 120, "sold_day": g.day})
	check(g.trade_notes()[0].contains("+$25"), "net of the spring")
	g.day += 1
	check(g.trade_notes().is_empty(), "no stale best sale")
	print("RESULT: competition_trade, %d failures" % failures)
	quit(1 if failures else 0)
