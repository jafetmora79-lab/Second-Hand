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

## A button on screen by its name (the stable id) or, failing that, its words, among the children of `box`.
static func _button(box: Node, begins: String) -> Rect2:
	if box == null or not is_instance_valid(box):
		return Rect2()
	for c in box.find_children("*", "BaseButton", true, false):
		var b := c as BaseButton
		if (String(b.name) == begins or (b is Button and (b as Button).text.begins_with(begins))) and usable(b):
			return b.get_global_rect()
	return Touch.button_rect(begins)                          ## a touch screen: the glass and Insight are among its own buttons

## The stable name of an action button (see ShopUi._action): "Let them in" -> "Act_Letthemin".
static func act(label: String) -> String:
	return "Act_" + ShopUi._plain(label)

static func _row(g: Node3D, name_: String) -> Rect2:
	var page: Control = g.ui._supplies
	if page == null or not is_instance_valid(page):
		return Rect2()
	var found := page.find_children(name_, "Control", true, false).filter(func(c: Control) -> bool: return usable(c))
	return (found[0] as Control).get_global_rect() if not found.is_empty() else Rect2()

## What the player has done during the tour, written into `m` as it happens, whatever step is showing (so nothing done early is
## asked for again). Looked at every frame while the tour runs; the marks are only ever added. Each is a real action having happened
## (a detail recorded, the piece operated, a page opened), never a screen being up or the camera happening to be somewhere.
static func observe(g: Node3D, m: Dictionary) -> void:
	var amos: bool = bool(g.visitor.get("tutorial", false))
	var counter: bool = g.station() == g.Station.COUNTER and g.state in g.VIEW_STATES
	if counter and absf(g.look_yaw) + absf(g.look_pitch) > 0.12 and not g.monitor_view:
		m["looked"] = true
	if g.at_monitor:
		m["monitor"] = true
		m["looked"] = true
		if not m.has("monitor_since"):
			m["monitor_since"] = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - int(m["monitor_since"]) >= 2500:
			m["monitor_read"] = true                                 ## (leaning in long enough to read the note about it)
	elif not m.get("monitor_read", false):
		m.erase("monitor_since")
	if g.station() == g.Station.BENCH:
		m["bench"] = true
	if g.ui._supplies != null:
		m["catalogue"] = true
		if g.ui.supplies_modal():
			m["slip"] = true                                         ## the order slip has been up: how ordering works has been shown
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
			if g.item.get("tried", false):
				m["tested"] = true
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

## The details of the piece in hand, of this way, that are there to be found and not yet (the ones a copy's tell would be are never
## pointed at: a lesson doesn't say which piece is a copy).
static func _unfound(g: Node3D, way: String) -> Array:
	var kind := String(g.item.get("kind", ""))
	var found: Array = g.item.get("found", [])
	return (g.item.get("clues", []) as Array).filter(func(c: Dictionary) -> bool:
		return not c.get("ear_only", false) and not c.has("story") and not c.get("fake", false) and InspectRules.way(kind, c) == way and not c["id"] in found)

## Is there such a detail on the piece in hand that can be seen at all, found or not?
static func _has(g: Node3D, way: String) -> bool:
	return g.item.get("clues", []).any(func(c: Dictionary) -> bool:
		return not c.get("ear_only", false) and not c.has("story") and not c.get("fake", false) and InspectRules.way(String(g.item.get("kind", "")), c) == way)

## Where the first detail of `way` still to find is, in the world (INF if none): the pointer's place.
static func _clue_spot(g: Node3D, way: String) -> Vector3:
	var left := _unfound(g, way)
	if left.is_empty() or g.item_node == null or not is_instance_valid(g.item_node):
		return Vector3.INF
	return ClueMount.at(g.item_node, left[0])

## The piece's moving parts, or "none": what the lid and winding lessons may ask for.
static func _parts(g: Node3D) -> Dictionary:
	var lv: Living = g._living()
	return {"lid": lv != null and lv.has_hinges(), "key": lv != null and lv.has_key()}

## Where the winding key (or the crown) of the piece in hand is, in the world (INF if it has none).
static func _key_spot(g: Node3D) -> Vector3:
	var lv: Living = g._living()
	if lv == null:
		return Vector3.INF
	for p: Dictionary in lv.parts:
		if p["type"] == "spin" and String(p.get("role", "")) in ["key", "crown"] and p["node"] != null:
			return (p["node"] as Node3D).global_position
	return Vector3.INF

## The first morning (the owner's sequence). "done" reads the marks, so a step already satisfied is passed over; no step waits on
## anything that can no longer happen. "allow" is what may be done while it shows (everything else is refused: see Tutorial.allows).
## Only an informational step ("linger", or "continue" with a button) moves on without an action of the player's.
static func tour(g: Node3D) -> Array:
	var m: Dictionary = g.marks
	var monitor := func() -> Vector3: return g.monitor_screen
	var bench := func() -> Vector3: return Shop.WORK_SPOT
	var had := func(key: String) -> Callable: return func() -> bool: return m.get(key, false)
	var gone := func() -> bool: return m.get("done_amos", false)
	var in_hand := func() -> bool: return g.state == "inspect"
	var inspecting := func(words: String) -> Callable:       ## the note says how to get the piece in hand again, if it has been put down
		return func() -> String: return words if g.state == "inspect" else "Take a closer look at the music box."
	var pick_up := func() -> Rect2: return _button(g.ui._actions, act("Take a closer look"))
	var piece := ["turn", "putdown", "inspect", "lens", "eye", "examine", "part"]     ## (looking at the piece any way is never held back: the lessons only ask for things in order)
	var steps: Array = [
		{"id": "look", "hold": true, "allow": [], "world": monitor,
			"text": func() -> String: return "Hold the left mouse button and drag to look around." if g._drag_look() else "Move your mouse to look around the shop.",
			"icons": func() -> Array: return ["mouse_drag"] if g._drag_look() else [],
			"when": func() -> bool: return g.state == "idle", "done": had.call("looked")},
		{"id": "monitor", "hold": true, "allow": ["monitor"], "text": "That's the porch monitor. Check it before letting anyone inside.",
			"icons": [], "world": monitor, "done": had.call("monitor_read")},
		{"id": "to_bench", "hold": true, "allow": ["bench", "monitor"], "icons": ["key:E"], "world": bench,
			"text": "This is where you'll clean and restore the pieces you buy.",
			"done": had.call("bench")},
		{"id": "catalogue", "hold": true, "dim": false, "allow": ["catalogue"], "text": "You can order restoration equipment from this catalogue.",
			"icons": ["mouse_left"], "target": func() -> Rect2: return _button(g.ui._actions, act("Equipment Catalogue")),
			"done": had.call("catalogue")},
		{"id": "order", "hold": true, "dim": false, "allow": ["order"], "continue": true, "button": "Not now", "icons": ["mouse_left"],
			"text": "Start with a cleaning kit. Equipment arrives by mail the following day.",
			"when": func() -> bool: return g.ui._supplies != null,
			"target": func() -> Rect2:
				if g.ui.supplies_modal():
					return _button(g.ui._supplies, "Confirm")
				return _button(g.ui._supplies, "Order_cleaning"),
			"done": had.call("ordered")},
		{"id": "close", "hold": true, "dim": false, "allow": ["catalogue_close"], "icons": ["mouse_left"], "text": "Close the catalogue when you're ready.",
			"when": func() -> bool: return g.ui._supplies != null and not g.ui.supplies_modal(),
			"target": func() -> Rect2: return _button(g.ui._supplies, "CloseCatalogue"),
			"done": func() -> bool: return m.get("catalogue", false) and g.ui._supplies == null},
		{"id": "back", "hold": true, "dim": false, "allow": ["counter"], "icons": ["key:Q"],
			"text": "Head back to the counter. Let's open for business.",
			"when": func() -> bool: return g.ui._supplies == null,
			"target": func() -> Rect2: return _button(g.ui._actions, act("Back to the counter")),
			"done": func() -> bool: return g.station() == g.Station.COUNTER and g.ui._supplies == null},
		{"id": "door", "allow": ["monitor"], "icons": [], "world": monitor, "enter": func() -> void: g.call_first_customer(),
			"text": "Someone's at the door. Check the monitor.",
			"when": func() -> bool: return g.state == "at_door",   ## (not while they are still on the path)
			"done": func() -> bool: return g.door_engaged or m.get("admitted", false) or gone.call()},
		{"id": "admit", "dim": false, "allow": ["admit"], "icons": ["mouse_left"],
			"text": "Let him in. Turning someone away ends their visit.",
			"target": func() -> Rect2: return _button(g.ui._actions, act("Let them in")),
			"done": func() -> bool: return m.get("admitted", false) or gone.call()},
		{"id": "arrive", "allow": [], "text": "", "done": func() -> bool: return g.state in ["talk", "inspect", "haggle"] or gone.call()},
		{"id": "inspect", "dim": false, "allow": ["inspect"], "icons": ["mouse_left"], "text": "Take a closer look at the music box.",
			"target": pick_up,
			"done": func() -> bool: return m.get("inspected", false) or gone.call()},
	]
	## with the piece in hand: each lesson is passed over if the piece can't teach it or it is already done; put the piece down and
	## the note says how to pick it up again. None moves on by a timer: only by the thing being done.
	var no_part := func() -> bool: return g.item_node == null or not (_parts(g)["lid"] or _parts(g)["key"])
	var no_key := func() -> bool: return g.item_node == null or not _parts(g)["key"]
	var held: Array = [
		{"id": "turn", "allow": piece, "text": inspecting.call("Hold the mouse button and drag to turn the piece."), "icons": func() -> Array: return ["mouse_drag"] if in_hand.call() else ["mouse_left"],
			"target": func() -> Rect2: return Rect2() if in_hand.call() else pick_up.call(),
			"done": func() -> bool: return m.get("turned", false) or gone.call()},
		{"id": "part", "allow": ["part"] + piece, "text": inspecting.call("Right-click a moving part to operate it. Try the lid or winding key."),
			"icons": func() -> Array: return ["mouse_right"] if in_hand.call() else ["mouse_left"],
			"target": func() -> Rect2: return Rect2() if in_hand.call() else pick_up.call(),
			"done": func() -> bool: return m.get("lid", false) or m.get("wound", false) or no_part.call() or gone.call()},
		{"id": "works", "allow": ["part"] + piece, "text": inspecting.call("Try winding the mechanism."),
			"icons": func() -> Array: return ["mouse_right"] if in_hand.call() else ["mouse_left"],
			"target": func() -> Rect2: return Rect2() if in_hand.call() else pick_up.call(),
			"world": func() -> Vector3: return _key_spot(g) if in_hand.call() else Vector3.INF,
			"done": func() -> bool: return m.get("tested", false) or no_key.call() or gone.call()},
		{"id": "plain", "allow": ["part", "examine"] + piece, "text": inspecting.call("Left-click a detail to examine it."),
			"icons": func() -> Array: return ["mouse_left"],
			"target": func() -> Rect2: return Rect2() if in_hand.call() else pick_up.call(),
			"world": func() -> Vector3: return _clue_spot(g, "normal") if in_hand.call() else Vector3.INF,
			"done": func() -> bool: return m.get("found_normal", false) or (g.item_node != null and _unfound(g, "normal").is_empty()) or gone.call()},
		{"id": "lens", "allow": ["lens", "part", "examine"] + piece, "text": inspecting.call("Press Z to use your magnifying glass. Press Z again to put it away."),
			"icons": func() -> Array: return ["key:Z", "mouse_left"] if in_hand.call() else ["mouse_left"],
			"target": func() -> Rect2:
				if not in_hand.call():
					return pick_up.call()
				return _button(g.ui._look_tools, "Glass") if not g.lens_up else Rect2(),
			"world": func() -> Vector3: return _clue_spot(g, "magnifier") if in_hand.call() and g.lens_up else Vector3.INF,
			"done": func() -> bool: return m.get("found_magnifier", false) or (g.item_node != null and _unfound(g, "magnifier").is_empty()) or gone.call()},
		{"id": "lens_off", "allow": ["lens", "part", "examine"] + piece, "text": "Press Z again to put the magnifying glass away.",
			"icons": ["key:Z"], "target": func() -> Rect2: return _button(g.ui._look_tools, "Glass") if in_hand.call() else Rect2(),
			"done": func() -> bool: return not g.lens_up or g.state != "inspect" or gone.call()},
		{"id": "eye", "allow": ["eye", "lens", "part", "examine"] + piece, "text": inspecting.call("Press V to concentrate. Your experience may help you notice something unusual."),
			"icons": func() -> Array: return ["key:V", "mouse_left"] if in_hand.call() else ["mouse_left"],
			"target": func() -> Rect2:
				if not in_hand.call():
					return pick_up.call()
				return _button(g.ui._look_tools, "Insight") if not g.eye_on else Rect2(),
			"world": func() -> Vector3: return _clue_spot(g, "insight") if in_hand.call() and g.eye_on else Vector3.INF,
			"done": func() -> bool: return m.get("found_insight", false) or (g.item_node != null and _unfound(g, "insight").is_empty()) or gone.call()},
		{"id": "eye_off", "allow": ["eye", "lens", "part", "examine"] + piece, "text": "Press V again to return to your normal view.",
			"icons": ["key:V"], "target": func() -> Rect2: return _button(g.ui._look_tools, "Insight") if in_hand.call() else Rect2(),
			"done": func() -> bool: return not g.eye_on or g.state != "inspect" or gone.call()},
		{"id": "combined", "allow": ["lens", "eye", "part", "examine"] + piece,
			"text": func() -> String:
				if not in_hand.call():
					return "Take a closer look at the music box."
				return "Left-click the highlighted detail to examine it." if g.lens_up and g.eye_on else "Some details require both a trained eye and a closer look. Use Expert Insight and your magnifying glass together.",
			"icons": ["key:V", "key:Z"],
			"world": func() -> Vector3: return _clue_spot(g, "combined") if in_hand.call() and g.lens_up and g.eye_on else Vector3.INF,
			"target": func() -> Rect2: return Rect2() if in_hand.call() else pick_up.call(),
			"done": func() -> bool: return m.get("found_combined", false) or g.item_node == null or _unfound(g, "combined").is_empty() or gone.call()},
		{"id": "tools_off", "allow": ["lens", "eye", "part", "examine"] + piece, "text": "Put both away: Z for the glass, V for Expert Insight.",
			"icons": ["key:Z", "key:V"],
			"done": func() -> bool: return (not g.lens_up and not g.eye_on) or g.state != "inspect" or gone.call()},
		{"id": "notes", "allow": piece, "continue": true, "dim": false, "button": "Got it",
			"text": "Your observations are recorded here. Use them to judge what the piece might be worth. Faults you find can be raised when you negotiate.",
			"when": func() -> bool: return g.state == "inspect",
			"target": func() -> Rect2: return g.ui._inspect.get_global_rect() if g.ui._inspect != null and g.ui._inspect.visible and usable(g.ui._inspect) else Rect2(),
			"done": func() -> bool: return g.state != "inspect" or gone.call()},
		{"id": "offer", "dim": false, "allow": ["offer", "lens", "eye"] + piece, "icons": ["mouse_left"],
			"text": "Make an offer that leaves you room for a profit.",
			"when": func() -> bool: return g.state == "inspect" or g.state == "haggle",
			"target": func() -> Rect2: return _button(g.ui._inspect, "Offer"),
			"done": func() -> bool: return g.state == "haggle" or gone.call()},
		{"id": "negotiate", "dim": false, "allow": ["negotiate", "decline", "inspect", "offer"] + piece,
			"text": "Your estimate isn't a guaranteed price. The asking price is what they hope to receive.",
			"when": func() -> bool: return g.state == "haggle" or gone.call(), "done": gone},
		{"id": "ready", "hold": true, "allow": ["*"], "linger": 4.5, "when": func() -> bool: return g.state == "idle", "text": "You're ready to run the shop."},
	]
	steps.append_array(held)
	return steps

const LESSONS := {
	"soft_brush": "Select the brush and work gently over the dirty surface.",
	"cloth": "Use the cloth to clean and polish the surface.",
	"screwdriver": "Select the screwdriver and work on the highlighted fitting.",
	"tweezers": "Use the tweezers to handle the small replacement part.",
	"rust_brush": "Work carefully over the affected metal.",
	"oiler": "Touch the glowing mark: one drop is enough. Oil costs money each time it's used up.",
}

## What may still be done during a bench lesson: seeing to a caller (the lesson waits, its progress kept), and the moves the lesson itself needs.
const BENCH_OK := ["counter", "monitor", "admit", "refuse", "ask", "confront", "inspect", "putdown", "offer", "negotiate", "decline", "lens", "eye", "examine", "catalogue", "order", "catalogue_close", "hours", "ledger"]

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
			if not m.has("tool"):                            ## the first tool of yours that has work to do here: the cloth if nothing is dirty
				m["tool"] = ""
				for t: String in BenchTools.KINDS:
					if t in g.tools_owned and LESSONS.has(t) and g.work_left(t) > 0.05:
						m["tool"] = t
						break
			var tool: String = m["tool"]
			if tool != "":
				if not g.tool_down and g.tool_kind == tool:
					m["brush"] = true
				var w: float = g.work_left(tool)
				if not m.has("w0"):
					m["w0"] = w
					m["s0"] = g.tool_steps_done(tool)
				elif w <= float(m["w0"]) - minf(0.15, float(m["w0"]) * 0.6) or g.tool_steps_done(tool) > int(m["s0"]):
					m["brushed"] = true
			if not m.has("lamp0"):
				m["lamp0"] = g.bench_lamp
				m["turned0"] = g.turned_bench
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
	var here := func() -> bool: return g.at_bench          ## (a caller to see to: the lesson waits where it was, and its progress is kept)
	var names := {"soft_brush": "soft brush", "cloth": "cloth", "screwdriver": "screwdriver", "tweezers": "tweezers", "rust_brush": "rust brush", "oiler": "oil can"}
	var steps: Array = [
		{"id": "select", "dim": false, "allow": BENCH_OK + ["select", "bench"], "when": here, "text": "Let's find something that could use a little care.", "icons": ["mouse_left"], "target": select,
			"done": func() -> bool: note.call(); return m.get("chose", false) or over.call()},
		{"id": "choose", "dim": false, "allow": BENCH_OK + ["select", "fetch", "bench"], "when": here, "text": "Choose a piece from your shelves to work on.", "icons": ["mouse_left"],
			"target": func() -> Rect2: return eligible.call() if g.browsing != "" else select.call(),
			"done": func() -> bool: note.call(); return m.get("fetched", false) or over.call()},
	]
	var held: Array = [
		["lamp", "A little more light might help.", ["mouse_left"], lamp, func() -> bool: return g.restoring and g.bench_lamp, 0.0, ["lamp"]],   ## (already lit: passed over)
		["brush", "", ["mouse_left"], func() -> Rect2: return g.tool_rect(String(m.get("tool", ""))),
			func() -> bool: return m.get("tool", "x") == "" or (g.restoring and g.work_left(String(m["tool"])) <= 0.03), 0.0, ["tool"]],
		["brushed", "", ["mouse_left"], func() -> Rect2: return Rect2(),
			func() -> bool: return m.get("tool", "x") == "" or (g.restoring and g.work_left(String(m["tool"])) <= 0.03), 0.0, ["tool"]],
		["turned", "Dirt hides on every side. Hold the right mouse button on the piece and drag to turn it, then keep cleaning.", ["mouse_right", "mouse_drag"], func() -> Rect2: return Rect2(),
			func() -> bool: return g.restoring and g.work_left(String(m.get("tool", ""))) <= 0.03, 0.0, ["tool", "turn"]],
		["part", "", ["mouse_right"], func() -> Rect2: return Rect2(), func() -> bool: return g.restoring and g._bench_ready and hinge.call() == "", 0.0, ["part", "tool"]],
		["finished", "Looking after your stock can make it worth considerably more.", [], func() -> Rect2: return Rect2(), func() -> bool: return false, 25.0, ["*"]],
	]
	for h: Array in held:
		var key: String = h[0]
		var words: String = h[1]
		var where: Callable = h[3]
		var cannot: Callable = h[4]
		var tool_name := func() -> String: return String(names.get(m.get("tool", ""), "tool"))
		var s := {"id": key, "dim": false, "icons": h[2], "when": here, "allow": (h[6] if h[6] == ["*"] else BENCH_OK + h[6] + ["select", "fetch", "bench"]),
			"text": func() -> String:
				if not g.restoring:
					return "Choose a piece from your shelves to work on."
				if key == "part":
					return "Right-click the %s to open or close it." % hinge.call()
				if key == "brush":
					return "Pick up the %s." % tool_name.call()
				if key == "brushed":
					return "Hold the left mouse button and gently brush away the dirt." if m.get("tool", "") == "soft_brush" else String(LESSONS.get(m.get("tool", ""), ""))
				return words,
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
		{"id": "combined", "dim": false, "linger": 15.0, "icons": ["key:V", "key:Z", "mouse_left"],
			"allow": ["lens", "eye", "examine", "part", "turn", "putdown", "inspect"],
			"text": "Some details require both a trained eye and a closer look. Use Expert Insight and your magnifying glass together.",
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
		{"id": "tool_use", "dim": false, "allow": BENCH_OK + ["tool", "part", "turn", "lamp", "select", "fetch", "bench"], "when": func() -> bool: return g.at_bench, "text": String(LESSONS[tool]),
			"icons": func() -> Array: return ["mouse_left"] if in_hand.call() else ["mouse_left"],
			"target": func() -> Rect2: return Rect2() if in_hand.call() else button.call(),
			"enter": func() -> void: g.bench_show(),
			"done": func() -> bool:
				return g.tool_steps_done(tool) > steps0 or (work0 > 0.0 and left.call() <= work0 - minf(0.12, work0 * 0.6))},
	]
