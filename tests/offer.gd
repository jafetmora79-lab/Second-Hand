extends SceneTree
## The haggle card's offer: arrows in fives and tens, any typed amount, never above the ask nor the cash in the till, and typed over by clicking the number.
## Run: godot --headless -s tests/offer.gd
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

func type_offer(s: String) -> void:
	g.ui._offer_label.text = s
	g.ui._offer_label.text_changed.emit(s)
	g.ui._offer_label.focus_exited.emit()

func run() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 5
	root.add_child(g)
	await wait(0.3)
	g.skip_tutorial()
	g.visits.next_in = -1.0
	g.queue.clear()
	var it := Items.make("music_box", g.rng, 0.0, 0)
	g.money = 500
	g.ui.show_haggle(it, 78, 3)
	check(g.ui._offer_max == 80 and g.ui._offer % 5 == 0, "ask $78 with cash to spare: the most offered is $80, and the first offer is a multiple of five (%d)" % g.ui._offer_max)
	for step in [-10, -5, 5, 10, 10, 10, 10, 10]:
		var before: int = g.ui._offer
		g.ui._set_offer(g.ui._offer + step)
		check(g.ui._offer == clampi(before + step, 1, 80), "arrow %+d from $%d gives $%d" % [step, before, g.ui._offer])
	type_offer("93")
	check(g.ui._offer == 80, "typing 93 settles on $80, the most the card allows (%d)" % g.ui._offer)
	type_offer("47")
	check(g.ui._offer == 47, "typing 47 stays $47, an odd amount is fine (%d)" % g.ui._offer)
	g.ui._set_offer(g.ui._offer + 5)
	check(g.ui._offer == 52, "the +5 arrow adds five to the typed amount: $52 (%d)" % g.ui._offer)
	g.ui._set_offer(g.ui._offer - 10)
	check(g.ui._offer == 42, "the -10 arrow takes ten off it: $42 (%d)" % g.ui._offer)
	type_offer("x")
	check(g.ui._offer == 42, "typing nothing usable keeps the number you had")
	type_offer("0")
	check(g.ui._offer == 1, "typing 0 settles on $1, the least (%d)" % g.ui._offer)
	g.ui._offer_label.text = "4a7"
	g.ui._offer_label.text_changed.emit("4a7")
	check(g.ui._offer_label.text == "47", "letters are dropped as they are typed (%s)" % g.ui._offer_label.text)
	var offered := [-1]
	g.ui._offer_label.text = "63"
	g.ui._offer_label.text_changed.emit("63")
	g.ui._offer_label.focus_exited.emit()
	check(g.ui._offer == 63, "$63 typed is kept when you click away (%d)" % g.ui._offer)
	g.money = 42
	g.ui.hide_haggle_card()
	g.ui._keep_offer = false
	g.ui._haggle.visible = false
	g.ui.show_haggle(it, 78, 3)
	check(g.ui._offer_max == 42, "with $42 in the till the most you can offer is exactly $42 (%d)" % g.ui._offer_max)
	type_offer("75")
	check(g.ui._offer == 42, "and typing $75 settles on $42 (%d)" % g.ui._offer)
	type_offer("41")
	check(g.ui._offer == 41, "typing $41 keeps $41")
	g.ui._set_offer(g.ui._offer + 5)
	check(g.ui._offer == 42, "+5 from $41 stops at the $42 in the till (%d)" % g.ui._offer)
	for ask in [51, 93, 100, 7, 2]:
		g.money = 1000
		g.ui._haggle.visible = false
		g.ui._keep_offer = false
		g.ui.show_haggle(it, ask, 3)
		check(g.ui._offer % 5 == 0 and g.ui._offer_max % 5 == 0 and g.ui._offer_max >= ask - 4, "ask $%d: the card starts on a multiple of five, up to $%d" % [ask, g.ui._offer_max])
	quit(1 if fails > 0 else 0)
