extends Control
class_name Loupe
## The magnifying glass held over the piece. Only what lies under the glass is enlarged: a second, small camera looks along your eye's
## ray through the mouse with a narrower view, so the lens shows the real surface (not a blown-up picture of the screen). Over it goes
## the glass itself (assets/ui/magnifier.png, tools/make_loupe.py), and the shop outside it dims a little. The small view only renders
## while the glass is up.

const ART := preload("res://assets/ui/magnifier.png")
const PIXEL := 2.5                         ## screen units to a pixel of the picture
const ART_CENTRE := Vector2(48, 48)        ## the lens's centre and glass radius in the picture (tools/make_loupe.py)
const ART_GLASS := 38.0
const SIZE := ART_GLASS * 2.0 * PIXEL      ## the glass across, in screen units
const MIN_MAG := 1.5
const MAX_MAG := 2.0
const DIM := 0.18                          ## how much the surroundings darken

var mag := 1.8
var progress := 0.0                        ## 0..1 while a detail is being read
var _view: SubViewport
var _cam: Camera3D
var _lens: ColorRect
var _glass: TextureRect
var _shade: ColorRect

const LENS_SHADER := """
shader_type canvas_item;
uniform sampler2D view : filter_linear;
uniform float progress = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	vec3 c = texture(view, p * 0.5 + 0.5).rgb;
	float turn = fract(atan(p.x, -p.y) / 6.28318);
	if (progress > 0.0 && r > 0.87 && r < 0.92 && turn < progress) {
		c = vec3(1.0, 0.76, 0.3);
	}
	COLOR = vec4(c, 1.0);
}
"""
const SHADE_SHADER := """
shader_type canvas_item;
uniform vec2 centre = vec2(0.0);
uniform vec2 area = vec2(1280.0, 720.0);
uniform float radius = 120.0;
uniform float dim = 0.28;
void fragment() {
	float d = distance(UV * area, centre);
	COLOR = vec4(0.03, 0.02, 0.02, dim * smoothstep(radius, radius + 40.0, d));
}
"""

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view = SubViewport.new()
	_view.size = Vector2i(384, 384)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_cam = Camera3D.new()
	_cam.near = 0.02
	_view.add_child(_cam)
	_shade = _rect(SHADE_SHADER)
	_lens = _rect(LENS_SHADER)
	_lens.size = Vector2.ONE * SIZE
	(_lens.material as ShaderMaterial).set_shader_parameter("view", _view.get_texture())
	_glass = TextureRect.new()
	_glass.texture = ART
	_glass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glass.stretch_mode = TextureRect.STRETCH_SCALE
	_glass.size = Vector2(ART.get_size()) * PIXEL
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glass)
	visible = false

func _rect(code: String) -> ColorRect:
	var c := ColorRect.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	c.material = m
	add_child(c)
	return c

func put_away() -> void:
	if visible:
		visible = false
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED

## Turns the magnification up or down a notch.
func adjust(step: float) -> void:
	mag = clampf(mag + step, MIN_MAG, MAX_MAG)

## Holds the glass at screen point `at`, looking with `eye` (the game's camera).
func hold(eye: Camera3D, at: Vector2) -> void:
	if not visible:
		visible = true
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var area := get_viewport_rect().size
	var px := clampi(roundi(SIZE * float(get_window().size.y) / maxf(area.y, 1.0)), 192, 512)   ## drawn at the screen's own sharpness
	if absi(_view.size.x - px) > 8:
		_view.size = Vector2i(px, px)
	var dir := eye.project_ray_normal(at)
	_cam.global_transform = Transform3D(Basis.looking_at(dir, eye.global_transform.basis.y), eye.global_position)
	_cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(eye.fov) * 0.5) * (SIZE / area.y) / mag))
	_cam.cull_mask = eye.cull_mask
	_cam.current = true
	_lens.position = at - Vector2.ONE * SIZE * 0.5
	_glass.position = (at - ART_CENTRE * PIXEL).round()
	_shade.size = area                                    ## (the screen, whatever shape the window is)
	var sm := _shade.material as ShaderMaterial
	sm.set_shader_parameter("centre", at)
	sm.set_shader_parameter("area", area)
	sm.set_shader_parameter("radius", SIZE * 0.55)
	sm.set_shader_parameter("dim", DIM)
	(_lens.material as ShaderMaterial).set_shader_parameter("progress", progress)
