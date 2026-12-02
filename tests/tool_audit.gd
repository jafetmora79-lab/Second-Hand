extends SceneTree
## A data audit of the restoration tasks: every task's tool is one the collection has, every tool arrives in exactly one kit, and no
## task asks for a tool that doesn't suit it (a screwdriver only on real screws and terminals, nothing but the hands on caps, corks and
## stoppers, the oiler never fills anything, no tweezers on straps or corks, the revolver stays cosmetic).
## Run: godot --headless -s tests/tool_audit.gd
var fails := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok:
		fails += 1
func run() -> void:
	check(BenchTools.KINDS.size() == 10, "ten primary tools (%d)" % BenchTools.KINDS.size())
	var in_kits := {}
	for k: Dictionary in Craft.KITS:
		for t: String in k["tools"]:
			in_kits[t] = int(in_kits.get(t, 0)) + 1
	for t: String in BenchTools.KINDS:
		check(int(in_kits.get(t, 0)) == 1 and Craft.CARDS.has(t) and FileAccess.file_exists("res://assets/ui/toolcards/%s.png" % t) and FileAccess.file_exists("res://assets/handtools/%s.glb" % t),
			"%s: in exactly one kit, with a model and a first-use card and picture" % t)
	check(Craft.kit("mechanical")["tools"] == ["screwdriver", "oiler", "pliers"] and Craft.kit("advanced")["tools"] == ["rust_brush", "needle_thread", "adhesive"] \
		and Craft.kit("precision")["tools"] == ["tweezers", "case_opener"] and Craft.kit("cleaning")["tools"] == ["soft_brush", "cloth"], "the four kits hold the approved tools")
	check(Craft.kit("cleaning")["price"] == 45 and Craft.kit("mechanical")["price"] == 85 and Craft.kit("advanced")["price"] == 150 and Craft.kit("precision")["price"] == 250, "prices unchanged")
	var screw_ok := ["click", "new_cord", "pin_out", "pin_in"]                          ## real screws and terminal screws
	var hand_only := ["cap", "cap_on", "cap_off", "uncork", "felt", "stopper", "plug", "refit", "fill", "old_cord", "strap_off", "strap_on", "cyl_off", "cyl_on"]
	var steps: Array = []
	for kind: String in Mechanism.STEPS.keys():
		steps.append_array((Mechanism.STEPS[kind] as Array).map(func(s: Dictionary) -> Array: return [kind, s]))
	for list: Array in [Mechanism.CAR_FIRST, Mechanism.CAR_BROKEN, Mechanism.CAR_SOUND, Mechanism.CAR_LAST]:
		steps.append_array(list.map(func(s: Dictionary) -> Array: return ["toy_car", s]))
	for list: Array in [Mechanism.CAM_FIRST, Mechanism.CAM_HOLED, Mechanism.CAM_SOUND, Mechanism.CAM_LAST]:
		steps.append_array(list.map(func(s: Dictionary) -> Array: return ["camera", s]))
	for list: Array in [Mechanism.GLOBE_FIRST, Mechanism.GLOBE_LEAK, Mechanism.GLOBE_FULL, Mechanism.GLOBE_LAST]:
		steps.append_array(list.map(func(s: Dictionary) -> Array: return ["snow_globe", s]))
	for id: String in FrontierBench.TASKS.keys():
		var t: Dictionary = (FrontierBench.TASKS[id] as Dictionary).duplicate()
		t["id"] = id
		steps.append(["frontier", t])
	var bad := 0
	for pair: Array in steps:
		var s: Dictionary = pair[1]
		if not s.has("tool"):
			continue
		var tool := String(s["tool"])
		var id := String(s["id"])
		var why := ""
		if tool != "" and not tool in BenchTools.KINDS:
			why = "unknown tool"
		elif tool == "screwdriver" and not id in screw_ok:
			why = "a screwdriver on something that is not a screw"
		elif tool == "" and not (id in hand_only or String(s["kind"]) == "tool" and id in ["cap", "cap_on", "cap_off"]):
			why = "a task done by hand that isn't a hand task"
		elif id in hand_only and tool != "":
			why = "a cap, cork, stopper, felt, strap or cord taken with a tool"
		elif tool == "oiler" and id in ["fill", "plug"]:
			why = "the oiler used to fill"
		elif tool == "tweezers" and id in ["strap_off", "strap_on", "uncork", "stitch", "felt", "stopper"]:
			why = "tweezers on something large"
		elif pair[0] == "revolver" and tool != "" and tool not in ["soft_brush", "cloth", "oiler"]:
			why = "a revolver repair"
		if why != "":
			bad += 1
			print("  ", pair[0], id, tool, why)
	check(bad == 0, "every task's tool suits it (%d tasks audited)" % steps.size())
	var phone_ids: Array = (Mechanism.STEPS["candlestick_phone"] as Array).map(func(s: Dictionary) -> String: return s["id"])
	check(not "carbon" in phone_ids and not "mouth_off" in phone_ids, "the telephone's carbon task and mouthpiece access are gone")
	check(FrontierBench.TASKS["stitch"]["tool"] == "needle_thread" and FrontierBench.TASKS["stone"]["tool"] == "tweezers" and FrontierBench.TASKS["pin_off"]["tool"] == "pliers" \
		and FrontierBench.TASKS["straighten"]["tool"] == "pliers", "stitching is needle and thread, stones tweezers, pins and bends pliers")
	check(Mechanism.STEPS["pocket_watch"][0]["tool"] == "case_opener" and Mechanism.CAM_HOLED[0]["tool"] == "adhesive" and Mechanism.GLOBE_LAST[0]["tool"] == "adhesive", "the watch back needs the opening tool; patches and felt are glued")
	print("RESULT: tool_audit, %d failures" % fails)
	quit(1 if fails > 0 else 0)
