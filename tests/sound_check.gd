extends SceneTree
## The sounds and music load, the loops loop, and the game's moments play them: the buzzer when someone rings, the door and its
## bell when they're buzzed in, nonsense syllables while a caller's line types out (none for narration), the shop's tune in the day.
## godot --headless --path . -s tests/sound_check.gd
var g: Node3D
var fails := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame

func playing(what: String) -> bool:
	var box: Node = g.get_node_or_null("SoundBox")
	for p in box.get_children():
		var a := p as AudioStreamPlayer
		if a.playing and a.stream != null and a.stream.resource_path.get_file().get_basename() == what:
			return true
	return false

func run() -> void:
	for f in ["buzzer", "door_unlock", "door_open", "door_close", "bell", "click", "page", "till", "chain", "room"]:
		check(load(Sound.SFX_DIR + f + ".wav") is AudioStreamWAV, "sound " + f)
	for m in ["title", "shop", "closing", "ending_good", "ending_bad"]:
		var s := load(Sound.MUSIC_DIR + m + ".wav") as AudioStreamWAV
		check(s != null, "music " + m)
		if s != null:
			var loops: bool = m in ["title", "shop"]
			check((s.loop_mode == AudioStreamWAV.LOOP_FORWARD) == loops, "%s %s" % [m, "loops" if loops else "plays once"])
	check((load(Sound.SFX_DIR + "room.wav") as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "room tone loops")
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(1.0)
	check(g.get_node_or_null("SoundBox") != null, "the SoundBox is under the game")
	check(Sound.current() == "shop", "the shop's tune plays in the day (%s)" % Sound.current())
	check(playing("room"), "the room tone plays in the day")
	# someone rings
	g.skip_tutorial()
	var waited := 0.0
	while g.state != "at_door" and waited < 20.0:
		await wait(0.1)
		waited += 0.1
	check(g.state == "at_door", "someone came to the door")
	check(playing("buzzer"), "the buzzer sounds when they ring")
	await wait(0.4)
	check(g.ui._babble_npc != "", "their line at the door has a voice (%s)" % g.ui._babble_npc)
	g.buzz_in()
	await wait(0.05)
	check(playing("door_unlock"), "the strike buzzes as they're let in")
	await wait(0.45)
	check(playing("door_open"), "the door swings open")
	await wait(0.3)
	check(playing("bell"), "the bell over the door rings")
	# narration has no voice; a caller's name has theirs
	g.ui.say("", "The shop is quiet.")
	check(g.ui._babble_npc == "", "narration is silent")
	g.ui.say("Toby", "Hi mister! I found this in the creek.")
	check(g.ui._babble_npc == "kid", "Toby speaks as Toby")
	g.ui.say("Old Amos", "Found it up the trapline.")
	check(g.ui._babble_npc == "trapper", "Amos speaks as Amos")
	await wait(0.3)
	check(_any_voice(), "syllables play while the line types")
	for id: String in Sound.SPEECH:
		for k in Sound.SYLLABLES:
			check(ResourceLoader.exists("res://assets/audio/sfx/voice_%s_%d.wav" % [id, k]), "%s has syllable %d" % [id, k])
	for sfx: String in ["clue", "clue_low", "concentrate", "pencil", "clink"]:
		check(ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % sfx), "the sound %s exists" % sfx)
	Sound.music("closing", 0.0)
	await wait(0.1)
	check(Sound.current() == "closing", "the closing piece plays")
	print("FAILS ", fails)
	quit(1 if fails > 0 else 0)

func _any_voice() -> bool:
	for id: String in Sound.SPEECH:
		for k in Sound.SYLLABLES:
			if playing("voice_%s_%d" % [id, k]):
				return true
	return false
