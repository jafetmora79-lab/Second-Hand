extends Node
class_name Sound
## The shop's sounds and music (all made by tools/make_audio.py). One SoundBox node lives under the game (Sound.attach); everything
## else calls the static functions, which do nothing before it exists (so a test that builds only part of the game stays quiet).
##   Sound.play("bell")              a sound effect, on the SFX bus (a few can overlap)
##   Sound.music("shop")             crossfades to a piece on the Music bus ("" fades out); the title and the shop day loop
##   Sound.room(true)                the shop's room tone (the stove, the wind outside), on the Ambient bus
##   Sound.voice(1.3)                one nonsense syllable at that pitch: the speech box calls it as the words are typed
## M mutes and unmutes the music.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const VOICES := 16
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

static func voice(pitch: float, db: float = 0.0) -> void:
	if _ok():
		_box._say(pitch, db)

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
	_voice = AudioStreamPlayer.new()
	_voice.bus = "SFX"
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

func _room_on(on: bool) -> void:
	if on and not _room.playing:
		_room.stream = _stream(SFX_DIR + "room.wav")
		_room.play()
	elif not on:
		_room.stop()

func _say(pitch: float, db: float) -> void:
	var s := _stream(SFX_DIR + "voice_%02d.wav" % _rng.randi_range(0, VOICES - 1))
	if s == null:
		return
	_voice.stream = s
	_voice.pitch_scale = pitch * _rng.randf_range(0.94, 1.07)     ## a little rise and fall, like talking
	_voice.volume_db = db - 6.0
	_voice.play()
