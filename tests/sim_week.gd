extends SceneTree
## Plays the winter headless, fast-forwarded, with two bot players, over several seeds (21 days by default: three weekly rents and the
## town's verdict; --days=30 or 60 carries on past it, as a player can):
##  - cautious: finds every clue, offers low, argues with what it found, keeps out the masked man, anyone who robbed the shop, and
##    anyone whose copies outnumber their good pieces, hits the alarm;
##  - average: finds about half the clues, offers the middle of the estimate, chats now and then, lets everyone in, hands over the cash.
## After every day it checks the books: money = start + earned - spent - rent paid, every shelf piece is a live node on a shelf,
## nothing is left on the mat. At the end it checks the dialogue: nobody ever lost for words (no fallback lines), no line said twice
## in a row to the same person, and it reports how far each caller's story got.
## Prints one line per day and a summary per run; exits non-zero if any check fails.
## Run: godot --headless -s tests/sim_week.gd [-- --seeds=1,2,3 --policies=cautious,average --days=21 --quiet]

const SPEED := 40.0
var fails := 0
var days := 21
var quiet := false

func _initialize() -> void:
	call_deferred("run_all")

func arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.substr(name.length() + 3)
	return def

func frames(n: int) -> void:
	for i in n:
		await process_frame

func run_all() -> void:
	Engine.time_scale = SPEED
	var seeds := arg("seeds", "1,2,3,4,5,6").split(",")
	var policies := arg("policies", "cautious,average").split(",")
	days = int(arg("days", "21"))
	quiet = arg("quiet", "no") != "no" or "--quiet" in OS.get_cmdline_user_args()
	var results := []
	for pol in policies:
		for sd in seeds:
			results.append(await run_week(int(sd), pol))
	print("\n==== summary ====")
	for r in results:
		print(r)
	print("RESULT: sim_week, %d failures" % fails)
	quit(1 if fails > 0 else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("  FAIL: ", what)

func run_week(sd: int, pol: String) -> String:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.seed_override = sd
	g.cinematics = false                 ## the game seeds itself from this in _ready, before day 1 starts
	root.add_child(g)
	await frames(2)
	g.visits.scale = 0.2                  ## (the callers' timing: tests/interrupt.gd tests it)
	var bot := RandomNumberGenerator.new()
	bot.seed = sd * 31 + (7 if pol == "average" else 3)
	var earned := 0
	var spent := 0
	var rent_paid := false
	var bought := 0
	var fakes_bought := 0
	var robbed := 0
	var outcome := ""
	var verdict := ""
	var last_visitor = null
	var steps := 0
	while outcome == "" and steps < 200000:
		steps += 1
		await process_frame
		var st: String = g.state
		if st == "at_door" and not g.visitor.get("bot", false):
			g.visitor["bot"] = true
			var id: String = g.visitor["id"]
			var r: Dictionary = g.rep.get(id, {})
			var keep_out: bool = pol == "cautious" and (id == "robber" or int(r.get("robbed", 0)) > 0 or int(r.get("fakes", 0)) >= 2 and int(r.get("fakes", 0)) * 2 > int(r.get("bought_from_them", 0)))
			if keep_out:
				g.turn_away()
			else:
				g.buzz_in()
		elif st == "talk" and not g.visitor.get("bot", false) == false and not g.visitor.get("bot_deal", false):
			g.visitor["bot_deal"] = true
			var it: Dictionary = g.item
			if pol == "average" and bot.randf() < 0.6 or pol == "cautious" and bot.randf() < 0.3:
				for e: Dictionary in g.talk_choices():          ## a word or two first, as a player would
					g.talk(e["slot"])
					await frames(1)
			g.start_inspect()
			for c: Dictionary in it["clues"]:
				if pol == "cautious" or bot.randf() < 0.5:
					it["found"].append(c["id"])
			var est: Vector2 = Items.estimate(it)
			var fake_seen := false
			for c2: Dictionary in it["clues"]:
				if c2["id"] in it["found"] and c2.get("fake", false):
					fake_seen = true
			if fake_seen:
				g._caught_fake(it)
				g.decline()
				continue
			g.start_haggle()
			for t: Array in g.tactics():
				if t[0] == "damage" or bot.randf() < (0.5 if pol == "cautious" else 0.25):
					g.use_tactic(t[0])
					await frames(1)
					if g.state != "haggle":
						break
			if g.state != "haggle":
				continue
			var offer := est.x if pol == "cautious" else (est.x + est.y) * 0.5
			var cap := (est.x + est.y) * 0.5 * 0.85 if pol == "cautious" else est.y * 0.9
			var tries := 0
			while g.state == "haggle" and tries < 8:
				tries += 1
				var o := roundi(minf(offer, cap) / 5.0) * 5
				if o > g.money or o <= 0:
					g.decline()
					break
				var m0: int = g.money
				g.make_offer(o)
				await frames(2)
				if g.money < m0:
					bought += 1
					spent += m0 - g.money
					if it["fake"]:
						fakes_bought += 1
					break
				offer *= 1.15
			if g.state == "haggle":
				g.decline()
		elif st == "sell" and not g.visitor.has("deal") and g.visitor.get("bot_round", -1) != int(g.visitor.get("round", 0)):
			g.visitor["bot_round"] = int(g.visitor.get("round", 0))      ## a rent-day buyer asks again after each sale or refusal
			var wanted: Array = g.wants(g.visitor["id"])
			var pick: Dictionary = {}
			var seen: Array = g.visitor.get("seen", [])
			for s2: Dictionary in g.stock:
				if not s2 in seen and s2["item"]["cat"] in wanted and (pick.is_empty() or int(s2["paid"]) > int(pick["paid"])):
					pick = s2
			if pick.is_empty():
				continue
			g.present(pick)
			await frames(2)
			if g.state == "sell" and g.visitor.has("deal"):
				for t2: Array in g.tactics():
					if t2[0] == "maker" or t2[0] == "story" and bot.randf() < 0.4:
						g.use_tactic(t2[0])
						await frames(1)
						if g.state != "sell":
							break
			if g.state == "sell" and g.visitor.has("deal"):
				if g.ask <= int(pick["paid"]):
					g.sell_push()
					await frames(2)
				if g.state == "sell":
					var m1: int = g.money
					g.sell_accept()
					earned += g.money - m1
		elif st == "robbery" and not g.visitor.get("bot_deal", false):
			g.visitor["bot_deal"] = true
			robbed += 1
			var m2: int = g.money
			if pol == "cautious":
				g.rob_alarm()
			else:
				g.rob_pay()
				spent += m2 - g.money
		elif st == "idle" and g.visits.hours == "closed":
			g.finish_day()
		elif st == "day_end" or st == "over":
			var d: int = g.day
			var expect: int = g.START_MONEY + earned - spent - int(g.rent_paid_total)
			check(g.money == expect, "seed %d %s day %d: money $%d, the books say $%d" % [sd, pol, d, g.money, expect])
			for s3: Dictionary in g.stock:
				check(s3["node"] != null and is_instance_valid(s3["node"]) and s3["node"].get_parent() == g, "a shelf piece is not on a shelf")
				check(s3["slot"] != Vector3.INF, "a bought piece has no shelf spot")
			check(g.pivot.get_child_count() == 0 or g.item_node == null and g.pivot.get_child_count() == 0, "something is left on the mat")
			if not quiet:
				print("seed %d %-8s day %2d  money $%5d  stock %2d  shelf value $%d%s" % [sd, pol, d, g.money, g.stock.size(), g._stock_value(),
					("   rent $%d paid" % g.rent_for(d)) if g.rent_for(d) > 0 and st != "over" else ""])
			if d == g.FINALE_DAY and st != "over":
				verdict = g.ending
			if st == "over":
				outcome = "%s on day %d (standing %d)" % [g.ending, d, g.standing]
			elif d >= days:
				outcome = "%s, open on day %d (standing %d)" % [verdict if verdict != "" else "open", d, g.standing]
			else:
				g.day += 1
				g._start_day()
				await frames(2)
	if outcome == "":
		check(false, "seed %d %s: the week never finished (stuck in %s, day %d)" % [sd, pol, g.state, g.day])
		outcome = "stuck"
	var line := "seed %d %-8s -> %-44s money $%d, bought %d (%d fakes), robberies %d, shelf $%d" % [sd, pol, outcome, g.money, bought, fakes_bought, robbed, g._stock_value()]
	# the dialogue: never lost for words, never the same line twice running, and how far everyone's story got
	check(int(g.fallbacks) == 0, "seed %d %s: %d times nobody had a line that fit" % [sd, pol, g.fallbacks])
	check(int(g.repeats) == 0, "seed %d %s: %d lines said twice running" % [sd, pol, g.repeats])
	var heard := 0
	var stories: Array = []
	for npc: String in DialogueManager.NPCS:
		var r: Dictionary = g.rep.get(npc, {})
		if r.is_empty():
			continue
		heard += (r.get("heard", {}) as Dictionary).size()
		var flags: Array = (r.get("story_flags", {}) as Dictionary).keys()
		stories.append("%s %d%s" % [npc, int(r.get("story_stage", 0)), (" " + "/".join(flags)) if not flags.is_empty() else ""])
	line += "\n      %d different lines heard; stories: %s" % [heard, ", ".join(stories)]
	g.queue_free()
	await frames(3)
	return line
