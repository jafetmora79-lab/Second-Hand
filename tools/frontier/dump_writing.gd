extends SceneTree
## What tools/frontier/writing_review.py lays out: every variant as the game builds it. Needs docs/frontier/integration.patch.
func _initialize() -> void:
	var out := {"kinds": {}, "items": []}
	for k: String in FrontierItems.KINDS:
		out["kinds"][k] = FrontierText.family(k, "name")
	for id: String in FrontierItems.ITEMS:
		var d: Dictionary = FrontierItems.ITEMS[id]
		var it := FrontierItems.make_exact(id, ["*"], ["*"], true)
		var clues: Array = []
		for c: Dictionary in it["clues"]:
			clues.append({"id": c["id"], "from": c["from"], "spot": [c["spot"].x, c["spot"].y], "text": c["text"], "fake": c.get("fake", false),
				"damage": c.get("damage", false), "mult": c.get("mult", 1.0), "after": FrontierText.fault(String(c["fault"]), "after_repair") if c.has("fault") else "",
				"noticed": c.get("noticed", ""), "insight": c.get("insight", "")})
		var steps: Array = Mechanism.steps_of(it).map(func(s: Dictionary) -> Dictionary: return {"id": s["id"], "text": s["text"], "tool": s.get("tool", ""), "kit": s.get("kit", "")})
		out["items"].append({"id": id, "kind": d["kind"], "name": FrontierText.item(id, "name"), "desc": FrontierText.item(id, "description"), "year": d["year"], "maker": FrontierText.item(id, "maker"), "authentic": d["authentic"],
			"rarity": d["rarity"], "base": it["base"], "clues": clues, "steps": steps})
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/shots"))
	var f := FileAccess.open("res://tools/shots/frontier_dump.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	quit()
