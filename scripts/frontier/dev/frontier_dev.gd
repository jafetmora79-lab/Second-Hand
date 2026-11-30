extends CanvasLayer
## Frontier Collection developer testing. Debug builds only: main.gd adds it only when OS.is_debug_build(), and the release export
## leaves this folder out. F8 opens and closes the panel.
##
## Testing happens in a session of its own: the shop reloaded with saving off (game.test_session), no scheduled callers, no
## tutorial, no day's end, its own money and equipment. Nothing from it reaches the player's save; Exit Testing Mode reloads the
## ordinary game. It drives the game's own functions (the doorbell, the mat, the shelves, the bench), never copies of them.
## Start straight in it with:  godot --path <project> -- --frontier-test

const TITLE := "Frontier Collection — Developer Testing"
const CASH := 5000
const CONDITIONS := ["Pristine condition", "Light wear", "Moderate wear", "Heavy wear", "Maximum supported damage"]
const AMOUNT := [0.0, 0.25, 0.55, 0.85, 0.95]
const INSPECTION := ["Clues not yet found", "All clues found"]
const DIALOGUE := [["Seller introduction", "frontier_intro"], ["Personal observation", "frontier_observe"], ["Negotiation reaction", "frontier_haggle"],
	["Buyer request", "frontier_request"], ["Restored-condition reaction", "frontier_restored"], ["Component-specific reaction", "frontier_mended"]]
const FAMILY_NAMES := {"belt_buckle": "Western belt buckle", "revolver": "Frontier revolver", "canteen": "Frontier canteen", "flask": "Hip flask",
	"sheriff_badge": "Lawman's badge"}

static var wanted := false                ## the next game to load is a testing session (set just before reloading)

var game: Node
var panel: PanelContainer
var family: OptionButton
var variant: OptionButton
var condition: OptionButton
var inspection: OptionButton
var damage_box: VBoxContainer
var checks := {}                          ## damage id -> CheckBox
var task: OptionButton
var npc: OptionButton
var kind_of_line: OptionButton
var line_label: Label
var status: Label
var pieces := {}                          ## item id -> its stock entry in this session (never two of one variant)
var preview: Node3D
var preview_of: Dictionary = {}
var _line := -1
var _arriving := false                    ## a spawned caller is to be let in once they reach the door

## Called by main.gd before it builds the shop.
static func prepare(g: Node) -> void:
	if "--frontier-test" in OS.get_cmdline_user_args() and not Engine.has_meta("frontier_left"):
		wanted = true
	if not wanted:
		return
	g.set("test_session", true)
	g.set("cinematics", false)                ## (no intro; and the game only ever saves with these on)
	g.set("title_menu", false)
	Prefs.load_prefs()
	Prefs.apply_audio()
	Prefs.apply_screen()

func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = get_parent()
	_build()
	panel.visible = false
	if _testing():
		_begin.call_deferred()

func _testing() -> bool:
	return bool(game.get("test_session"))

## The session as testing wants it: quiet, rich, nothing due.
func _begin() -> void:
	game.skip_tutorial()
	game.queue.clear()
	game.visits.next_in = -1.0
	game.visits.wait_left = -1.0
	game.state = "idle"
	game.money = CASH
	panel.visible = true
	_say_status("Testing session. Nothing here is saved.")

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F8:
		panel.visible = not panel.visible
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if not _testing() or game == null:
		return
	game.visits.next_in = -1.0                 ## only the callers you ask for
	if _arriving and game.state == "at_door":
		_arriving = false
		game.buzz_in()

# ---- the panel --------------------------------------------------------------------------------------------------------------------

func _build() -> void:
	panel = PanelContainer.new()
	panel.position = Vector2(8, 8)
	panel.custom_minimum_size = Vector2(330, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.06, 0.94)
	style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.custom_minimum_size = Vector2(330, 640)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	_label(box, TITLE)
	if not _testing():
		_label(box, "The day in progress is left unsaved. Exit Testing Mode returns to the main menu.")
		_button(box, "Enter Testing Mode", enter)
		return
	status = _label(box, "")
	family = _options(box, "Antique Family", FrontierItems.KINDS.keys().map(func(k: String) -> String: return FAMILY_NAMES[k]))
	variant = _options(box, "Variant", [])
	condition = _options(box, "Condition", CONDITIONS)
	_label(box, "Damage")
	damage_box = VBoxContainer.new()
	box.add_child(damage_box)
	inspection = _options(box, "Inspection State", INSPECTION)
	family.item_selected.connect(func(_i: int) -> void: _fill_variants())
	variant.item_selected.connect(func(_i: int) -> void: _fill_damage())
	condition.item_selected.connect(func(_i: int) -> void: _preset())
	_button(box, "Place on Appraisal Mat", place_on_mat)
	_button(box, "Place on Workbench", place_on_bench)
	_button(box, "Place on Display Shelf", place_on_shelf)
	_button(box, "Add to Test Inventory", add_to_inventory)
	_rule(box)
	_button(box, "Unlock Test Equipment", unlock)
	task = _options(box, "Restoration Task", [])
	_button(box, "Start Restoration", start_restoration)
	_button(box, "Start at Selected Task", start_task)
	_button(box, "Preview Before", func() -> void: show_preview(false))
	_button(box, "Preview After", func() -> void: show_preview(true))
	_button(box, "Close Preview", close_preview)
	_button(box, "Reset Current Task", reset_task)
	_button(box, "Reset Restoration", reset_restoration)
	_button(box, "Interrupt Restoration", interrupt)
	_button(box, "Resume Restoration", resume)
	_rule(box)
	npc = _options(box, "Customer", [])
	for id: String in ["trapper", "collector", "widow", "kid", "drifter", "collector_b", "decorator"]:
		npc.add_item(_name_of(id))
		npc.set_item_metadata(npc.item_count - 1, id)
	_button(box, "Spawn Seller", spawn_seller)
	_button(box, "Spawn Buyer", spawn_buyer)
	_button(box, "Ring Doorbell", ring_doorbell)
	_button(box, "Customer Arrives During Restoration", arrive_during_restoration)
	_button(box, "Clear Test Customer", clear_customer)
	_rule(box)
	kind_of_line = _options(box, "Dialogue", DIALOGUE.map(func(d: Array) -> String: return d[0]))
	kind_of_line.item_selected.connect(func(_i: int) -> void: _line = -1)
	_button(box, "Test Dialogue", func() -> void:
		_line = -1
		next_line())
	_button(box, "Next Dialogue Line", next_line)
	line_label = _label(box, "")
	_rule(box)
	_button(box, "Clear Test Scenario", clear_scenario)
	_button(box, "Exit Testing Mode", leave)
	_fill_variants()

func _label(box: Control, t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(306, 0)
	box.add_child(l)
	return l

func _button(box: Control, t: String, what: Callable) -> Button:
	var b := Button.new()
	b.name = t.validate_node_name()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(what)
	box.add_child(b)
	return b

func _options(box: Control, t: String, items: Array) -> OptionButton:
	_label(box, t)
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	o.fit_to_longest_item = false
	o.custom_minimum_size = Vector2(306, 0)
	for i: String in items:
		o.add_item(i)
	box.add_child(o)
	return o

func _rule(box: Control) -> void:
	box.add_child(HSeparator.new())

func _say_status(t: String) -> void:
	if status != null:
		status.text = t

func _name_of(id: String) -> String:
	var info: Dictionary = People.FOLK[id] if People.FOLK.has(id) else People.BUYERS[id]
	return String(info["name"])

# ---- choosing a piece -------------------------------------------------------------------------------------------------------------

func kind() -> String:
	return FrontierItems.KINDS.keys()[maxi(family.selected, 0)]

func item_id() -> String:
	return String(variant.get_item_metadata(maxi(variant.selected, 0)))

## Selects a variant by id (also used by the tests).
func select(id: String, wear := -1) -> void:
	family.select(FrontierItems.KINDS.keys().find(FrontierItems.ITEMS[id]["kind"]))
	_fill_variants()
	for i in variant.item_count:
		if variant.get_item_metadata(i) == id:
			variant.select(i)
	_fill_damage()
	if wear >= 0:
		condition.select(wear)
		_preset()

func _fill_variants() -> void:
	variant.clear()
	for id: String in FrontierItems.ITEMS:
		var d: Dictionary = FrontierItems.ITEMS[id]
		if d["kind"] == kind():
			variant.add_item("%s  (%s)" % [FrontierText.item(id, "name"), id])
			variant.set_item_metadata(variant.item_count - 1, id)
	variant.select(0)
	_fill_damage()

## The damage this variant can carry: its repairable faults, its lasting dent, its places for dirt.
func supported(id: String) -> Dictionary:
	var all := FrontierItems.make_exact(id, ["*"], ["*"], true)
	var dent := (all["clues"] as Array).any(func(c: Dictionary) -> bool: return c["id"] == "dent")
	return {"faults": all["faults"], "marks": all["marks"], "dent": dent}

func _fill_damage() -> void:
	for c: Node in damage_box.get_children():
		c.queue_free()
	checks.clear()
	var can := supported(item_id())
	var names: Array = []
	for f: String in can["faults"]:
		names.append([f, "Fault: " + f])
	for m: String in can["marks"]:
		names.append([m, "Dirt: " + m])
	if can["dent"]:
		names.append(["dent", "Lasting dent"])
	for n: Array in names:
		var c := CheckBox.new()
		c.text = n[1]
		c.focus_mode = Control.FOCUS_NONE
		damage_box.add_child(c)
		checks[n[0]] = c
	_preset()
	_fill_tasks()

## A condition preset ticks the damage that goes with it; each box can still be changed.
func _preset() -> void:
	var level := maxi(condition.selected, 0)
	var can := supported(item_id())
	for key: String in checks:
		var on := false
		if key in can["marks"]:
			on = level >= 1 and (level >= 2 or key == (can["marks"] as Array)[0])
		elif key == "dent":
			on = level >= 3
		else:
			on = level == 4 or (level == 3 and key == (can["faults"] as Array)[0])
		(checks[key] as CheckBox).button_pressed = on

func _ticked(from: Array) -> Array:
	return from.filter(func(k: String) -> bool: return checks.has(k) and (checks[k] as CheckBox).button_pressed)

## The chosen piece exactly as chosen: no dice, and the condition never touches whether it's genuine.
func build_item() -> Dictionary:
	var id := item_id()
	var can := supported(id)
	var dent := checks.has("dent") and (checks["dent"] as CheckBox).button_pressed
	var it := FrontierItems.make_exact(id, _ticked(can["faults"]), _ticked(can["marks"]), dent)
	Condition.ensure(it)
	var amount: float = AMOUNT[maxi(condition.selected, 0)]
	for layer: String in Condition.layers(it):
		it[Condition.KEYS[layer][0]] = amount
		it["cond0"][layer] = amount
	it["appraised0"] = Items.estimate(it)
	if inspection.selected == 1:
		it["found"] = (it["clues"] as Array).map(func(c: Dictionary) -> String: return c["id"])
	it["dev"] = true
	Mechanism.ensure(it)
	return it

# ---- where it goes ----------------------------------------------------------------------------------------------------------------

func _busy() -> bool:
	if game.state == "walking":
		_say_status("Wait for the caller to finish walking.")
		return true
	return false

## Takes any test copy of this variant out of the session, so there is never a second one.
func _remove(id: String) -> void:
	close_preview()
	if pieces.has(id):
		var st: Dictionary = pieces[id]
		if game.restoring and game.restore_st == st:
			game.stop_restore()
		if game.suspended == st:
			game.suspended = {}
		if st["node"] != null and is_instance_valid(st["node"]):
			(st["node"] as Node3D).queue_free()
		game.stock.erase(st)
		game.purchases.erase(st.get("record", {}))
		pieces.erase(id)
	if game.item is Dictionary and game.item.get("id", "") == id and game.item_node != null:
		clear_customer()

func _stand(it: Dictionary, listed: bool) -> Dictionary:
	_remove(it["id"])
	var slot: Vector3 = game._free_slot(0)
	if slot == Vector3.INF:
		_say_status("The shelves are full. Clear Test Scenario to start over.")
		return {}
	var node := Models.build(it)
	Mechanism.attach(node, it)
	Dirt.prepare(node)
	game.add_child(node)
	node.global_transform = game._seat(node, slot)
	Dirt.show(node, it)
	var record := {}
	if listed:
		record = {"name": String(it["name"]), "kind": String(it["kind"]), "from": "Developer testing", "day": game.day, "paid": 0, "status": "shelf", "findings": []}
		game.purchases.append(record)
	var st := {"item": it, "paid": 0, "node": node, "slot": slot, "record": record}
	game.stock.append(st)
	pieces[it["id"]] = st
	_fill_tasks()
	return st

func place_on_shelf() -> void:
	if not _stand(build_item(), false).is_empty():
		_say_status("On the display shelf.")

func add_to_inventory() -> void:
	if not _stand(build_item(), true).is_empty():
		_say_status("In the test inventory (the ledger lists it).")

func place_on_bench() -> void:
	if _busy():
		return
	var st := _stand(build_item(), false)
	if st.is_empty():
		return
	_start(st)

## A seller walks in with the chosen piece and sets it on the mat: inspection and haggling work as in play.
func place_on_mat() -> void:
	if _busy():
		return
	var it := build_item()
	_remove(it["id"])
	clear_customer()
	var who := _chosen_npc(false)
	_caller({"type": "seller", "id": who, "info": People.FOLK[who], "test_item": it})
	game.figure.position = game.PORCH
	game.state = "at_door"
	game.buzz_in()
	_say_status("%s is bringing it in." % _name_of(who))

# ---- restoration ------------------------------------------------------------------------------------------------------------------

func unlock() -> void:
	game.equip_all()
	_say_status("All equipment delivered for this session.")

func current() -> Dictionary:
	return pieces.get(item_id(), {})

func _start(st: Dictionary) -> void:
	close_preview()
	if game.tools_owned.is_empty():
		_say_status("No tools: press Unlock Test Equipment, then Start Restoration.")
		return
	if game.restoring:
		if game.restore_st == st:
			return
		game.stop_restore()
	game.at_bench = true
	game.start_restore(st)
	_say_status("At the bench. Work it with the tools as in play.")

func start_restoration() -> void:
	var st := current()
	if st.is_empty():
		_say_status("Place this variant first.")
		return
	_start(st)

func _fill_tasks() -> void:
	if task == null:
		return
	var keep := String(task.get_item_metadata(task.selected)) if task.selected >= 0 else ""
	task.clear()
	var st := current() if variant != null else {}
	var it: Dictionary = st.get("item", {}) if not st.is_empty() else build_item_for_tasks()
	for s: Dictionary in Mechanism.steps_of(it):
		var kit := ""
		for k: Dictionary in Craft.KITS:
			if s.has("tool") and s["tool"] in k["tools"]:
				kit = k["short"]
		if s.has("kit"):
			kit = Craft.kit(s["kit"])["short"]
		task.add_item("%s%s" % [s["text"], "" if kit == "" else "  [%s]" % kit])
		task.set_item_metadata(task.item_count - 1, s["id"])
		if s["id"] == keep:
			task.select(task.item_count - 1)

func build_item_for_tasks() -> Dictionary:
	var can := supported(item_id())
	return FrontierItems.make_exact(item_id(), _ticked(can["faults"]), _ticked(can["marks"]), false)

## Marks every task before the chosen one as done (without paying), so the chosen one is next: then you do it yourself.
func start_task() -> void:
	var st := current()
	if st.is_empty() or task.selected < 0:
		_say_status("Place this variant first, then pick a task.")
		return
	var want := String(task.get_item_metadata(task.selected))
	if game.restoring:
		game.stop_restore()
	var it: Dictionary = st["item"]
	_restore_state(it, [])
	var done: Array = []
	for s: Dictionary in Mechanism.steps_of(it):
		if s["id"] == want:
			break
		done.append(s["id"])
	_restore_state(it, done)
	_rebuild(st)
	_start(st)

## Puts a piece's work to exactly the tasks in `done`: the rest as it arrived.
func _restore_state(it: Dictionary, done: Array) -> void:
	it["repair"] = {"done": [], "dust": 1.0, "fixed": false}
	it.erase("restored")
	for layer: String in Condition.layers(it):
		it[Condition.KEYS[layer][0]] = float(it["cond0"].get(layer, 0.0))
		it.erase(Condition.KEYS[layer][1])
	for c: Dictionary in it["clues"]:
		if c.has("fault"):
			c.erase("repaired")
			c["text"] = FrontierText.fault(String(c["fault"]), "clue")
	for s: Dictionary in Mechanism.steps_of(it):
		if not s["id"] in done:
			continue
		(it["repair"]["done"] as Array).append(s["id"])
		if s.has("meter"):
			it["repair"][s["meter"]] = 0.0
		if s["kind"] == "clean":
			for layer: String in s["layers"]:
				it[Condition.KEYS[layer][0]] = 0.0
		if s.get("final", false):
			for c: Dictionary in it["clues"]:
				if c["id"] == String(s["fault"]) + "_fault":
					c["repaired"] = true
					c["text"] = FrontierText.fault(String(s["fault"]), "after_repair")
	it["repair"]["fixed"] = Mechanism.next_step(it).is_empty()
	Condition.revalue(it)

func _rebuild(st: Dictionary) -> void:
	if st["node"] != null and is_instance_valid(st["node"]):
		(st["node"] as Node3D).queue_free()
	var node := Models.build(st["item"])
	Mechanism.attach(node, st["item"])
	Dirt.prepare(node)
	game.add_child(node)
	node.global_transform = game._seat(node, st["slot"])
	st["node"] = node
	Dirt.show(node, st["item"])

func reset_task() -> void:
	var st := current()
	if st.is_empty() or task.selected < 0:
		return
	var want := String(task.get_item_metadata(task.selected))
	var was_working: bool = game.restoring and game.restore_st == st
	if game.restoring:
		game.stop_restore()
	var done: Array = (st["item"]["repair"]["done"] as Array).duplicate()
	done.erase(want)
	for pair: Array in FrontierBench.PAIRS:                     ## a part's removal and its fitting go back together
		if want in pair:
			done.erase(pair[0])
			done.erase(pair[1])
	_restore_state(st["item"], done)
	_rebuild(st)
	if was_working:
		_start(st)
	_say_status("Task reset.")

func reset_restoration() -> void:
	var st := current()
	if st.is_empty():
		return
	if game.restoring:
		game.stop_restore()
	if game.suspended == st:
		game.suspended = {}
	_restore_state(st["item"], [])
	_rebuild(st)
	_say_status("Restoration reset.")

## A picture of the piece as it arrived, or with every task done, standing at the bench. The piece itself is not changed.
func show_preview(after: bool) -> void:
	var st := current()
	var it: Dictionary = (st["item"] as Dictionary).duplicate(true) if not st.is_empty() else build_item()
	if game.restoring:
		game.suspend_restore()
	close_preview()
	var all: Array = Mechanism.steps_of(it).map(func(s: Dictionary) -> String: return s["id"])
	_restore_state(it, all if after else [])
	preview = Models.build(it)
	Mechanism.attach(preview, it)
	Dirt.prepare(preview)
	game.add_child(preview)
	Dirt.show(preview, it)
	preview.global_position = game.BENCH_SPOT + Vector3(0, game.HOLD_LIFT, 0)
	preview.scale = Vector3.ONE * game.BENCH_SCALE
	preview.rotation = Vector3(0.55 if it["kind"] in ["belt_buckle", "revolver", "sheriff_badge"] else 0.0, -PI * 0.5, 0)
	preview_of = st
	if not st.is_empty() and st["node"] != null:
		(st["node"] as Node3D).visible = false
	game.to_bench()
	_say_status("Preview: %s." % ("after restoration" if after else "before restoration"))

func close_preview() -> void:
	if preview != null and is_instance_valid(preview):
		preview.queue_free()
	preview = null
	if not preview_of.is_empty() and preview_of.get("node") != null and is_instance_valid(preview_of["node"]):
		(preview_of["node"] as Node3D).visible = true
	preview_of = {}

func interrupt() -> void:
	if not game.restoring:
		_say_status("Nothing is on the bench.")
		return
	game.suspend_restore()
	_say_status("Set aside, as when a caller is answered.")

func resume() -> void:
	close_preview()
	if game.suspended.is_empty():
		_say_status("Nothing is set aside.")
		return
	game.at_bench = true
	game.resume_restore()

# ---- callers ------------------------------------------------------------------------------------------------------------------------

func _chosen_npc(buyer: bool) -> String:
	var id := String(npc.get_item_metadata(maxi(npc.selected, 0)))
	if buyer:
		return id if People.BUYERS.has(id) else "collector_b"
	return id if People.FOLK.has(id) else "trapper"

## Puts a caller in the street, ready to walk or ring.
func _caller(visitor: Dictionary) -> void:
	game.visit_n += 1
	game.door_engaged = false
	game.visitor = visitor
	game.figure = People.figure(visitor["info"], visitor["id"])
	game.figure.position = game.STREET
	game.add_child(game.figure)
	People.set_layers(game.figure, 2)

func _free_for_caller() -> bool:
	if _busy():
		return false
	if not game.visitor.is_empty() and game.state != "idle":
		_say_status("Clear Test Customer first.")
		return false
	return true

func _send(entry: Dictionary, let_in: bool) -> void:
	game.queue.clear()
	game.queue.append(entry)
	_arriving = let_in
	game.state = "idle"
	game._next_visitor()

func spawn_seller() -> void:
	if not _free_for_caller():
		return
	var it := build_item()
	_remove(it["id"])
	_send({"type": "seller", "id": _chosen_npc(false), "test_item": it}, true)
	_say_status("A seller is on the way with the chosen piece.")

func spawn_buyer() -> void:
	if not _free_for_caller():
		return
	if current().is_empty():
		place_on_shelf()
	_send({"type": "buyer", "id": _chosen_npc(true)}, true)
	_say_status("A buyer is on the way.")

## Someone rings and waits on the step for you to answer.
func ring_doorbell() -> void:
	if not _free_for_caller():
		return
	var id := String(npc.get_item_metadata(maxi(npc.selected, 0)))
	if People.BUYERS.has(id):
		if current().is_empty():
			place_on_shelf()
		_send({"type": "buyer", "id": id}, false)
	else:
		var it := build_item()
		_remove(it["id"])
		_send({"type": "seller", "id": id, "test_item": it}, false)
	_say_status("They're on their way to the door.")

func arrive_during_restoration() -> void:
	if not game.restoring:
		_say_status("Start Restoration first.")
		return
	var id := _chosen_npc(true) if People.BUYERS.has(String(npc.get_item_metadata(maxi(npc.selected, 0)))) else _chosen_npc(false)
	if not game.visitor.is_empty() and game.state != "idle":
		_say_status("Clear Test Customer first.")
		return
	var entry := {"type": "buyer", "id": id} if People.BUYERS.has(id) else {"type": "seller", "id": id}
	if entry["type"] == "seller":
		entry["test_item"] = FrontierItems.make_exact(_other_id(), [], [], false)
	_send(entry, false)
	_say_status("Keep working: the doorbell will ring.")

## A different variant for the caller to bring, so the piece on the bench isn't doubled.
func _other_id() -> String:
	for id: String in FrontierItems.ITEMS:
		if id != item_id() and not pieces.has(id):
			return id
	return item_id()

func clear_customer() -> void:
	if _busy():
		return
	_arriving = false
	if game.state == "at_door":
		game._porch_off()
	if game.figure != null and is_instance_valid(game.figure):
		game.figure.queue_free()
		game.figure = null
	if game.item_node != null and is_instance_valid(game.item_node):
		game.item_node.queue_free()
		game.item_node = null
	game.ui.hide_actions()
	game.ui.hide_choices()
	game.ui.hide_speech()
	game.item = {}
	game.visitor = {}
	game.visit_n += 1
	game.state = "idle"

# ---- dialogue ---------------------------------------------------------------------------------------------------------------------

## The supplied lines that fit: the chosen kind of line, the chosen family, [caller, entry] for every caller who has one.
func eligible_lines() -> Array:
	var cat: String = DIALOGUE[maxi(kind_of_line.selected, 0)][1]
	var chosen := String(npc.get_item_metadata(maxi(npc.selected, 0)))
	var out: Array = []
	var everyone: Array = []
	for id: String in ["trapper", "collector", "widow", "kid", "drifter", "collector_b", "decorator"]:
		for e: Dictionary in DialogueManager.lines_of(id, cat):
			if (e["when"]["kind"] as Array).has(kind()):
				everyone.append([id, e])
				if id == chosen:
					out.append([id, e])
	return out if not out.is_empty() else everyone

func next_line() -> void:
	var list := eligible_lines()
	if list.is_empty():
		line_label.text = "No supplied line of this type for this antique family."
		return
	_line = (_line + 1) % list.size()
	var id: String = list[_line][0]
	var e: Dictionary = list[_line][1]
	line_label.text = "%d of %d, %s: %s" % [_line + 1, list.size(), _name_of(id), e["text"]]
	game.ui.say(_name_of(id), "\"%s\"" % e["text"])

# ---- the session ------------------------------------------------------------------------------------------------------------------

func enter() -> void:
	wanted = true
	get_tree().paused = false
	get_tree().reload_current_scene()

func clear_scenario() -> void:
	enter()

func leave() -> void:
	wanted = false
	get_tree().paused = false
	Engine.set_meta("frontier_left", true)
	get_tree().reload_current_scene()
