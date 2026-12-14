extends SceneTree
## Six pieces and "nothing for you": the offer list fits the screen (windowed; screenshot to the folder given).
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var g: Node3D = load("res://scripts/main.gd").new()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 5
	root.add_child(g)
	await create_timer(2.0).timeout
	g.skip_tutorial()
	g.queue = []
	g.visits.next_in = -1.0
	for i in 7:
		g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
		g.item = g._roll_piece()
		g._place_item()
		g.money = 5000
		g._buy(20)
		g._leave("Bye.")
		await create_timer(0.3).timeout
	g.queue = []
	g.visitor = {"type": "buyer", "id": "decorator", "info": People.BUYERS["decorator"]}
	g._add_request("decorator", {"kind": g.stock[-1]["item"]["kind"], "bonus": 0.3, "days": 9})
	g.state = "sell"
	g._say("Jo, from the lodge", g._asked_line("decorator", g._buyer_choices("decorator")))
	g.ui.show_present_choices(g._buyer_choices("decorator"))
	await create_timer(3.0).timeout
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	print("stock ", g.stock.size())
	quit()
