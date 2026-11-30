extends Control
class_name EyeOverlay
## Expert's Eye on screen: the surroundings fall back a little, a few small marks sit on the places worth looking at (only those on the
## side you can see), and a thought appears as you bring the mouse to one.

const DIM := 0.4
const NEAR := 46.0                         ## screen units from a mark at which its thought comes

var marks: Array = []                      ## [screen point, line]
var centre := Vector2.ZERO                 ## the piece on screen
var radius := 220.0
var thought := ""                          ## what's in your head now
var _shade: ColorRect

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade = ColorRect.new()
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.show_behind_parent = true
	var sh := Shader.new()
	sh.code = Loupe.SHADE_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	_shade.material = m
	add_child(_shade)
	visible = false

func _process(_delta: float) -> void:
	if visible:
		_shade.size = get_viewport_rect().size
		var m := _shade.material as ShaderMaterial
		m.set_shader_parameter("centre", centre)
		m.set_shader_parameter("area", get_viewport_rect().size)
		m.set_shader_parameter("radius", radius)
		m.set_shader_parameter("dim", DIM)
		queue_redraw()

func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
	for mk: Array in marks:
		var p: Vector2 = mk[0]
		var r := 9.0 + pulse * 3.0
		var diamond := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0), p + Vector2(0, -r)])
		draw_polyline(diamond, Color(0, 0, 0, 0.55), 4.0)
		draw_polyline(diamond, Color(UiStyle.AMBER, 0.65 + 0.3 * pulse), 2.0)
	var font := UiStyle.ui_font()
	var size := get_viewport_rect().size
	draw_string(font, Vector2(24, 96), "Expert Insight (V)", HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.px(13), Color(UiStyle.AMBER, 0.9))
	if thought != "":
		var fs := UiStyle.px(15)
		var w := minf(680.0, size.x - 80.0)
		var ts := font.get_multiline_string_size(thought, HORIZONTAL_ALIGNMENT_CENTER, w, fs)
		var at := Vector2((size.x - w) * 0.5 - 180.0 * float(size.x > 1100.0), size.y - 278.0)
		at.x = maxf(at.x, 40.0)
		draw_rect(Rect2(at + Vector2(-14, -8), Vector2(w + 28, ts.y + 16)), Color(0.05, 0.03, 0.02, 0.72))
		draw_multiline_string(font, at + Vector2(0, font.get_ascent(fs)), thought, HORIZONTAL_ALIGNMENT_CENTER, w, fs, -1, UiStyle.CREAM)
