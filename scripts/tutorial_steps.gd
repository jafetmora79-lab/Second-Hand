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

static func tour(g: Node3D) -> Array:
	var mat := func() -> Vector3: return Shop.MAT + Vector3(0, 0.05, 0)
	var monitor := func() -> Vector3: return g.monitor_screen
	var bench := func() -> Vector3: return Shop.WORK_SPOT
	var looking := func(p: Vector3, within: float) -> bool: return (-g.cam.global_transform.basis.z).angle_to((p - g.cam.global_position).normalized()) < within
	var angle_start := [0.0]
	var found_start := [0]
	var lid_start := [{}]
	var lids := func() -> Dictionary:
		var out := {}
		var lv: Living = g._living()
		if lv != null:
			for p: Dictionary in lv.parts:
				if p["type"] == "hinge":
					out[p["name"]] = float(p["target"])
		return out
	var gone := func() -> bool: return g.state == "idle" and (g.visitor.is_empty() or not g.visitor.get("tutorial", false) or g.visitor.get("leaving", false))
	var amos := func() -> bool: return g.visitor.get("tutorial", false) and not g.visitor.get("leaving", false)
	var steps: Array = [
		{"id": "look_mat", "hold": true, "allow": NOTHING, "text": "Move your mouse down to look at your appraisal table.",
			"icons": ["mouse", "arrow_down"], "world": mat, "when": func() -> bool: return g.state == "idle",
			"done": func() -> bool: return g.station() == g.Station.COUNTER and looking.call(mat.call(), 0.33)},
		{"id": "mat", "hold": true, "allow": NOTHING, "continue": true, "world": mat,
			"text": "This is where you'll examine the antiques people bring into your shop."},
		{"id": "mat2", "hold": true, "allow": NOTHING, "continue": true, "world": mat,
			"text": "Look carefully before making an offer. An old object isn't necessarily a valuable one."},
		{"id": "look_monitor", "hold": true, "allow": NOTHING, "text": "Now look to your left. That's your porch monitor.",
			"icons": ["arrow_left", "mouse"], "world": monitor, "done": func() -> bool: return g.at_monitor},
		{"id": "leave_monitor", "hold": true, "allow": NOTHING,
			"text": "Use the porch monitor to see who's waiting outside. It fills your view while you look at it. Look away to leave it.",
			"icons": ["mouse", "arrow_right"], "done": func() -> bool: return not g.at_monitor},
		{"id": "to_bench", "hold": true, "allow": ["bench"], "text": "Let's take a look at your workbench.", "icons": ["key:E"],
			"target": func() -> Rect2: return g.ui._bench_prompt.get_global_rect() if g.ui._bench_prompt.is_visible_in_tree() else Rect2(),
			"world": bench, "done": func() -> bool: return g.station() == g.Station.BENCH},
		{"id": "bench", "hold": true, "allow": NOTHING, "continue": true, "text": "Damaged antiques can often be restored and sold for a better price."},
		{"id": "bench2", "hold": true, "allow": NOTHING, "continue": true, "text": "You'll need the right equipment before you can begin."},
		{"id": "open_catalogue", "hold": true, "allow": ["catalogue"], "text": "Open your equipment catalogue.", "icons": ["mouse_left"],
			"target": func() -> Rect2: return _button(g.ui._actions, "Equipment Catalogue"),
			"done": func() -> bool: return g.ui._supplies != null},
		{"id": "kit", "narrow": true, "hold": true, "allow": NOTHING, "continue": true, "dim": false,
			"text": "Start with the Basic Cleaning Kit. More specialized equipment will become useful as your business grows.",
			"target": func() -> Rect2: return _row(g, "Kit_cleaning")},
		{"id": "cost", "narrow": true, "hold": true, "allow": NOTHING, "continue": true, "dim": false,
			"text": "Equipment costs money and takes time to arrive. Keep enough cash aside for your rent.",
			"target": func() -> Rect2: return _row(g, "Kit_cleaning")},
		{"id": "order", "narrow": true, "hold": true, "allow": ["order"], "continue": true, "button": "Decide later", "dim": false,
			"text": "Order it now with its button, or decide later: it's your money. Deliveries arrive as a parcel on your workbench.",
			"target": func() -> Rect2: return _row(g, "Kit_cleaning"),
			"done": func() -> bool: return not g.craft.order_of("cleaning").is_empty() or "cleaning" in g.craft.delivered or g.ui._supplies == null,
			"leave": func() -> void: g.ui.close_supplies()},
		{"id": "back", "hold": true, "allow": ["counter"], "text": "That's everything you need to get started. Head back to the counter.",
			"icons": ["key:Q"], "target": func() -> Rect2: return _button(g.ui._actions, "Back to the counter"),
			"world": func() -> Vector3: return Shop.MAT, "done": func() -> bool: return g.station() == g.Station.COUNTER,
			"leave": func() -> void: g.call_first_customer()},
		{"id": "door", "text": "Someone's at the door. Check the porch monitor.", "icons": ["key:C"], "allow": NOTHING, "world": monitor,
			"when": func() -> bool: return g.state != "idle" and g.state != "walking",
			"done": func() -> bool: return g.state == "at_door" and g.door_engaged, "skip_if": func() -> bool: return g.state in ["talk", "inspect", "haggle"]},
		{"id": "admit", "allow": ["admit"], "icons": ["mouse_left"],
			"text": "You decide who comes into your shop. Turn someone away and they'll leave: you may miss a good opportunity, but not every visitor can be trusted. Let this customer inside.",
			"when": func() -> bool: return g.ui.actions_owner == "door" or g.state in ["walking", "talk"],
			"target": func() -> Rect2: return _button(g.ui._actions, "Let them in"),
			"done": func() -> bool: return g.state in ["walking", "talk"]},
		{"id": "arrive", "allow": NOTHING, "text": "", "done": func() -> bool: return g.state == "talk"},
		{"id": "ask", "allow": ["ask"], "icons": ["mouse_left", "key:Space"],
			"text": "Ask questions about the antique. Its history may help you understand what you're buying. (Space turns the page.)",
			"target": func() -> Rect2: return _button(g.ui._choices, "Ask_item") if g.ui._choices.visible else Rect2(),
			"done": func() -> bool: return "item" in (g.visitor.get("asked_slots", []) as Array) or (not g.ui.speaking() and not g.can_talk()),
			"skip_if": func() -> bool: return not g.talk_choices().any(func(e: Dictionary) -> bool: return e["slot"] == "item")},
		{"id": "inspect", "allow": ["inspect", "ask"], "text": "Take a closer look before deciding what it's worth.", "icons": ["mouse_left"],
			"target": func() -> Rect2: return _button(g.ui._actions, "Take a closer look"), "done": func() -> bool: return g.state == "inspect"},
		{"id": "turn", "allow": NOTHING, "text": "Hold and drag the left mouse button to turn the antique.", "icons": ["mouse_drag"],
			"enter": func() -> void: angle_start[0] = g.want_q, "done": func() -> bool: return g.want_q.angle_to(angle_start[0]) > 0.9},
		{"id": "part", "allow": NOTHING, "text": "Right-click an interactive part to examine or operate it. Try the lid.", "icons": ["mouse_right", "key:E"],
			"enter": func() -> void: lid_start[0] = lids.call(),
			"done": func() -> bool: return lids.call() != lid_start[0] or (lids.call() as Dictionary).values().any(func(a: Variant) -> bool: return absf(float(a)) > 0.1), "skip_if": func() -> bool: return (lids.call() as Dictionary).is_empty()},
		{"id": "works", "allow": NOTHING, "text": "Some antiques have moving parts. Check whether they work before making an offer. Right-click the key to wind it.",
			"icons": ["mouse_right"],
			"done": func() -> bool: return g._living() != null and (g._living().winding > 0.0 or g._living().running > 0.0),
			"skip_if": func() -> bool: return g._living() == null or not g._living().has_key()},
		{"id": "lens", "allow": ["lens"], "text": "Use your magnifying glass to examine markings, materials and small details.", "icons": ["key:Z"],
			"target": func() -> Rect2: return _button(g.ui._inspect, "Glass"), "dim": false, "done": func() -> bool: return g.lens_up or not (g.item.get("found", []) as Array).is_empty()},
		{"id": "detail", "allow": ["lens"], "text": "Rest the glass on a detail until it is read. Turn the piece: makers often mark the underside.",
			"icons": ["mouse_drag"], "enter": func() -> void: found_start[0] = (g.item.get("found", []) as Array).size(),
			"done": func() -> bool: return not (g.item.get("found", []) as Array).is_empty() or not g.item.get("clues", []).any(func(c: Dictionary) -> bool: return not c.has("story") and not c.get("ear_only", false) and not c["id"] in g.item["found"]),
			"skip_if": func() -> bool: return not g.item.get("clues", []).any(func(c: Dictionary) -> bool: return not c.has("story") and not c.get("ear_only", false) and not c["id"] in g.item["found"])},
		{"id": "insight", "allow": ["eye", "lens"], "text": "Your years of experience can help you notice details that others overlook.", "icons": ["key:V"],
			"target": func() -> Rect2: return _button(g.ui._inspect, "Insight"), "dim": false, "done": func() -> bool: return g.eye_on},
		{"id": "insight2", "allow": ["eye", "lens"], "continue": true,
			"text": "Expert Insight offers observations, not answers. You'll still need to decide what those details mean."},
		{"id": "appraise", "allow": ["offer", "putdown", "lens", "eye", "inspect"],
			"text": "Consider the antique's condition, authenticity and potential resale value before making an offer.", "icons": ["mouse_left"],
			"target": func() -> Rect2: return _button(g.ui._inspect, "Offer") if g.state == "inspect" else _button(g.ui._actions, "Make an offer"),
			"dim": false, "done": func() -> bool: return g.state == "haggle"},
		{"id": "price", "continue": true, "text": "Buying too high leaves little room for profit. Offering too little may send the customer away."},
		{"id": "deal", "text": "", "done": gone},
		{"id": "ready", "continue": true, "when": gone, "text": "You're ready to open for business."},
		{"id": "ready2", "continue": true, "button": "Open for business",
			"text": "Buy carefully, restore what you can, and keep enough money aside for rent."},
	]
	## whatever happens to the first caller, the tour can't be left waiting for them
	for s: Dictionary in steps:
		if s["id"] in ["ask", "inspect", "turn", "part", "works", "lens", "detail", "insight", "insight2", "appraise", "price"]:
			var own: Callable = s.get("skip_if", func() -> bool: return false)
			s["skip_if"] = func() -> bool: return not amos.call() or own.call()
			if s.has("done"):
				var done: Callable = s["done"]
				s["done"] = func() -> bool: return not amos.call() or done.call()
			else:
				s["done"] = func() -> bool: return not amos.call()
			if s["id"] in ["ask", "inspect", "appraise", "price"]:
				continue
			## put the piece down in the middle of inspecting and the step waits until you pick it up again
			s["when"] = func() -> bool: return g.state == "inspect" or not amos.call()
			s["allow"] = (s["allow"] as Array) + ["inspect", "putdown"]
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

## The lesson for `tool` on the piece now on the bench.
static func tool_lesson(g: Node3D, tool: String) -> Array:
	var start := [0.0, 0]
	var left := func() -> float: return g.work_left(tool)
	var button := func() -> Rect2: return _button(g.ui._tools, "%d " % (BenchTools.KINDS.find(tool) + 1))
	var words: Array = LESSONS[tool]
	var in_hand := func() -> bool: return g.restoring and not g.tool_down and g.tool_kind == tool and g.bench_tools.in_hand()
	return [
		{"id": "tool_pick", "text": "%s Select the %s." % [words[0], String(BenchTools.INFO[tool]["name"]).to_lower()],
			"icons": ["mouse_left", "key:%d" % (BenchTools.KINDS.find(tool) + 1)], "target": button, "dim": false, "done": in_hand,
			"skip_if": in_hand},
		{"id": "tool_use", "text": String(words[1]), "icons": ["mouse_left"],
			"enter": func() -> void:
				start[0] = left.call()
				start[1] = g.tool_steps_done(tool)
				g.bench_show(),
			"done": func() -> bool:
				return g.tool_steps_done(tool) > int(start[1]) or (float(start[0]) > 0.0 and left.call() <= float(start[0]) - minf(0.12, float(start[0]) * 0.6))},
		{"id": "tool_done", "continue": true, "button": "Carry on",
			"text": ("The surface is coming up clean. The bar at the top shows how much is left." if tool in ["soft_brush", "cloth", "rust_brush"]
				else "That step is done. The note below the piece says what comes next.")},
	]
