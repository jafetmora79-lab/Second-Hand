extends RefCounted
class_name TutorialSteps
## What is taught, step by step (scripts/tutorial.gd shows it): the first morning's tour of the shop and Old Amos's visit, and a short
## lesson for each workbench tool the first time there is work for it.

const NOTHING := []                      ## a step that only wants looking or reading

## A button on screen by its words (or "" ) among the children of `box`.
static func _button(box: Node, begins: String) -> Rect2:
	if box == null or not is_instance_valid(box):
		return Rect2()
	for c in box.find_children("*", "Button", true, false):
		var b := c as Button
		if not b.is_queued_for_deletion() and b.is_visible_in_tree() and (b.text.begins_with(begins) or String(b.name) == begins):
			return b.get_global_rect()
	return Rect2()

static func _row(g: Node3D, name_: String) -> Rect2:
	var page: Control = g.ui._supplies
	if page == null or not is_instance_valid(page):
		return Rect2()
	var found := page.find_children(name_, "Control", true, false)
	return (found[0] as Control).get_global_rect() if not found.is_empty() else Rect2()

## What the player has done during the tour, written into `m` as it happens, whatever step is showing (so nothing done early is
## asked for again). Looked at every frame while the tour runs; the marks are only ever added.
static func observe(g: Node3D, m: Dictionary) -> void:
	var amos: bool = bool(g.visitor.get("tutorial", false))
	var counter: bool = g.station() == g.Station.COUNTER and g.state in g.VIEW_STATES
	var mat: Vector3 = Shop.MAT + Vector3(0, 0.05, 0)
	if counter and (-g.cam.global_transform.basis.z).angle_to((mat - g.cam.global_position).normalized()) < 0.33:
		m["table"] = true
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
			if g.eye_on:
				m["eye"] = true
			if not (g.item.get("found", []) as Array).is_empty():
				m["found"] = true
	if m.get("admitted", false) and (g.state == "idle" or not amos):
		m["done_amos"] = true                                        ## gone, however it ended (sold, bought or walked out)

## The first morning. "done" reads the marks, so a step already satisfied is passed over; no step waits on anything that can no longer
## happen, and each says how to get back if you have wandered off.
static func tour(g: Node3D) -> Array:
	var m: Dictionary = g.marks
	var mat := func() -> Vector3: return Shop.MAT + Vector3(0, 0.05, 0)
	var monitor := func() -> Vector3: return g.monitor_screen
	var bench := func() -> Vector3: return Shop.WORK_SPOT
	var had := func(key: String) -> Callable: return func() -> bool: return m.get(key, false)
	var gone := func() -> bool: return m.get("done_amos", false)
	var at_counter := func() -> bool: return g.station() == g.Station.COUNTER
	var steps: Array = [
		{"id": "look", "hold": true, "text": "Drag the view downward with the left button to look at your appraisal table.",
			"icons": ["mouse_drag", "arrow_down"], "world": mat, "when": func() -> bool: return g.state == "idle", "done": had.call("table")},
		{"id": "mat", "hold": true, "continue": true, "world": mat,
			"text": "This is where you'll examine the antiques people bring in. An old object isn't necessarily a valuable one."},
		{"id": "monitor", "hold": true,
			"text": func() -> String: return "Go back to the counter (Q): your porch monitor is to its left." if g.at_bench \
				else "Your porch monitor, to the left, shows who is outside. Drag the view to it or press C.",
			"icons": ["mouse_drag", "key:C"], "world": monitor, "done": had.call("monitor")},
		{"id": "to_bench", "hold": true, "icons": ["key:E"],
			"text": func() -> String: return "Let's take a look at your workbench. (Q comes back to the counter.)",
			"target": func() -> Rect2: return g.ui._bench_prompt.get_global_rect() if g.ui._bench_prompt != null and g.ui._bench_prompt.is_visible_in_tree() else Rect2(),
			"dim": false, "world": bench, "done": had.call("bench")},
		{"id": "catalogue", "hold": true,
			"text": func() -> String: return "Restored antiques sell for more, once you have the equipment. Open your equipment catalogue." \
				if g.station() == g.Station.BENCH else "Go back to the workbench (E) and open your equipment catalogue.",
			"icons": ["mouse_left"], "dim": false, "target": func() -> Rect2: return _button(g.ui._actions, "Equipment Catalogue"),
			"done": had.call("catalogue")},
		{"id": "order", "hold": true, "narrow": true, "continue": true, "button": "Got it", "dim": false,
			"text": "Start with the Basic Cleaning Kit. It costs money and arrives later as a parcel on your workbench, so keep enough for rent. Ordering is your choice.",
			"target": func() -> Rect2: return _row(g, "Kit_cleaning"),
			"done": func() -> bool: return m.get("ordered", false) or (m.get("catalogue", false) and g.ui._supplies == null)},
		{"id": "back", "hold": true, "icons": ["key:Q"],
			"text": func() -> String: return "Close the catalogue, then head back to the counter (Q)." if g.ui._supplies != null \
				else "That's all you need to get started. Head back to the counter (Q).",
			"target": func() -> Rect2: return _button(g.ui._actions, "Back to the counter"), "dim": false,
			"world": func() -> Vector3: return Shop.MAT,
			"done": func() -> bool: return at_counter.call() and g.ui._supplies == null},
		{"id": "door", "icons": ["key:C"], "world": monitor, "enter": func() -> void: g.call_first_customer(),
			"text": "Someone's at the door. Check the porch monitor (C).",
			"when": func() -> bool: return g.state == "at_door",   ## (not while they are still on the path)
			"done": func() -> bool: return g.door_engaged or m.get("admitted", false) or gone.call()},
		{"id": "admit", "icons": ["mouse_left"], "dim": false,
			"text": func() -> String: return "You decide who comes in. Turning someone away can lose you a good deal, but not every visitor can be trusted. Let this one in." \
				if g.ui.actions_owner == "door" else "Look at the porch monitor again (C) to answer the door.",
			"target": func() -> Rect2: return _button(g.ui._actions, "Let them in"),
			"done": func() -> bool: return m.get("admitted", false) or gone.call()},
		{"id": "arrive", "text": "", "done": func() -> bool: return g.state in ["talk", "inspect", "haggle"] or gone.call()},
		{"id": "ask", "icons": ["mouse_left", "key:Space"], "dim": false,
			"text": "Ask about the antique: its history may help you judge it. (Space turns the page.)",
			"target": func() -> Rect2: return _button(g.ui._choices, "Ask_item") if g.ui._choices.visible else Rect2(),
			"done": func() -> bool: return m.get("asked", false) or m.get("inspected", false) or m.get("offered", false) or gone.call() \
				or (g.state == "talk" and not g.ui.speaking() and not g.talk_choices().any(func(e: Dictionary) -> bool: return e["slot"] == "item"))},
		{"id": "inspect", "icons": ["mouse_left"], "dim": false, "text": "Take a closer look before deciding what it's worth.",
			"target": func() -> Rect2: return _button(g.ui._actions, "Take a closer look"),
			"done": func() -> bool: return m.get("inspected", false) or m.get("offered", false) or gone.call()},
	]
	## the lessons with the piece in hand: passed over if already done (or if it can't be), and if you put it down they say how to go on
	var held: Array = [
		["turn", "turned", "Hold the left button and drag to turn the antique.", ["mouse_drag"], func() -> bool: return false, ""],
		["part", "lid", "Right-click a moving part to operate it. Try the lid.", ["mouse_right", "key:E"],
			func() -> bool: return g._living() != null and not (g._living().parts as Array).any(func(p: Dictionary) -> bool: return p["type"] == "hinge"), ""],
		["works", "wound", "Check that it works before making an offer: right-click the key to wind it.", ["mouse_right"],
			func() -> bool: return g._living() != null and not g._living().has_key(), "Later"],
		["lens", "lens", "Raise your magnifying glass to examine markings, materials and small details.", ["key:Z"], func() -> bool: return false, ""],
		["detail", "found", "Rest the glass on a detail until it is read. Makers often mark the underside.", ["mouse_drag"],
			func() -> bool: return not g.item.get("clues", []).any(func(c: Dictionary) -> bool: return not c.has("story") and not c.get("ear_only", false)), "Move on"],
		["eye", "eye", "Press V for Expert Insight. It offers observations, not answers: you decide what they mean.", ["key:V"], func() -> bool: return false, ""],
	]
	for h: Array in held:
		var key: String = h[1]
		var words: String = h[2]
		var cannot: Callable = h[4]
		var buttons := {"lens": "Glass", "eye": "Insight"}
		var s := {"id": h[0], "dim": false,
			"text": func() -> String: return words if g.state == "inspect" else "Pick the antique up again to carry on: Take a closer look.",
			"icons": h[3],
			"target": func() -> Rect2:
				if g.state != "inspect":
					return _button(g.ui._actions, "Take a closer look")
				return _button(g.ui._inspect, buttons[key]) if buttons.has(key) else Rect2(),
			"done": func() -> bool: return m.get(key, false) or m.get("offered", false) or gone.call() or (g.item_node != null and cannot.call())}
		if String(h[5]) != "":
			s["continue"] = true
			s["button"] = h[5]
		steps.append(s)
	steps.append_array([
		{"id": "appraise", "icons": ["mouse_left"], "dim": false,
			"text": "Weigh its condition, authenticity and resale value, then make your offer. Too high leaves little profit; too low may send them away.",
			"target": func() -> Rect2: return _button(g.ui._inspect, "Offer") if g.state == "inspect" else _button(g.ui._actions, "Make an offer"),
			"done": func() -> bool: return m.get("offered", false) or gone.call()},
		{"id": "deal", "text": "", "done": gone},
		{"id": "ready", "hold": true, "continue": true, "button": "Open for business",      ## nobody else rings until you say
			"text": "You're ready to open for business. Buy carefully, restore what you can, and keep enough money aside for rent."},
	])
	return steps

const LESSONS := {
	"soft_brush": ["This brush removes loose dirt without damaging the original finish.",
		"Hold the left mouse button over the dirty area and move it gently across the surface."],
	"cloth": ["A little polishing can bring out the original finish.",
		"Work the cloth across the marked area. There's no need to remove every sign of age."],
	"screwdriver": ["Some damaged fittings need to be removed before they can be repaired or replaced.",
		"Select the screwdriver and use it on the highlighted fitting."],
	"tweezers": ["Small components require a steady hand.", "Use the tweezers to position the replacement part carefully."],
	"rust_brush": ["Surface corrosion can hide important details.",
		"Work the brush across the corrosion until the original surface becomes visible."],
	"oiler": ["Touch the glowing mark: one drop is enough.", "Oil costs money each time it's used up."],
}

## The lesson for `tool` on the piece now on the bench. What was there to do is noted as it begins, so work done at any moment counts.
static func tool_lesson(g: Node3D, tool: String) -> Array:
	var left := func() -> float: return g.work_left(tool)
	var work0: float = left.call()
	var steps0: int = g.tool_steps_done(tool)
	var button := func() -> Rect2: return _button(g.ui._tools, "%d " % (BenchTools.KINDS.find(tool) + 1))
	var words: Array = LESSONS[tool]
	var named := String(BenchTools.INFO[tool]["name"]).to_lower()
	var in_hand := func() -> bool: return g.restoring and not g.tool_down and g.tool_kind == tool
	var worked := func() -> bool:
		return g.tool_steps_done(tool) > steps0 or (work0 > 0.0 and left.call() <= work0 - minf(0.12, work0 * 0.6))
	return [
		{"id": "tool_pick", "text": "%s Select the %s." % [words[0], named],
			"icons": ["mouse_left", "key:%d" % (BenchTools.KINDS.find(tool) + 1)], "target": button, "dim": false,
			"done": func() -> bool: return in_hand.call() or worked.call()},
		{"id": "tool_use", "dim": false, "continue": true, "button": "Got it",
			"text": func() -> String: return String(words[1]) if in_hand.call() else "Pick up the %s again to carry on." % named,
			"target": func() -> Rect2: return Rect2() if in_hand.call() else button.call(),
			"icons": ["mouse_left"], "enter": func() -> void: g.bench_show(),
			"done": worked},
	]
