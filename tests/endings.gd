extends SceneTree
## The three endings on the ledger page, whole on screen; and a display choosing view lit. Windowed: tools/shots/en_*.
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
func snap(n: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tools/shots/en_%s.png" % n)
func new_game() -> void:
	if g != null:
		g.queue_free()
		await wait(0.3)
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await wait(0.6)
	g.skip_tutorial()
	g.hints["off"] = true
	g.queue.clear()
	g.state = "idle"
	g.visits.next_in = 9999.0
func run() -> void:
	for case: Array in [["The Last Customer", 100, 900, 50], ["A Place in Town", 5000, 900, 90], ["Open for Business", 5000, 900, 45]]:
		await new_game()
		g.day = 21
		g.money = case[1]
		g.standing = case[3]
		g.week_profit = 12850
		g.rent_paid_total = 2400
		g.day_log.merge({"bought": 3, "sold": 2, "spent": 410, "earned": 620, "profit": 180, "equipment": 130, "robbed": 40, "rent": 0 if case[0] == "The Last Customer" else case[2]}, true)
		g.ui.veil_to(0.88, 0.05)
		g._ending("", case[2])
		await wait(1.0)
		var page: Control = g.ui._summary.find_child("ClosingPage", true, false)
		check(g.ending == case[0] and page != null and root.get_visible_rect().encloses(page.get_global_rect()), "%s: the page is whole on screen %s" % [case[0], page.get_global_rect() if page != null else null])
		await snap(String(case[0]).replace(" ", "_"))
	await new_game()
	g.money = 2000
	for kind: String in ["music_box", "lantern"]:
		g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
		g.item = Items.make(kind, g.rng, 0.0, 0)
		g.item["seller"] = "drifter"
		g._place_item()
		g._buy(30)
		await wait(0.8)
		g.state = "idle"
	g.craft.delivered = ["cleaning"]
	g._equip()
	g.lessons.append("bench")
	g.to_bench()
	await wait(2.0)
	g.open_selection()
	await wait(1.6)
	check(g._case_light != null and g._case_light.visible, "choosing a piece has its own light")
	await snap("cabinet")
	g.close_selection()
	await wait(0.3)
	check(not g._case_light.visible, "and it goes when you stop")
	print("RESULT: endings, %d failures" % fails)
	DirAccess.remove_absolute("user://week.save")
	quit(1 if fails > 0 else 0)
