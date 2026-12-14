extends SceneTree
## A caller warms to one argument and resents another; what you learn shows on the button; the deal stamp comes up.
## With a window (not headless), --shot=<path> saves a picture of the haggle card and the stamp.
var g: Node3D
var bad := 0
func _initialize() -> void:
	call_deferred("run")
func wait(n: int) -> void:
	for i in n:
		await process_frame
func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		bad += 1
func seller() -> void:
	g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
	g.item = Items.make("music_box", g.rng, 0.0, 0)
	g._place_item()
	g.ask = 100
	g.item["floor"] = 40
	g.patience = 4
	g.state = "haggle"
func run() -> void:
	var shot := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot = a.substr(7)
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(20)
	g.skip_tutorial()
	g.visits.next_in = 999.0
	await wait(20)
	seller()
	await wait(10)
	check(g.mood_note("history") == "", "nothing known about her yet")
	g.use_tactic("history")
	check(g.patience == 7 and g.ask == 90, "history: patience up, price down more (patience %d, $%d)" % [g.patience, g.ask])
	var before: int = g.ask
	var p: int = g.patience
	g.visitor["tactics"] = []
	g.item["found"] = g.item["clues"].map(func(c: Dictionary) -> String: return c["id"])
	if g.tactics().any(func(t: Array) -> bool: return t[0] == "damage"):
		g.use_tactic("damage")
		check(g.ask == before and g.patience == p - 1, "damage: touchy, no cut (patience %d, $%d)" % [g.patience, g.ask])
		check(g.mood_note("damage") != "", "remembered for the button")
	else:
		print("      (no damage on this piece to point out)")
		g.use_tactic("margin")
	check(g.mood_note("history") != "", "history remembered")
	g.visitor["tactics"] = []
	g.ui.show_haggle(g.item, g.ask, g.patience)
	g.ui.stamp("GREAT SALE!  +$55", ShopUi.GAINED)
	await wait(45)
	check(g.ui.get_node_or_null("Stamp") != null or g.ui.find_child("Stamp*", true, false) != null, "the stamp is up")
	var it := Items.make("music_box", g.rng, 0.0, 0)
	it["secret_mark"] = Secrets.mark("music_box")
	var was: float = Items.estimate(it).x
	g._restored({"item": it, "record": {}}, false)
	check(it.has("secret") and Items.estimate(it).x > was * 1.2, "the first piece cleaned hides a secret, and it raises the price")
	if shot != "":
		root.get_texture().get_image().save_png(shot)
	await wait(200)
	print("moods: %d failed" % bad)
	quit(1 if bad > 0 else 0)
