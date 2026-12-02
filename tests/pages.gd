extends SceneTree
## Every line is read before anything moves on: pages turn on Space or after PAGE_WAIT, answers wait for the end, and a caller who
## is leaving doesn't turn for the door until what they said has been read.
var fails := 0
func ck(n: String, ok: bool) -> void:
	if not ok:
		fails += 1
		print("FAIL ", n)
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func run() -> void:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	await wait(0.5)
	g.skip_tutorial()
	g.visits.next_in = -1.0
	var ui = g.ui
	ui.say_pages([["Reed", "One."], ["Reed", "Two."], ["Reed", "Three."]])
	await wait(1.0)
	ck("typed the first page", not ui.speaking())
	ck("two pages still to come", ui.more_to_read())
	ck("not read yet", not ui.speech_read())
	await wait(PAGE_WAIT_PLUS)
	ck("the page turned itself", (ui._page_n as int) >= 2)
	ui.advance()
	await wait(0.6)
	ck("space turns the last page", not ui.more_to_read() and (ui._page_n as int) == 3)
	ck("the last page is not read at once", not ui.speech_read())
	await wait(3.2)
	ck("read through after a moment", ui.speech_read())
	print("RESULT: pages, ", fails, " failures")
	quit(1 if fails > 0 else 0)
const PAGE_WAIT_PLUS := 5.3
