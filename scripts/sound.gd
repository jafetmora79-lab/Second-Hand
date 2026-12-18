extends Node
class_name Sound
## The shop's sounds and music (all made by tools/make_audio.py). One SoundBox node lives under the game (Sound.attach); everything
## else calls the static functions, which do nothing before it exists (so a test that builds only part of the game stays quiet).
##   Sound.play("bell")              a sound effect, on the SFX bus (a few can overlap)
##   Sound.music("shop")             crossfades to a piece on the Music bus ("" fades out); the title and the shop day loop
##   Sound.room(true)                the shop's room tone (the stove, the wind outside), on the Ambient bus
##   Sound.voice("trapper")          one syllable in that caller's own voice: the speech box calls it as the words are typed
## M mutes and unmutes the music.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const SYLLABLES := 6               ## in each caller's bank (tools/make_polish_audio.py)
## How each caller talks: [letters typed between syllables, how far the pitch wanders]. Slow talkers leave longer between.
const SPEECH := {"trapper": [6, 0.04], "collector": [5, 0.025], "widow": [5, 0.04], "kid": [3, 0.09], "drifter": [4, 0.03],
	"collector_b": [5, 0.03], "decorator": [4, 0.07], "sheriff": [5, 0.025], "mercer": [5, 0.02], "hiker": [4, 0.06], "peddler": [3, 0.09],
	"craftswoman": [4, 0.035], "oldwoman": [6, 0.05], "youngman": [3, 0.06], "robber": [3, 0.03], "ranger": [5, 0.03], "teacher": [4, 0.04]}
## What the moment does to a voice: [pitch, loudness in decibels].
const MOODS := {"greet": [1.04, 0.0], "accept": [1.06, 0.0], "fake": [0.95, -1.0], "leave": [0.95, -1.5], "decline": [0.96, -1.0],
	"insult": [1.08, 2.0], "final": [0.97, 0.5], "demand": [0.96, 2.0], "story": [0.97, -0.5], "surprise": [1.1, 0.5]}
const MUSIC_DB := -2.0

static var _box: Sound = null
static var music_on := true

var _sfx: Array[AudioStreamPlayer] = []
var _next := 0
var _music: Array[AudioStreamPlayer] = []
var _front := 0
var _music_name := ""
var _room: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _streams := {}
var _rng := RandomNumberGenerator.new()

## Makes the SoundBox under `parent` (the game); a new game (the scene reloaded) makes a new one.
static func attach(parent: Node) -> void:
	var b := Sound.new()
	b.name = "SoundBox"
	parent.add_child(b)
	_box = b

static func _ok() -> bool:
	return _box != null and is_instance_valid(_box) and _box.is_inside_tree()

static func play(what: String, db: float = 0.0, pitch: float = 1.0) -> void:
	if _ok():
		_box._play(what, db, pitch)

## Reads an effect into memory ahead of its first use (so playing it later costs nothing mid-scene).
static func warm(what: String) -> void:
	if _ok():
		_box._stream(SFX_DIR + what + ".wav")

static func music(what: String, fade: float = 1.5) -> void:
	if _ok():
		_box._crossfade(what, fade)

## Concentrating: the room and the music fall back a little (and come up again).
const HUSH_DB := -9.0
static var _hushed := false
static func hush(on: bool) -> void:
	if on == _hushed:
		return
	_hushed = on
	for name: String in ["Music", "Ambient"]:
		var bus := AudioServer.get_bus_index(name)
		if bus >= 0:
			AudioServer.set_bus_volume_db(bus, AudioServer.get_bus_volume_db(bus) + (HUSH_DB if on else -HUSH_DB))

## The piece playing now ("" for none, or once a piece that doesn't loop has ended).
static func current() -> String:
	if not _ok():
		return ""
	var p := _box._music[_box._front]
	return _box._music_name if p.playing else ""

static func room(on: bool) -> void:
	if _ok():
		_box._room_on(on)

static func voice(npc: String, mood: String = "", db: float = 0.0) -> void:
	if _ok():
		_box._say(npc, mood, db)

## Cuts the voice off at once (the line skipped, the talk left).
static func hush_voice() -> void:
	if _ok():
		_box._voice.stop()

## Letters typed between this caller's syllables.
static func pace(npc: String) -> int:
	return int((SPEECH.get(npc, [4, 0.05]) as Array)[0])

static func toggle_music() -> bool:
	music_on = not music_on
	var bus := AudioServer.get_bus_index("Music")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, not music_on)
	return music_on

func _ready() -> void:
	_rng.randomize()
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx.append(p)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = "Music"
		add_child(m)
		_music.append(m)
	_room = AudioStreamPlayer.new()
	_room.bus = "Ambient"
	_room.volume_db = -6.0
	add_child(_room)
	if AudioServer.get_bus_index("Voice") < 0:             ## talk has its own volume (Settings)
		AudioServer.add_bus()
		var at := AudioServer.bus_count - 1
		AudioServer.set_bus_name(at, "Voice")
		AudioServer.set_bus_send(at, "Master")
		Prefs.apply_audio()
	_voice = AudioStreamPlayer.new()
	_voice.bus = "Voice"
	add_child(_voice)
	var bus := AudioServer.get_bus_index("Music")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, not music_on)

func _stream(path: String) -> AudioStream:
	if not _streams.has(path):
		_streams[path] = load(path) if ResourceLoader.exists(path) else null
	return _streams[path]

func _play(what: String, db: float, pitch: float) -> void:
	var s := _stream(SFX_DIR + what + ".wav")
	if s == null:
		return
	var p := _sfx[_next]
	_next = (_next + 1) % _sfx.size()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()

func _crossfade(what: String, fade: float) -> void:
	if what == _music_name and _music[_front].playing:
		return
	var old := _music[_front]
	if old.playing:
		var tw := create_tween()
		tw.tween_property(old, "volume_db", -60.0, fade)
		tw.tween_callback(old.stop)
	_music_name = what
	if what == "":
		return
	var s := _stream(MUSIC_DIR + what + ".wav")
	if s == null:
		return
	_front = 1 - _front
	var p := _music[_front]
	p.stop()
	p.stream = s
	p.volume_db = -40.0 if fade > 0.0 else MUSIC_DB
	p.play()
	if fade > 0.0:
		create_tween().tween_property(p, "volume_db", MUSIC_DB, fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Let the winter wind rise and fall without retriggering the room loop.
var _gust_phase := 0.0

func _process(delta: float) -> void:
	if _room.playing:
		_gust_phase += delta
		_room.volume_db = -6.0 + 1.8 * sin(_gust_phase * 0.43) + 0.7 * sin(_gust_phase * 0.91)

func _room_on(on: bool) -> void:
	if on and not _room.playing:
		_room.stream = _stream(SFX_DIR + "room.wav")
		_room.play()
	elif not on:
		_room.stop()

var _last_syllable := -1
func _say(npc: String, mood: String, db: float) -> void:
	var who := npc if SPEECH.has(npc) else "drifter"
	var n := _rng.randi_range(0, SYLLABLES - 1)
	if n == _last_syllable:
		n = (n + 1) % SYLLABLES                               ## never the same one twice running
	_last_syllable = n
	var s := _stream(SFX_DIR + "voice_%s_%d.wav" % [who, n])
	if s == null:
		return
	var m: Array = MOODS.get(mood, [1.0, 0.0])
	var wander := float((SPEECH[who] as Array)[1])
	_voice.stream = s
	_voice.pitch_scale = float(m[0]) * _rng.randf_range(1.0 - wander, 1.0 + wander)
	_voice.volume_db = db + float(m[1]) - 7.0
	_voice.play()
