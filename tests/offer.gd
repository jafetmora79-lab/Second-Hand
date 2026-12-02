extends SceneTree
## The haggle card's offer: always in fives, never above the ask nor the cash in the till, and typed over by clicking the number.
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
	check(g.ui._offer_max == 80 and g.ui._offer % 5 == 0, "ask $78 with cash to spare: the most offered is $80, a multiple of five (%d)" % g.ui._offer_max)
	for step in [-25, -5, 5, 25, 25, 25, 25]:
		g.ui._set_offer(g.ui._offer + step)
		check(g.ui._offer % 5 == 0 and g.ui._offer >= 5 and g.ui._offer <= 80, "stepping %+d gives $%d" % [step, g.ui._offer])
	type_offer("93")
	check(g.ui._offer == 80, "typing 93 settles on $80, the most the card allows (%d)" % g.ui._offer)
	type_offer("47")
	check(g.ui._offer == 45, "typing 47 settles on the nearest five, $45 (%d)" % g.ui._offer)
	type_offer("x")
	check(g.ui._offer == 45, "typing nothing usable keeps the number you had")
	g.ui._offer_label.text = "4a7"
	g.ui._offer_label.text_changed.emit("4a7")
	check(g.ui._offer_label.text == "47", "letters are dropped as they are typed (%s)" % g.ui._offer_label.text)
	g.money = 42
	g.ui.hide_haggle_card()
	g.ui._keep_offer = false
	g.ui._haggle.visible = false
	g.ui.show_haggle(it, 78, 3)
	check(g.ui._offer_max == 40, "with $42 in the till the most you can offer is $40 (%d)" % g.ui._offer_max)
	type_offer("75")
	check(g.ui._offer == 40, "and typing $75 settles on $40 (%d)" % g.ui._offer)
	for ask in [51, 93, 100, 7, 2]:
		g.money = 1000
		g.ui._haggle.visible = false
		g.ui._keep_offer = false
		g.ui.show_haggle(it, ask, 3)
		check(g.ui._offer % 5 == 0 and g.ui._offer_max % 5 == 0 and g.ui._offer_max >= ask - 4, "ask $%d: offers go in fives up to $%d" % [ask, g.ui._offer_max])
	quit(1 if fails > 0 else 0)
