extends SceneTree
## (Variety check: the autoplayer, also noting who comes and what they bring, and failing on a caller twice running or a kind twice in a day.)
## An autoplayer: plays the real game loop for three weeks (no bench work), answering each caller, and reports the ending reached or where it stalled.
## godot --headless -s tests/autoplay.gd -- honest|silence|arrange|alarm [seed offset] [rich]
var g: Node3D
var mode := "honest"
var t0 := Time.get_ticks_msec()
var last_sig := ""
var last_change := Time.get_ticks_msec()
var log_days := {}
var seen_n := -1
var prev_id := ""
var kinds := {}
var bad := 0
var buyers := {}
func _initialize() -> void:
	call_deferred("run")
func frames(n: int) -> void:
	for i in n:
		await process_frame
func actions_ready() -> bool:
	return g.ui._actions.get_child_count() > 0
func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		mode = String(args[0])
	DirAccess.remove_absolute("user://week.save")
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21 + (int(args[1]) if args.size() > 1 else 0)
	root.add_child(g)
	await frames(30)
	g.skip_tutorial()
	g.hints["off"] = true
	Engine.time_scale = 16.0
	var day := 0
	while true:
		await frames(2)
		var now := Time.get_ticks_msec()
		if g.day != day:
			day = g.day
			if "rich" in args:                                   ## (to test the story's flows to the last day, the till is kept topped up)
				g.money = maxi(g.money, 1500)
			print("[%6.1fs] day %d money %d stock %d standing %s queue %d" % [(now - t0) / 1000.0, day, g.money, g.stock.size(), str(g.standing), g.queue.size()])
		if not g.visitor.is_empty() and not g.visitor.has("_seen"):
			g.visitor["_seen"] = true
			var vid := String(g.visitor["id"])
			if vid == prev_id and not g.visitor.has("story"):
				bad += 1
				print("REPEAT caller %s on day %d" % [vid, g.day])
			print("visit %d day %d %s %s queue %s" % [g.visit_n, g.day, g.visitor["type"], vid, str(g.queue.map(func(v): return v["id"]))])
			prev_id = vid
			if g.visitor["type"] == "buyer":
				buyers[vid] = int(buyers.get(vid, 0)) + 1
			await frames(3)
			if g.visitor.has("piece") and not g.visitor.has("story") and not g.visitor.get("epilogue", false):
				var k := "%d:%s" % [g.day, String(g.visitor["piece"]["kind"])]
				if kinds.has(k):
					bad += 1
					print("REPEAT kind %s" % k)
				kinds[k] = true
		var sig := "%s|%d|%s|%d" % [g.state, g.day, str(g.visitor.get("id", "")), g.queue.size()]
		if sig != last_sig:
			last_sig = sig
			last_change = now
		if g.ui.reading():
			g.ui._post.closed.emit()
			g.ui._post.queue_free()
			g.ui._post = null
		if g.ending != "" or g.state == "over":
			await frames(10)
			print("VARIETY: %d problems; buyers %s" % [bad, str(buyers)])
			print("ENDING reached: '%s' on day %d with $%d (story: %s)" % [g.ending, g.day, g.money, str(g.story.state.get("conclusion", ""))])
			break
		if now - t0 > 780000:
			print("TIMEOUT overall: state %s day %d" % [g.state, g.day])
			break
		if now - last_change > 45000:
			print("STALL: state=%s day=%d visitor=%s queue=%d actions=%d money=%d" % [g.state, g.day, str(g.visitor.get("id", "")), g.queue.size(), g.ui._actions.get_child_count(), g.money])
			print("  visitor keys: ", g.visitor.keys(), " type ", g.visitor.get("type", ""), " enc ", g.visitor.get("enc", ""))
			break
		_step()
	Engine.time_scale = 1.0
	quit()
func _step() -> void:
	match g.state:
		"at_door":
			if g.visitor.get("type", "") == "robber" and mode == "alarm":
				g.turn_away()
			else:
				g.buzz_in()
		"talk":
			if actions_ready() and not g.item.is_empty() and g.visitor.get("type", "") == "seller":
				var est: Vector2 = Items.estimate(g.item)
				if g.ask <= g.money - 40 and (est.x + est.y) * 0.5 > float(g.ask) * 1.1:
					g.accept_ask()
				else:
					g.decline()
		"sell":
			if actions_ready():
				if g.visitor.has("deal"):
					g.sell_accept()
				elif g.visitor.get("type", "") == "buyer":
					var wanted: Array = g.wants(String(g.visitor["id"]))
					for st: Dictionary in g.stock:
						if st["item"]["cat"] in wanted:
							g.present(st)
							return
		"story":
			if actions_ready():
				var enc: String = String(g.visitor.get("enc", ""))
				var choices: Array = g.story.open(enc, g.day)["choices"] if enc != "recovery" else []
				var pick := "bye"
				var ids: Array = choices.map(func(c: Dictionary) -> String: return c["id"])
				if mode == "silence" or mode == "arrange":
					for want in [("silence" if mode == "silence" else "arrange"), "sell:", "tell", "note"]:
						for i: String in ids:
							if i.begins_with(want):
								pick = i
				else:
					for want in ["submit", "refuse", "tell", "promise"]:
						if want in ids:
							pick = want
				g.story_answer(pick)
		"robbery":
			if actions_ready():
				if mode == "alarm":
					g.rob_alarm()
				else:
					g.rob_pay()
		"day_end":
			for b: Button in g.ui.find_children("*", "Button", true, false):
				if b.visible and not b.disabled and b.is_visible_in_tree() and b.text in ["Close the ledger", "Next day", "Continue", "Go to sleep", "Close up", "Start the next day", "On to tomorrow"]:
					b.pressed.emit()
					return
			for b: Button in g.ui.find_children("*", "Button", true, false):
				if b.is_visible_in_tree() and not b.disabled and g.ui._summary != null and g.ui._summary.is_ancestor_of(b):
					b.pressed.emit()
					return
