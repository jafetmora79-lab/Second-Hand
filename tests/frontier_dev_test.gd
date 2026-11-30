extends SceneTree
## The developer testing session (needs docs/frontier/integration.patch):
##   - every one of the 25 variants can be chosen and made exactly, at every condition, without touching authenticity;
##   - shelf, inventory, workbench, mat: one copy of a variant at most; tasks can be started at, previewed, reset, interrupted
##     and resumed with the game's own bench;
##   - callers can be spawned, ring the bell (also during restoration), and be cleared; dialogue shows only supplied lines;
##   - isolation: no save is written or removed, the day can't end; Exit Testing Mode leaves an ordinary game.
## Also the Expert Insight data: the supplied lines only, each on a clue its piece can have.
## Run: godot --headless -s tests/frontier_dev_test.gd

var fails := 0
var g: Node
var dev: CanvasLayer

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL ", what)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func until(f: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if f.call():
			return true
		await process_frame
	return false

func find_dev() -> CanvasLayer:
	for c: Node in g.get_children():
		if c is CanvasLayer and c.has_method("select"):
			return c
	return null

func run() -> void:
	insight()
	var script := load("res://scripts/frontier/dev/frontier_dev.gd") as GDScript
	# an ordinary debug game has the panel, closed, and no testing session
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 9
	root.add_child(g)
	await frames(5)
	dev = find_dev()
	check(dev != null and not dev.panel.visible and not g.test_session, "an ordinary debug game: panel closed, nothing changed")
	var press := InputEventKey.new()
	press.keycode = KEY_F8
	press.pressed = true
	dev._input(press)
	check(dev.panel.visible, "F8 opens the panel")
	dev._input(press)
	check(not dev.panel.visible, "F8 closes it")
	g.free()
	await frames(3)
	# the testing session
	var path := "user://week.save"
	var theirs := FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()    ## a real week here is put back
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_var({"marker": 1234})
	f.close()
	var kept := FileAccess.get_file_as_bytes(path)
	script.set("wanted", true)
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.seed_override = 9
	root.add_child(g)
	await frames(10)
	dev = find_dev()
	check(g.test_session and not g.cinematics and g.queue.is_empty() and g.money == 5000 and dev.panel.visible, "the session: saving off, nobody due, test cash")
	for t: String in ["Frontier Collection — Developer Testing", "Antique Family", "Variant", "Condition", "Damage", "Place on Appraisal Mat", "Place on Workbench",
			"Place on Display Shelf", "Add to Test Inventory", "Unlock Test Equipment", "Start Restoration", "Preview Before", "Preview After", "Reset Restoration",
			"Spawn Seller", "Spawn Buyer", "Ring Doorbell", "Test Dialogue", "Next Dialogue Line", "Clear Test Scenario", "Exit Testing Mode"]:
		var found: bool = dev.panel.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == t) \
				or dev.panel.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == t)
		check(found, "label \"%s\"" % t)
	# every variant, every condition
	var count := 0
	for id: String in FrontierItems.ITEMS:
		for level in 5:
			dev.select(id, level)
			var it: Dictionary = dev.build_item()
			check(it["id"] == id and it["fake"] == (not FrontierItems.ITEMS[id]["authentic"]), "%s at %d: exactly it, authenticity untouched" % [id, level])
			if level == 0:
				check(it["faults"].is_empty() and it["marks"].is_empty() and Condition.amount(it, "dirt") == 0.0, "%s pristine" % id)
			if level == 4:
				var can: Dictionary = dev.supported(id)
				check(it["faults"] == can["faults"] and it["marks"] == can["marks"], "%s: maximum damage is all it can carry" % id)
		dev.select(id, 4)
		dev.place_on_shelf()
		dev.place_on_shelf()
		await frames(1)
		check(g.stock.filter(func(st: Dictionary) -> bool: return st["item"]["id"] == id).size() == 1, "%s: on the shelf once" % id)
		count += 1
		dev._remove(id)
		await frames(1)
	check(count == 25 and g.stock.is_empty(), "all 25 selectable and removable")
	dev.select("flask_longhorn_leather", 4)
	dev.add_to_inventory()
	check(g.purchases.size() == 1 and g.stock.size() == 1, "the test inventory lists it")
	# the bench
	dev.place_on_bench()
	check(not g.restoring, "no equipment, no work")
	dev.unlock()
	check(g.tools_owned.size() == 6, "Unlock Test Equipment: every tool")
	dev.place_on_bench()
	await frames(20)
	check(g.restoring and g.stock.size() == 1, "on the workbench, once")
	dev._fill_tasks()
	var want := -1
	for i in dev.task.item_count:
		if dev.task.get_item_metadata(i) == "stitch":
			want = i
	dev.task.select(want)
	dev.start_task()
	await frames(20)
	var st: Dictionary = dev.current()
	check(g.restoring and Mechanism.next_step(st["item"])["id"] == "stitch", "start at a chosen task: it's next, to be done by hand")
	dev.interrupt()
	await frames(10)
	check(not g.restoring and g.suspended == st, "Interrupt: set aside")
	dev.resume()
	await frames(20)
	check(g.restoring and Mechanism.next_step(st["item"])["id"] == "stitch", "Resume: the same task")
	dev.show_preview(true)
	await frames(5)
	check(dev.preview != null and not (st["node"] as Node3D).visible and Mechanism.next_step(st["item"])["id"] == "stitch", "Preview After shows a copy; the piece is unchanged")
	dev.show_preview(false)
	await frames(3)
	dev.close_preview()
	check(dev.preview == null and (st["node"] as Node3D).visible, "closing the preview brings the piece back")
	dev.reset_task()
	dev.reset_restoration()
	check((st["item"]["repair"]["done"] as Array).is_empty() and Condition.amount(st["item"], "dirt") > 0.8, "Reset Restoration: as it arrived")
	# callers
	dev.start_restoration()
	await frames(20)
	g.visits.scale = 0.1
	dev.arrive_during_restoration()
	check(await until(func() -> bool: return g.state == "at_door", 40.0) and g.restoring, "a caller rings during restoration; the work goes on")
	g.answer_door()
	await frames(5)
	check(not g.restoring and g.suspended == st, "answering sets it aside")
	dev.clear_customer()
	check(g.state == "idle" and g.visitor.is_empty(), "Clear Test Customer")
	dev.select("canteen_ranchers", 1)
	dev.place_on_mat()
	check(await until(func() -> bool: return g.state == "talk", 30.0) and g.item.get("id", "") == "canteen_ranchers", "a seller puts the chosen piece on the mat")
	dev.clear_customer()
	await frames(3)
	dev.npc.select(5)
	dev.spawn_buyer()
	check(await until(func() -> bool: return g.state == "sell", 40.0) and g.visitor["id"] == "collector_b", "a buyer comes in")
	dev.clear_customer()
	# dialogue: only supplied lines
	var supplied := {}
	for who: String in ["trapper", "collector", "widow", "kid", "drifter", "collector_b", "decorator"]:
		for e: Dictionary in FrontierText.lines(who):
			supplied[e["text"]] = true
	for k: String in FrontierItems.KINDS:
		dev.select(FrontierItems.id_at(k, 0))
		for c in 6:
			dev.kind_of_line.select(c)
			dev._line = -1
			var n: int = dev.eligible_lines().size()
			var seen := {}
			for i in n:
				dev.next_line()
				var entry: Dictionary = dev.eligible_lines()[dev._line][1]
				seen[entry["id"] + entry["text"]] = true
				check(supplied.has(entry["text"]) and entry["when"]["kind"] == [k], "dialogue: a supplied line for the family")
			check(seen.size() == n, "dialogue: Next cycles all %d (%s, %d)" % [n, k, c])
	# isolation
	g.save_game()
	g.cinematics = true
	g.save_game()
	g.delete_save()
	g.finish_day()
	g.cinematics = false
	check(FileAccess.file_exists(path) and FileAccess.get_file_as_bytes(path) == kept, "the player's save is neither written nor removed")
	check(g.state != "day_end" and g.day == 1, "the day cannot end")
	script.set("wanted", false)
	g.free()
	await frames(3)
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 9
	root.add_child(g)
	await frames(5)
	check(not g.test_session and g.money != 5000 and g.stock.is_empty() and g.tools_owned.is_empty(), "after leaving: an ordinary game, nothing carried over")
	if theirs.is_empty():
		DirAccess.remove_absolute(path)
	else:
		var back := FileAccess.open(path, FileAccess.WRITE)
		back.store_buffer(theirs)
		back.close()
	print("RESULT: frontier_dev, %d failures" % fails)
	quit(1 if fails > 0 else 0)

## Expert Insight: the supplied lines only, each on a clue its piece can have, switched-off lines nowhere.
func insight() -> void:
	var doc: Dictionary = (load("res://data/frontier/expert_insight.json") as JSON).data
	var on := {}
	var off := {}
	for l: Dictionary in doc["lines"]:
		(on if l["enabled"] else off)[l["text"]] = l["family"]
	check(on.size() + off.size() == 25, "25 supplied lines (%d on, %d off)" % [on.size(), off.size()])
	var used := {}
	var n := 0
	for id: String in doc["items"]:
		var it := FrontierItems.make_exact(id, ["*"], ["*"], true)
		var ids: Array = (it["clues"] as Array).map(func(c: Dictionary) -> String: return c["id"])
		for clue: String in doc["items"][id]:
			var line: String = doc["items"][id][clue]
			if line == "":
				continue
			n += 1
			used[line] = true
			check(clue in ids, "%s: has no %s" % [id, clue])
			check(on.get(line, "") == FrontierItems.ITEMS[id]["kind"], "%s/%s: a switched-on line of its own family" % [id, clue])
		for c: Dictionary in it["clues"]:
			var line: String = doc["items"][id].get(c["id"], "")
			check(c.get("insight", "") == line, "%s/%s: the clue carries its line" % [id, c["id"]])
			if line != "":
				check(Expert.wonder(c) == line, "%s/%s: Expert Insight says it" % [id, c["id"]])
	check(used.size() == on.size() and n == 61, "every switched-on line is used (%d of %d, %d places)" % [used.size(), on.size(), n])
	for line: String in off:
		check(not used.has(line), "a switched-off line is nowhere")
