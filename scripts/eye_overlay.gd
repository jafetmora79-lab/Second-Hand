extends Control
class_name EyeOverlay
## Expert's Eye over the piece: the surroundings fall back a little and a few gold flecks rise from each place worth looking at (only
## those on the side you can see). The thought it brings is on its own note at the side (shop_ui.gd), never over the piece.

const DIM := 0.34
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
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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

## A few flecks of warm gold lifting off each place worth looking at, drawn only while that place is in sight (main.gd sends no
## others), so they stay on the piece as it turns and never show through it.
const FLECKS := 6
func _draw() -> void:
	var now := Time.get_ticks_msec() * 0.001
	for m in marks.size():
		var p: Vector2 = marks[m][0]
		for k in FLECKS:
			var seed_ := float(k) * 1.618 + float(m) * 0.47
			var life := fposmod(now * (0.55 + 0.07 * float(k % 3)) + seed_, 1.0)
			var at := p + Vector2(sin(seed_ * 9.0) * 13.0 + sin(now * 2.0 + seed_ * 5.0) * 2.0, 6.0 - life * 34.0)
			var a := minf(1.0, sin(PI * life) * 1.2)
			var s := 6.0 if k % 3 == 0 else 4.0
			var q := (at / 2.0).floor() * 2.0                    ## on a pixel grid
			draw_rect(Rect2(q - Vector2(2, 2), Vector2(s + 4, s + 4)), Color(0.2, 0.1, 0.02, a * 0.85))
			draw_rect(Rect2(q, Vector2(s, s)), Color(1.0, 0.82 + 0.1 * float(k % 2), 0.36, a))
