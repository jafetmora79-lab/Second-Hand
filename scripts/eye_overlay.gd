extends Control
class_name EyeOverlay
## Expert's Eye over the piece: the surroundings fall back a little and a small pointer sits beside each place worth looking at (only
## those on the side you can see). The thought it brings is on its own note at the side (shop_ui.gd), never over the piece.

const DIM := 0.22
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

## A small brass pointer just above and to the right of each detail, its point toward it: the detail itself is left clear.
func _draw() -> void:
	var tex := load("res://assets/ui/tutorial/marker.png") as Texture2D
	var bob := 2.0 * sin(Time.get_ticks_msec() * 0.003)
	var s := Vector2(tex.get_size()) * 2.0
	for mk: Array in marks:
		var p: Vector2 = mk[0]
		draw_set_transform(p + Vector2(14.0 + bob, -14.0 - bob), PI, Vector2.ONE)
		draw_texture_rect(tex, Rect2(-s, s), false)
		draw_set_transform(Vector2.ZERO)
