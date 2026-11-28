extends SceneTree
## The people on screen: the porch line at the door, a seller's greeting (in pages if it's long), the numbered things you can say,
## your line and their answer, the haggle card's arguments, and the ledger's pages. Run windowed; shots go to tools/shots/story_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait_state(g: Node, want: String, t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end and g.state != want:
		await process_frame
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/story_%s.png" % n)
func run() -> void:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	root.add_child(g)
	await wait_state(g, "at_door", 30.0)
	await wait(1.5)
	await snap("door_tip")                               ## the first tip, on screen with the porch camera
	g.skip_tutorial()
	g.set_process_unhandled_input(false)
	g.ui.set_process_input(false)                        ## the desktop's own keys mustn't reach the test window
	await wait(1.0)
	await snap("door")
	g.ask_door()
	await wait(2.5)
	await snap("door_asked")
	g.buzz_in()
	await wait_state(g, "talk", 12.0)
	await wait(2.0)
	await snap("seller")
	g.ui.advance()
	await wait(0.4)
	g.ui.advance()
	await wait(2.0)
	await snap("seller_page2")
	var ch: Array = g.talk_choices()
	if not ch.is_empty():
		g.talk(ch[0]["slot"])
		await wait(1.5)
		await snap("you_said")
		g.ui.advance()
		g.ui.advance()
		await wait(2.5)
		await snap("their_answer")
	g.start_haggle()
	await wait(0.8)
	await snap("haggle_tactics")
	g.use_tactic("history")
	await wait(2.5)
	await snap("tactic_answer")
	g.ui.toggle_ledger()
	await wait(0.5)
	await snap("ledger_customers")
	g.ui._ledger_tab = "accounts"
	g.ui._fill_ledger()
	await wait(0.5)
	await snap("ledger_accounts")
	quit()
