extends RefCounted
class_name TutorialSteps
## What is taught, step by step (scripts/tutorial.gd shows it): the first morning's tour of the shop and Old Amos's visit, and a short
## lesson for each workbench tool the first time there is work for it.

const NOTHING := []                      ## a step that only wants looking or reading

## True if `c` is something the player could press this moment: there, shown, enabled, not faded away, part of whatever page lies on
## top (the catalogue, or the slip over it), and on the screen. The tutorial points at nothing else.
static func usable(c: Control) -> bool:
	if c == null or not is_instance_valid(c) or c.is_queued_for_deletion() or not c.is_visible_in_tree():
		return false
	if c is BaseButton and (c as BaseButton).disabled:
		return false
	var alpha := 1.0
	var top: Node = c
	var ui: ShopUi = null
	while top != null:
		if top is CanvasItem:
			alpha *= (top as CanvasItem).modulate.a
		if top is ShopUi:
			ui = top
			break
		top = top.get_parent()
	if alpha < 0.3:
		return false
	if ui != null and ui._supplies != null and is_instance_valid(ui._supplies):
		var front: Node = ui._order_box if ui.supplies_modal() else ui._supplies
		if not front.is_ancestor_of(c):
			return false
	var r := c.get_global_rect()
	return r.size.x > 1.0 and c.get_viewport_rect().encloses(r.grow(-2.0))

## A button on screen by its words (or "" ) among the children of `box`.
static func _button(box: Node, begins: String) -> Rect2:
	if box == null or not is_instance_valid(box):
		return Rect2()
	for c in box.find_children("*", "BaseButton", true, false):
		var b := c as BaseButton
		if (String(b.name) == begins or (b is Button and (b as Button).text.begins_with(begins))) and usable(b):
			return b.get_global_rect()
	return Touch.button_rect(begins)                          ## a touch screen: the glass and Insight are among its own buttons

static func _row(g: Node3D, name_: String) -> Rect2:
	var page: Control = g.ui._supplies
	if page == null or not is_instance_valid(page):
		return Rect2()
	var found := page.find_children(name_, "Control", true, false).filter(func(c: Control) -> bool: return usable(c))
	return (found[0] as Control).get_global_rect() if not found.is_empty() else Rect2()

## What the player has done during the tour, written into `m` as it happens, whatever step is showing (so nothing done early is
## asked for again). Looked at every frame while the tour runs; the marks are only ever added.
static func observe(g: Node3D, m: Dictionary) -> void:
	var amos: bool = bool(g.visitor.get("tutorial", false))
	var counter: bool = g.station() == g.Station.COUNTER and g.state in g.VIEW_STATES
	if counter and absf(g.look_yaw) + absf(g.look_pitch) > 0.12:
		m["looked"] = true
	if g.at_monitor:
		m["monitor"] = true
	if g.station() == g.Station.BENCH:
		m["bench"] = true
	if g.ui._supplies != null:
		m["catalogue"] = true
	if not g.craft.order_of("cleaning").is_empty() or "cleaning" in g.craft.delivered:
		m["ordered"] = true
	if amos:
		if (g.state in ["talk", "inspect", "haggle"] or g.visitor.has("piece")) and not g.visitor.get("leaving", false):     ## (walking alone may be the way up the path)
			m["admitted"] = true
		if "item" in (g.visitor.get("asked_slots", []) as Array):
			m["asked"] = true
		if g.state == "haggle":
			m["offered"] = true
		if g.visitor.get("leaving", false):
			m["done_amos"] = true
		if g.item_node != null and is_instance_valid(g.item_node) and g.state in ["talk", "inspect", "haggle"]:
			var lv: Living = g._living()
			var lids := {}
			if lv != null:
				for p: Dictionary in lv.parts:
					if p["type"] == "hinge":
						lids[p["name"]] = float(p["target"])
				if lv.winding > 0.0 or lv.running > 0.0:
					m["wound"] = true
			if not m.has("_lids"):
				m["_lids"] = lids                                    ## how it lay when it was put down
			elif lids != m["_lids"]:
				m["lid"] = true
			if g.state == "inspect":
				m["inspected"] = true
				if g.want_q.angle_to(g.rest_q) > 0.7:
					m["turned"] = true
			if g.lens_up:
				m["lens"] = true
			for c: Dictionary in g.item["clues"]:
				if c["id"] in g.item.get("found", []):
					m["found_" + InspectRules.way(String(g.item.get("kind", "")), c)] = true
			if g.eye_on:
				m["eye"] = true
			if not (g.item.get("found", []) as Array).is_empty():
				m["found"] = true
	if m.get("admitted", false) and (g.state == "idle" or not amos):
		m["done_amos"] = true                                        ## gone, however it ended (sold, bought or walked out)

## Is there such a detail on the piece in hand that can be seen at all?
static func _has(g: Node3D, way: String) -> bool:
	return g.item.get("clues", []).any(func(c: Dictionary) -> bool:
		return not c.get("ear_only", false) and not c.has("story") and InspectRules.way(String(g.item.get("kind", "")), c) == way)

## The first morning (the owner's wording, polish brief Phase 1). "done" reads the marks, so a step already satisfied is passed over;
## no step waits on anything that can no longer happen. "linger": an explanation that moves on by itself after that many seconds on
## screen. Nothing is ticked off and there is nothing to confirm.
static func tour(g: Node3D) -> Array:
	var m: Dictionary = g.marks
	var monitor := func() -> Vector3: return g.monitor_screen
	var bench := func() -> Vector3: return Shop.WORK_SPOT
	var had := func(key: String) -> Callable: return func() -> bool: return m.get(key, false)
	var gone := func() -> bool: return m.get("done_amos", false)
	var catalogue := func() -> Rect2: return _button(g.ui._actions, "Equipment Catalogue")
	var steps: Array = [
		{"id": "look", "hold": true, "world": monitor,
			"text": func() -> String: return "Hold the left mouse button and drag to look around." if g._drag_look() else "Move the mouse to look around. Click the porch monitor, the counter mat or the workbench to go there.",
			"icons": func() -> Array: return ["mouse_drag"] if g._drag_look() else [],
			"when": func() -> bool: return g.state == "idle", "done": func() -> bool: return m.get("looked", false) or m.get("monitor", false)},
		{"id": "monitor", "hold": true, "text": "Check the porch monitor before opening the door. You can decide who enters your shop.",
			"icons": func() -> Array: return ["key:C"] if g._drag_look() else [], "world": monitor, "done": had.call("monitor")},
		{"id": "to_bench", "hold": true, "icons": ["key:E"], "world": bench,
			"text": func() -> String: return "Order restoration equipment from the catalogue." if g._drag_look() else "Order restoration equipment from the catalogue: click the workbench.",
			"done": func() -> bool: return m.get("bench", false) or m.get("catalogue", false)},
		{"id": "catalogue", "hold": true, "dim": false, "text": "Order restoration equipment from the catalogue.",
			"icons": func() -> Array: return ["mouse_left"] if g.station() == g.Station.BENCH else ["key:E"], "target": catalogue,
			"done": had.call("catalogue")},
		{"id": "order", "hold": true, "narrow": true, "dim": false, "linger": 7.0,
			"text": "Equipment arrives by mail. You can start trading while you wait.",
			"when": func() -> bool: return not g.ui.supplies_modal(),
			"done": func() -> bool: return m.get("catalogue", false) and not g.ui.supplies_modal() and (g.ui._supplies == null or m.get("ordered", false))},
		{"id": "close", "hold": true, "narrow": true, "dim": false, "icons": ["mouse_left"], "text": "Close the catalogue when you're ready.",
			"when": func() -> bool: return not g.ui.supplies_modal(),
			"target": func() -> Rect2: return _button(g.ui._supplies, "CloseCatalogue"),
			"done": func() -> bool: return m.get("catalogue", false) and g.ui._supplies == null},
		{"id": "back", "hold": true, "dim": false,
			"text": func() -> String: return "Close the catalogue when you're ready." if g.ui._supplies != null else "Head back to the counter.",
			"icons": func() -> Array: return ["mouse_left"] if g.ui._supplies != null else ["key:Q"],
			"when": func() -> bool: return not g.ui.supplies_modal(),
			"target": func() -> Rect2: return _button(g.ui._supplies, "CloseCatalogue") if g.ui._supplies != null else _button(g.ui._actions, "Back to the counter"),
			"world": func() -> Vector3: return Shop.MAT,
			"done": func() -> bool: return g.station() == g.Station.COUNTER and g.ui._supplies == null},
		{"id": "door", "icons": ["key:C"], "world": monitor, "enter": func() -> void: g.call_first_customer(), "text": "Someone's at the door.",
			"when": func() -> bool: return g.state == "at_door",   ## (not while they are still on the path)
			"done": func() -> bool: return g.door_engaged or m.get("admitted", false) or gone.call()},
		{"id": "admit", "dim": false, "icons": func() -> Array: return ["mouse_left"] if g.ui.actions_owner == "door" else ["key:C"],
			"text": "Let your first customer in. Turning someone away ends their visit. You can do that with future customers.",
			"target": func() -> Rect2: return _button(g.ui._actions, "Let them in"),
			"done": func() -> bool: return m.get("admitted", false) or gone.call()},
		{"id": "arrive", "text": "", "done": func() -> bool: return g.state in ["talk", "inspect", "haggle"] or gone.call()},
		{"id": "inspect", "icons": ["mouse_left"], "dim": false, "text": "Pick up the music box to examine it.",
			"target": func() -> Rect2: return _button(g.ui._actions, "Take a closer look"),
			"done": func() -> bool: return m.get("inspected", false) or m.get("offered", false) or gone.call()},
	]
	## with the piece in hand: passed over if already done (or if it can't be); put it down and the note says how to go on
	var held: Array = [
		["turn", "turned", "Hold and drag to turn the piece.", ["mouse_drag"], func() -> bool: return false, 0.0, ""],
		["part", "lid", "Right-click a moving part to operate it.", ["mouse_right", "key:E"],
			func() -> bool: return g._living() != null and not (g._living().parts as Array).any(func(p: Dictionary) -> bool: return p["type"] == "hinge"), 0.0, ""],
		["works", "wound", "Try winding the mechanism.", ["mouse_right"],
			func() -> bool: return g._living() != null and not g._living().has_key(), 20.0, ""],
		["plain", "found_normal", "Look over the piece. Some details are easy to spot.", ["mouse_left"],
			func() -> bool: return not _has(g, "normal"), 20.0, ""],
		["lens", "found_magnifier", "When you see Look closer, use your magnifying glass.", ["key:Z", "mouse_left"],
			func() -> bool: return not _has(g, "magnifier"), 40.0, "Glass"],
		["eye", "eye", "Experience helps you notice things others might overlook. Press V to concentrate.", ["key:V"], func() -> bool: return false, 0.0, "Insight"],
		["detail", "found_combined", "Take a closer look at the highlighted detail.", ["mouse_drag", "key:Z", "mouse_left"],
			func() -> bool: return not _has(g, "combined"), 40.0, ""],
		["notes", "", "Your observations are recorded in the appraisal notes.", [], func() -> bool: return false, 6.0, ""],
	]
	for h: Array in held:
		var key: String = h[1]
		var words: String = h[2]
		var icons: Array = h[3]
		var cannot: Callable = h[4]
		var button: String = h[6]
		var s := {"id": h[0], "dim": false,
			"text": func() -> String: return words if g.state == "inspect" else "Pick up the music box to examine it.",
			"icons": func() -> Array: return icons if g.state == "inspect" else ["mouse_left"],
			"target": func() -> Rect2:
				if g.state != "inspect":
					return _button(g.ui._actions, "Take a closer look")
				return _button(g.ui._look_tools, button) if button != "" else Rect2(),
			"done": func() -> bool: return (key != "" and m.get(key, false)) or m.get("offered", false) or gone.call() \
				or (g.item_node != null and cannot.call())}
		if float(h[5]) > 0.0:
			s["linger"] = h[5]
		steps.append(s)
	steps.append_array([
		{"id": "negotiate", "narrow": true, "dim": false,
			"text": "The estimated value is your professional assessment. It isn't a guaranteed selling price. The customer's asking price is what they hope to receive. Make an offer that leaves room for a profit.",
			"when": func() -> bool: return g.state == "haggle" or gone.call(), "done": gone},
		{"id": "ready", "hold": true, "linger": 4.5, "when": func() -> bool: return g.state == "idle", "text": "You're ready to run the shop."},
	])
	return steps

const LESSONS := {
	"soft_brush": "Select the brush and work gently over the dirty surface.",
	"cloth": "Use the cloth to clean and polish the surface.",
	"screwdriver": "Select the screwdriver and work on the highlighted fitting.",
	"tweezers": "Use the tweezers to handle the small replacement part.",
	"rust_brush": "Work carefully over the affected metal.",
	"oiler": "Touch the glowing mark: one drop is enough. Oil costs money each time it's used up.",
}

## The first time at the bench with something to do and the means to do it (the owner's words). Each step waits for the real thing;
## what has been done already is passed over; put the piece down and it says to choose one again; nothing left to do ends it.
static func bench_tour(g: Node3D) -> Array:
	var m := {}                                              ## what has happened since it began
	var note := func() -> void:
		if g.browsing != "" or g.restoring:
			m["chose"] = true
		if g.restoring:
			m["fetched"] = true
			if g.bench_lamp != m.get("lamp0", g.bench_lamp):
				m["lamp"] = true
			if not g.tool_down and g.tool_kind == "soft_brush":
				m["brush"] = true
			var dirt: float = Condition.amount(g.restore_st["item"], "dirt")
			if not m.has("dirt0"):
				m["dirt0"] = dirt
				m["lamp0"] = g.bench_lamp
				m["turned0"] = g.turned_bench
			elif dirt <= float(m["dirt0"]) - minf(0.15, float(m["dirt0"]) * 0.6):
				m["brushed"] = true
			if g.turned_bench > float(m["turned0"]) + 60.0:
				m["turned"] = true
			var lv := g.restore_st["node"].get_node_or_null("Living") as Living
			if lv != null:
				var now: Array = lv.parts.filter(func(p: Dictionary) -> bool: return p["type"] == "hinge").map(func(p: Dictionary) -> float: return p["target"])
				if not m.has("lids"):
					m["lids"] = now
				elif now != m["lids"]:
					m["part"] = true
		if g._finishing or (m.get("fetched", false) and not g.restoring and m.get("brushed", false)):
			m["finished"] = true
	var over := func() -> bool:                              ## nothing left that this could teach
		note.call()
		return m.get("finished", false) or (not g.restoring and g.browsing == "" and not g._fetching and not g.stock.any(func(st: Dictionary) -> bool: return g.restore_state(st) == ""))
	var lamp := func() -> Rect2: return Rect2(g.cam.unproject_position(Shop.WORK_LAMP_HEAD), Vector2.ZERO).grow(48.0) if not g.cam.is_position_behind(Shop.WORK_LAMP_HEAD) else Rect2()
	var select := func() -> Rect2: return _button(g.ui._actions, "Select an antique")
	var eligible := func() -> Rect2:
		for st: Dictionary in g.stock:
			if g.browsing != "" and g.area_of(st["slot"]) == g.browsing and g.restore_state(st) == "":
				return g.screen_rect_of(st["node"])
		return Rect2()
	var hinge := func() -> String:
		if not g.restoring:
			return ""
		var lv := g.restore_st["node"].get_node_or_null("Living") as Living
		var mech := Mechanism.of(g.restore_st["node"])
		if lv == null or (mech != null and mech.locked):
			return ""
		for p: Dictionary in lv.parts:
			if p["type"] == "hinge":
				return String(p["name"]).to_lower()
		return ""
	var steps: Array = [
		{"id": "select", "dim": false, "text": "Let's find something that could use a little care.", "icons": ["mouse_left"], "target": select,
			"done": func() -> bool: note.call(); return m.get("chose", false) or over.call()},
		{"id": "choose", "dim": false, "text": "Choose a piece from your shelves to work on.", "icons": ["mouse_left"],
			"target": func() -> Rect2: return eligible.call() if g.browsing != "" else select.call(),
			"done": func() -> bool: note.call(); return m.get("fetched", false) or over.call()},
	]
	var held: Array = [
		["lamp", "A little more light might help.", ["mouse_left"], lamp, func() -> bool: return g.restoring and g.bench_lamp, 9.0],   ## (already lit: passed over)
		["brush", "Pick up the soft brush.", ["mouse_left"], func() -> Rect2: return g.tool_rect("soft_brush"),
			func() -> bool: return not "soft_brush" in g.tools_owned or (g.restoring and Condition.amount(g.restore_st["item"], "dirt") <= 0.03), 0.0],
		["brushed", "Hold the left mouse button and gently brush away the dirt.", ["mouse_left"], func() -> Rect2: return Rect2(),
			func() -> bool: return g.restoring and Condition.amount(g.restore_st["item"], "dirt") <= 0.03, 0.0],
		["turned", "Dirt hides on every side. Hold the right mouse button on the piece and drag to turn it, then keep cleaning.", ["mouse_right", "mouse_drag"], func() -> Rect2: return Rect2(),
			func() -> bool: return false, 0.0],
		["part", "", ["mouse_right"], func() -> Rect2: return Rect2(), func() -> bool: return g.restoring and g._bench_ready and hinge.call() == "", 0.0],
		["finished", "Looking after your stock can make it worth considerably more.", [], func() -> Rect2: return Rect2(), func() -> bool: return false, 25.0],
	]
	for h: Array in held:
		var key: String = h[0]
		var words: String = h[1]
		var where: Callable = h[3]
		var cannot: Callable = h[4]
		var s := {"id": key, "dim": false, "icons": h[2],
			"text": func() -> String:
				if not g.restoring:
					return "Choose a piece from your shelves to work on."
				return ("Right-click the %s to open or close it." % hinge.call()) if key == "part" else words,
			"target": func() -> Rect2:
				if g.restoring:
					return where.call()
				return eligible.call() if g.browsing != "" else select.call(),
			"done": func() -> bool: note.call(); return m.get(key, false) or cannot.call() or over.call()}
		if float(h[5]) > 0.0:
			s["linger"] = h[5]
		steps.append(s)
	return steps

## The first detail that wants both tools: two sentences beside it until it is read (or a quarter of a minute), once in a week.
static func combined_lesson(g: Node3D, id: String) -> Array:
	return [
		{"id": "combined", "dim": false, "linger": 15.0, "icons": ["key:Z", "mouse_left"],
			"text": "Some details need more than a trained eye. Use your magnifying glass to examine the highlighted area.",
			"when": func() -> bool: return g.state == "inspect",
			"done": func() -> bool: return id in g.item.get("found", [])},
	]

## The lesson for `tool` on the piece now on the bench: one note, gone as soon as the tool has done some work. What there was to do is
## noted as it begins, so work done at any moment counts.
static func tool_lesson(g: Node3D, tool: String) -> Array:
	var left := func() -> float: return g.work_left(tool)
	var work0: float = left.call()
	var steps0: int = g.tool_steps_done(tool)
	var button := func() -> Rect2: return g.tool_rect(tool)
	var in_hand := func() -> bool: return g.restoring and not g.tool_down and g.tool_kind == tool
	return [
		{"id": "tool_use", "dim": false, "text": String(LESSONS[tool]),
			"icons": func() -> Array: return ["mouse_left"] if in_hand.call() else ["mouse_left"],
			"target": func() -> Rect2: return Rect2() if in_hand.call() else button.call(),
			"enter": func() -> void: g.bench_show(),
			"done": func() -> bool:
				return g.tool_steps_done(tool) > steps0 or (work0 > 0.0 and left.call() <= work0 - minf(0.12, work0 * 0.6))},
	]
