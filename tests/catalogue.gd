extends SceneTree
## The equipment catalogue and its mail order: looking without buying, cancelling, confirming once, short funds, locked and ordered
## kits, saving after an order; and in the tutorial, with and without buying, that no arrow ever points at something that isn't there.
## Windowed it also saves screenshots (tools/shots/cat_*). Run: godot --headless -s tests/catalogue.gd
var g: Node3D
var fails := 0
var shots := DisplayServer.get_name() != "headless"
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok:
		fails += 1
func frames(n: int) -> void:
	for i in n:
		await process_frame
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		_arrow_check()
		await process_frame
func until(f: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		_arrow_check()
		if f.call():
			return true
		await process_frame
	return false
var stray := 0
var _off := 0                      ## frames running (a button sliding away is one: the arrow follows the next)
## Every frame of the tutorial: an arrow on screen has a pressable control under its frame, and none shows while the slip is up.
func _arrow_check() -> void:
	if g == null or not is_instance_valid(g) or g.tutor == null or not g.tutor.active() or not g.tutor._arrow.visible:
		_off = 0
		return
	if g.tutor._done_for >= 0.0:
		return
	var target: Rect2 = g.tutor._frame.get_global_rect()
	var found: bool = g.ui.find_children("*", "BaseButton", true, false).any(func(b: Control) -> bool:
		return TutorialSteps.usable(b) and target.grow(4.0).encloses(b.get_global_rect()))
	_off = _off + 1 if not found else 0
	if _off >= 6:
		stray += 1
		if stray < 4:
			print("stray arrow at step ", g.tutor.step_id(), " ", target)
func shot(n: String) -> void:
	if not shots:
		return
	await frames(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tools/shots/cat_%s.png" % n)
func find(name_: String) -> Node:
	if g.ui._supplies == null:
		return null
	var all: Array = g.ui._supplies.find_children(name_, "", true, false).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
	return all[-1] if not all.is_empty() else null
func press(name_: String) -> bool:
	var b := find(name_) as Button
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true
func status(id: String) -> Label:
	return (find("Kit_" + id) as Node).find_child("Status", true, false) as Label
func new_game(skip: bool = true) -> void:
	if g != null:
		g.queue_free()
		await process_frame
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.seed_override = 21
	g.cinematics = false
	g.title_menu = false
	root.add_child(g)
	await frames(8)
	if skip:
		g.skip_tutorial()
		g.queue.clear()
		g.state = "idle"
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://tools/shots")
	DirAccess.remove_absolute("user://week.save")
	await new_game()
	g.to_bench()
	await wait(2.0)
	g.open_catalogue()
	await wait(0.6)
	await shot("1_catalogue")
	var page := find("Page") as Control
	check(root.get_visible_rect().encloses(page.get_global_rect()), "the catalogue fits the screen %s" % page.get_global_rect())
	for k: Dictionary in Craft.KITS:
		check(ResourceLoader.exists("res://assets/ui/kits/%s.png" % k["id"]), "%s has its picture" % k["id"])
	check(find("Order_cleaning") != null and find("Order_mechanical") == null and "Needs the" in status("mechanical").text, "one can be ordered; the rest are locked")
	press("CloseCatalogue")
	await frames(3)
	check(g.ui._supplies == null and g.money == 500 and g.craft.orders.is_empty(), "looked and closed: nothing spent")
	g.open_catalogue()
	await wait(0.2)
	press("Order_cleaning")
	await frames(2)
	check(g.ui.supplies_modal() and g.money == 500, "'Place order' opens the slip; nothing paid yet")
	check((find("Confirm") as Button).disabled and not press("Confirm"), "a second click straight after can't confirm it")
	check((find("Ordertotal") as Label).text == "$45" and (find("Remainingcash") as Label).text == "$455" and (find("Expecteddelivery") as Label).text == "Day 2", "the slip's figures")
	await wait(0.6)
	await shot("2_slip")
	press("Cancel")
	await frames(3)
	check(not g.ui.supplies_modal() and g.money == 500 and g.craft.orders.is_empty() and g.ui._supplies != null, "cancelled: nothing paid, nothing on its way")
	press("Order_cleaning")
	await wait(0.6)
	var confirm := find("Confirm") as Button
	confirm.pressed.emit()
	confirm.pressed.emit()
	g.ui._confirm_order("cleaning")
	check(g.money == 455 and g.craft.orders.size() == 1, "confirmed: paid once, ordered once ($%d, %d)" % [g.money, g.craft.orders.size()])
	await wait(0.4)
	check(g.ui.supplies_modal(), "the receipt shows")
	await shot("3_receipt")
	check(await until(func() -> bool: return not g.ui.supplies_modal(), 6.0) and g.ui._supplies != null, "and puts itself away, back to the catalogue")
	check("On its way: Day 2." == status("cleaning").text and status("cleaning").get_theme_color("font_color") == ShopUi.STATUS_GREEN and find("Order_cleaning") == null, "ordered, in green, not orderable again")
	await shot("4_ordered")
	# the money gone between the slip and the confirming
	g.craft.delivered = ["cleaning"]
	g.craft.orders.clear()
	g.ui._redraw_supplies()
	await frames(3)
	press("Order_mechanical")
	await wait(0.6)
	g.money = 10
	press("Confirm")
	await frames(3)
	check(g.money == 10 and g.craft.orders.is_empty() and not g.ui.supplies_modal(), "checked again at confirming: no money, no order")
	check("$75 short." == status("mechanical").text and find("Order_mechanical") == null and "Delivered." == status("cleaning").text, "short and delivered said plainly")
	await shot("5_short")
	press("CloseCatalogue")
	# saving after an order
	await new_game(false)
	g.skip_tutorial()
	g.order_kit("cleaning")
	check(g.save_now() or g.why_no_save() != "", "saving after ordering")
	var held: Dictionary = g.craft.to_save()
	check(held["orders"].size() == 1, "the order is in the save's equipment")
	var again := Craft.new()
	again.from_save(held.duplicate(true), [])
	check(not again.order_of("cleaning").is_empty(), "and comes back from it")
	# the tutorial, buying
	await new_game(false)
	g.marks["looked"] = true
	g.marks["monitor"] = true
	await until(func() -> bool: return g.tutor.step_id() == "to_bench", 8.0)
	g.to_bench()
	await until(func() -> bool: return g.tutor.step_id() == "catalogue", 8.0)
	await wait(1.5)
	await shot("6_tour_open")
	g.open_catalogue()
	check(await until(func() -> bool: return g.tutor.step_id() == "order", 5.0), "tour: the catalogue open")
	await wait(0.8)
	press("Order_cleaning")
	await wait(0.8)
	check(g.tutor.step_id() == "order" and g.tutor._arrow.visible and g.tutor._frame.get_global_rect().encloses((find("Confirm") as Control).get_global_rect()), "while the slip is up the tutorial points at Confirm")
	press("Confirm")
	await wait(1.0)
	check(g.ui.supplies_modal() and not g.tutor._note.visible and not g.tutor._arrow.visible, "...and through the receipt")
	check(await until(func() -> bool: return g.tutor.step_id() == "close" and not g.ui.supplies_modal(), 8.0), "then: close the catalogue (%s)" % g.tutor.step_id())
	await wait(0.8)
	var close := (find("CloseCatalogue") as Control).get_global_rect()
	check(g.tutor._arrow.visible and g.tutor._frame.get_global_rect().encloses(close), "the arrow is on the Close button")
	await shot("7_tour_close")
	press("CloseCatalogue")
	check(await until(func() -> bool: return g.tutor.step_id() == "back", 5.0), "then head back")
	await wait(1.0)
	await shot("8_tour_back")
	g.open_catalogue()
	await wait(0.8)
	check(g.ui._supplies == null, "the catalogue is not reopened by a lesson that is past it")
	g.to_counter()
	check(await until(func() -> bool: return g.state == "at_door", 30.0), "Old Amos comes")
	# the tutorial, not buying
	await new_game(false)
	g.marks["looked"] = true
	g.marks["monitor"] = true
	await until(func() -> bool: return g.tutor.step_id() == "to_bench", 8.0)
	g.to_bench()
	await until(func() -> bool: return g.tutor.step_id() == "catalogue", 10.0)
	g.open_catalogue()
	check(await until(func() -> bool: return g.tutor.step_id() == "order" and g.tutor._next.visible, 5.0), "not buying: the lesson offers Not now")
	g.tutor._next.pressed.emit()
	check(await until(func() -> bool: return g.tutor.step_id() == "close", 5.0), "not buying: Not now, then close when ready")
	press("CloseCatalogue")
	check(await until(func() -> bool: return g.tutor.step_id() == "back", 5.0), "then head back")
	g.to_counter()
	check(await until(func() -> bool: return g.state == "at_door", 30.0) and g.money == 500, "and he comes, with nothing spent")
	check(stray == 0, "no arrow ever pointed at nothing (%d frames)" % stray)
	g.menus.show_pause()
	g.menus._go("controls")
	await wait(0.5)
	await shot("9_controls")
	g.menus.close()
	DirAccess.remove_absolute("user://week.save")
	print("RESULT: catalogue, %d failures" % fails)
	quit(1 if fails > 0 else 0)
