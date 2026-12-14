extends SceneTree
## The ledger explains the till: what it started with, parts bought, and a carry to the bench that takes its time.
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var g: Node3D = load("res://scripts/main.gd").new()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await create_timer(2.0).timeout
	g.skip_tutorial()
	g.craft.delivered = ["cleaning"]
	g.craft.legacy = false
	g.tools_owned = g.craft.tools()
	g.queue = []
	g.visits.next_in = -1.0
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"], "tutorial": true, "legit": true}
	g.item = g._roll_piece()
	g._place_item()
	g._buy(190)
	g._pay_materials(8, "a click spring")
	g.money += 365
	g.day_log["earned"] += 365
	var fails := 0
	var r: Dictionary = g.ledger_accounts()[-1]
	if g.money != 667 or int(r["parts"]) != 8 or int(r["spent"]) != 198 or g.START_MONEY - int(r["spent"]) + int(r["earned"]) != g.money:
		fails += 1
		print("FAIL sums ", g.money, " ", r)
	g.ui.toggle_ledger()
	g.ui._ledger_tab = "accounts"
	g.ui._fill_ledger()
	await create_timer(1.0).timeout
	if OS.get_cmdline_user_args().size() > 0:
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	g.ui.toggle_ledger()
	g.visitor = {}
	g.state = "idle"
	g.to_bench()
	await create_timer(3.0).timeout
	g.start_restore(g.stock[-1])
	await create_timer(0.9).timeout
	if g._bench_ready:
		fails += 1
		print("FAIL the carry is still quick")
	await create_timer(1.2).timeout
	if not g._bench_ready:
		fails += 1
		print("FAIL the piece never arrived")
	print("ledger_sums fails: ", fails)
	quit(1 if fails else 0)
