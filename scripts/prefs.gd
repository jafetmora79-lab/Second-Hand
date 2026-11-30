extends RefCounted
class_name Prefs
## The player's own settings, apart from the week's save (user://settings.cfg, the browser's storage on the web): the music and sound
## volumes and full screen.

const PATH := "user://settings.cfg"
static var music := 1.0                    ## 0 .. 1 of the game's own mix
static var sound := 1.0
static var voice := 1.0                    ## the callers' talk, apart from the other sounds
static var fullscreen := false
static var _base := {}                     ## each bus's level as the game set it

static func load_prefs() -> void:
	var f := ConfigFile.new()
	if f.load(PATH) != OK:
		return
	music = clampf(float(f.get_value("audio", "music", 1.0)), 0.0, 1.0)
	sound = clampf(float(f.get_value("audio", "sound", 1.0)), 0.0, 1.0)
	voice = clampf(float(f.get_value("audio", "voice", 1.0)), 0.0, 1.0)
	fullscreen = bool(f.get_value("screen", "fullscreen", false))

static func save_prefs() -> void:
	var f := ConfigFile.new()
	f.set_value("audio", "music", music)
	f.set_value("audio", "sound", sound)
	f.set_value("audio", "voice", voice)
	f.set_value("screen", "fullscreen", fullscreen)
	if f.save(PATH) != OK:
		push_warning("couldn't save the settings")

## Sets the sound buses from the volumes.
static func apply_audio() -> void:
	for pair: Array in [["Music", music], ["SFX", sound], ["Ambient", sound], ["Voice", voice]]:
		var bus := AudioServer.get_bus_index(pair[0])
		if bus < 0:
			continue
		if not _base.has(pair[0]):
			_base[pair[0]] = AudioServer.get_bus_volume_db(bus)
		AudioServer.set_bus_volume_db(bus, float(_base[pair[0]]) + linear_to_db(maxf(float(pair[1]), 0.0001)))

static func apply_screen() -> void:
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.get_name() != "headless" and DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)
