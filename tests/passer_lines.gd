extends SceneTree
## The five ordinary callers: their approved lines are said in their own moments, returning lines only when earned, the "needs work"
## line only with damage found; and each speaks in a voice of their own. Also writes docs/OBSERVATIONS_TODO.md (run with INVENTORY=1):
## the details that have no internal observation of their own yet. Run: godot --headless -s tests/passer_lines.gd
var fails := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL: ", what)
func texts(npc: String, cat: String, rec: Dictionary, ctx: Dictionary, n: int = 40) -> Array:
	var out := {}
	for k in n:
		var c := ctx.duplicate()
		c["turn"] = k
		var e := DialogueManager.pick(npc, cat, rec.duplicate(true), c, false)
		if not e.is_empty():
			out[String(e["say"])] = String(e["id"])
	return out.keys()
func run() -> void:
	check(DialogueManager.validate().is_empty(), "the dialogue data is sound: %s" % str(DialogueManager.validate()))
	for npc: String in People.PASSERS:
		for cat: String in ["greet", "ask", "counter", "final", "accept", "leave", "decline", "fake", "aside"]:
			var rec := {}
			NpcMemory.merge(rec)
			var said := texts(npc, cat, rec, {"seed": 3, "day": 2, "price": 40, "item_name": "Canteen", "found": []})
			check(not said.is_empty(), "%s has something to say for %s" % [npc, cat])
			for s: String in said:
				check(not "{" in s, "%s %s: no placeholder left (%s)" % [npc, cat, s])
				check(cat != "greet" or not ("last time" in s.to_lower() or "hello again" in s.to_lower()), "%s: a first visit claims no history (%s)" % [npc, s])
		# returning: only after a visit that ended that way
		for pair: Array in [["bought", "return.1"], ["walked", "return.2"]]:
			var rec := {}
			NpcMemory.merge(rec)
			rec["visits"] = 2
			rec["prev_tx"] = pair[0]
			var e := DialogueManager.pick(npc, "greet", rec, {"seed": 3, "day": 5, "found": []}, true)
			check(String(e.get("id", "")) == "%s.%s" % [npc, pair[1]], "%s after '%s' greets with %s (%s)" % [npc, pair[0], pair[1], e.get("id", "")])
			var again := DialogueManager.pick(npc, "greet", rec, {"seed": 3, "day": 6, "found": []}, false)
			check(String(again.get("id", "")) != String(e.get("id", "")), "%s doesn't say it every visit" % npc)
		var all := DialogueManager.lines_of(npc, "greet").filter(func(x: Dictionary) -> bool: return String(x["id"]).ends_with("return.3"))
		check(all.size() == 1 and all[0]["when"].has("happened"), "%s: the bigger-shop line waits for a bigger shop" % npc)
		check(Sound.SPEECH.has(npc), "%s has a voice" % npc)
	var plain := texts("craftswoman", "counter", {}, {"seed": 3, "day": 2, "price": 40, "found": []})
	check(not plain.any(func(s: String) -> bool: return "needs work" in s), "no talk of work needed while no damage is known")
	var worn := texts("craftswoman", "counter", {}, {"seed": 3, "day": 2, "price": 40, "found": ["damage"]})
	check(worn.any(func(s: String) -> bool: return "needs work" in s), "with damage found, she may say it needs work")
	if OS.get_environment("INVENTORY") != "":
		var rng := RandomNumberGenerator.new()
		var rows := {}
		for kind: String in Items.KINDS:
			for i in 300:
				var it: Dictionary = Items.make(kind, rng, 0.5)
				for c: Dictionary in it["clues"]:
					if Expert.observed(kind, c) == "":
						rows["| %s | %s | %s |" % [kind, c["id"], String(c.get("text", "")).replace("|", "/")]] = true
		var keys := rows.keys()
		keys.sort()
		var f := FileAccess.open("res://docs/OBSERVATIONS_TODO.md", FileAccess.WRITE)
		f.store_string("# Details still without an internal observation\n\nFor the owner to write. Until then the game shows the note's own words as the subtitle.\n\n| Antique | Detail | Shown for now |\n|---|---|---|\n" + "\n".join(keys) + "\n")
		print("inventory: %d details" % keys.size())
	print("RESULT: passer_lines, %d failures" % fails)
	quit(1 if fails > 0 else 0)
