extends Control
class_name KeyCap
## One keyboard key as a typewriter key: ivory in brass, its letter large in the game's font, going down while the key is held.
## KeyCap.make("Q"), KeyCap.make("Space", 0.8)

const CODES := {"Space": KEY_SPACE, "Esc": KEY_ESCAPE, "Enter": KEY_ENTER, "Shift": KEY_SHIFT}
const HIGH := 48.0

var label := ""
var _down := false
var _code := KEY_NONE
static var _faces := {}

static func make(key: String, times: float = 1.0) -> KeyCap:
	var k := KeyCap.new()
	k.label = key
	k._code = CODES.get(key, OS.find_keycode_from_string(key))
	var font := UiStyle.ui_font()
	var wide := maxf(44.0, font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 28.0)
	k.custom_minimum_size = Vector2(wide, HIGH) * times
	k.scale = Vector2.ONE
	k.set_meta("times", times)
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	k.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	k.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return k

static func _face(down: bool) -> StyleBoxTexture:
	if not _faces.has(down):
		var box := StyleBoxTexture.new()
		box.texture = load("res://assets/ui/tutorial/key_%s.png" % ("down" if down else "up")) as Texture2D
		box.set_texture_margin_all(12)
		_faces[down] = box
	return _faces[down]

func _process(_delta: float) -> void:
	var now := _code != KEY_NONE and Input.is_key_pressed(_code)
	if now != _down:
		_down = now
		queue_redraw()

func _draw() -> void:
	var t := float(get_meta("times", 1.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * t)
	var full := size / t
	draw_style_box(_face(_down), Rect2(Vector2.ZERO, full))
	var font := UiStyle.ui_font()
	var wide := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var top := 8.0 + (4.0 if _down else 0.0)                       ## the ivory face: 6 .. 34 of the 48
	draw_string(font, Vector2(roundf((full.x - wide) * 0.5) + 1.0, UiStyle.baseline_in(top, 26.0, 26)), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.2, 0.11, 0.04))
