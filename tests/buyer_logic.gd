extends SceneTree
## Every buyer and every kind: what they asked for is on the list, first, copies too; the choice stays yours.
var g: Node3D
var fails := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL ", what)
func piece(k: String, fake := false) -> Dictionary:
	var info: Dictionary = Items.kind_info(k)
	return {"item": {"kind": k, "cat": info["cat"], "name": info["name"], "fake": fake}, "paid": 10, "node": null}
func run() -> void:
	g = load("res://scripts/main.gd").new()
	g.title_menu = false
	g.seed_override = 5
	root.add_child(g)
	await process_frame
	var kinds: Array = Secrets.TABLE.keys()
	var all: Array = kinds.map(func(k: String) -> Dictionary: return piece(k))
	for id: String in People.BUYERS:
		for k: String in kinds:
			g._rec(id)["active_requests"] = []
			g.stock = all.duplicate()
			var plain: Array = g._buyer_choices(id)
			check(plain.all(func(st: Dictionary) -> bool: return st["item"]["cat"] in g.wants(id)), "%s: only their own kinds with no request" % id)
			g._add_request(id, {"kind": k, "bonus": 0.3, "days": 10})
			var list: Array = g._buyer_choices(id)
			check(list[0]["item"]["kind"] == k, "%s asked for %s: it is first" % [id, k])
			check(list.size() == plain.size() + (0 if Items.kind_info(k)["cat"] in g.wants(id) else 1), "%s %s: the rest still offered" % [id, k])
			check(g._asked_line(id, list).contains(String(Items.kind_info(k)["name"]).to_lower()), "%s names the %s" % [id, k])
			var copy := piece(k, true)
			g.stock = [copy]
			check(g._buyer_choices(id) == [copy] and g._request_for(id, copy["item"]).is_empty(), "%s %s: a copy is listed, no bonus" % [id, k])
	for id: String in People.BUYER_POOL:
		for other: String in People.BUYER_POOL:
			g._rec(other)["active_requests"] = []
		g._add_request(id, {"kind": "toy_car", "bonus": 0.3, "days": 10})
		g.stock = [piece("toy_car")]
		g._last_buyer = ""
		g._called_for = ""
		check(g._day_buyers([])[0] == id, "%s comes for the car you have" % id)
		g._day_buyers([])
		check(g._called_for == "", "%s is not pulled in two days running" % id)
	for k: String in kinds:
		check(Secrets.TABLE[k][3] in People.BUYER_POOL, "%s's buyer really calls" % k)
	print("buyer_logic fails: ", fails)
	quit(1 if fails else 0)
