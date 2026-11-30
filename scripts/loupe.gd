extends Control
class_name Loupe
## A jeweller's loupe held over the piece. The lens is a second, small camera looking along your eye's ray through the mouse with a
## narrower view, so what it shows is the real surface drawn larger (sharp pixels, not a blown-up picture of the screen). Round it, a
## brass rim and a turned handle; outside it the shop dims a little. The small view only renders while the loupe is up.

const SIZE := 260.0                        ## the lens across, in screen units
const GLASS := 0.89                        ## the glass's share of that; the rest is rim
const MIN_MAG := 2.0
const MAX_MAG := 5.0
const DIM := 0.28                          ## how much the surroundings darken

var mag := 3.0
var progress := 0.0                        ## 0..1 while a detail is being read
var _view: SubViewport
var _cam: Camera3D
var _lens: ColorRect
var _shade: ColorRect

const LENS_SHADER := """
shader_type canvas_item;
uniform sampler2D view : filter_linear;
uniform float glass = 0.89;
uniform float progress = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	if (r < glass) {
		vec3 c = texture(view, p / glass * 0.5 + 0.5).rgb;
		c *= 1.0 - smoothstep(glass - 0.16, glass, r) * 0.22;
		c += vec3(0.09) * smoothstep(0.5, 0.0, length(p - vec2(-0.36, -0.42)));
		float turn = fract(atan(p.x, -p.y) / 6.28318);
		if (progress > 0.0 && r > glass - 0.07 && r < glass - 0.025 && turn < progress) {
			c = vec3(1.0, 0.76, 0.3);
		}
		COLOR = vec4(c, 1.0);
	} else {
		// the rim: flat facets of brass, lit from the upper left, dark at both edges
		float a = atan(p.y, p.x);
		float facet = floor((a + 3.14159) / 6.28318 * 24.0) / 24.0 * 6.28318 - 3.14159 + 0.13;
		float lit = 0.5 + 0.5 * dot(vec2(cos(facet), sin(facet)), normalize(vec2(-0.6, -0.8)));
		vec3 brass = mix(vec3(0.24, 0.16, 0.07), vec3(0.86, 0.68, 0.34), lit);
		float t = (r - glass) / (1.0 - glass);
		if (t < 0.18 || t > 0.84) {
			brass = vec3(0.09, 0.06, 0.04);
		}
		COLOR = vec4(brass, 1.0);
	}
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
	var wood := Polygon2D.new()                       ## the handle, out to the lower right: a brass collar and a dark wooden grip
	var d := Vector2(1, 1).normalized()
	var s := Vector2(-d.y, d.x)
	var r := SIZE * 0.5
	var grip := Polygon2D.new()
	grip.polygon = PackedVector2Array([d * (r + 22) + s * 13, d * (r + 96) + s * 17, d * (r + 112) + s * 8, d * (r + 112) - s * 8,
		d * (r + 96) - s * 17, d * (r + 22) - s * 13])
	grip.color = Color(0.23, 0.12, 0.06)
	var shine := Polygon2D.new()
	shine.polygon = PackedVector2Array([d * (r + 26) - s * 4, d * (r + 98) - s * 7, d * (r + 98) - s * 13, d * (r + 26) - s * 10])
	shine.color = Color(0.42, 0.24, 0.12)
	wood.polygon = PackedVector2Array([d * (r - 4) + s * 10, d * (r + 24) + s * 15, d * (r + 24) - s * 15, d * (r - 4) - s * 10])
	wood.color = Color(0.62, 0.46, 0.2)
	var handle := Node2D.new()
	handle.name = "Handle"
	handle.add_child(grip)
	handle.add_child(shine)
	handle.add_child(wood)
	add_child(handle)
	_lens = _rect(LENS_SHADER)
	_lens.size = Vector2.ONE * SIZE
	(_lens.material as ShaderMaterial).set_shader_parameter("view", _view.get_texture())
	(_lens.material as ShaderMaterial).set_shader_parameter("glass", GLASS)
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

## Holds the loupe at screen point `at`, looking with `eye` (the game's camera).
func hold(eye: Camera3D, at: Vector2) -> void:
	if not visible:
		visible = true
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var area := get_viewport_rect().size
	var px := clampi(roundi(SIZE * GLASS * float(get_window().size.y) / maxf(area.y, 1.0)), 256, 560)   ## drawn at the screen's own sharpness
	if absi(_view.size.x - px) > 8:
		_view.size = Vector2i(px, px)
	var dir := eye.project_ray_normal(at)
	_cam.global_transform = Transform3D(Basis.looking_at(dir, eye.global_transform.basis.y), eye.global_position)
	_cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(eye.fov) * 0.5) * (SIZE * GLASS / area.y) / mag))
	_cam.cull_mask = eye.cull_mask
	_cam.current = true
	_lens.position = at - Vector2.ONE * SIZE * 0.5
	(get_node("Handle") as Node2D).position = at
	_shade.size = area                                    ## (the screen, whatever shape the window is)
	var sm := _shade.material as ShaderMaterial
	sm.set_shader_parameter("centre", at)
	sm.set_shader_parameter("area", area)
	sm.set_shader_parameter("radius", SIZE * 0.5)
	sm.set_shader_parameter("dim", DIM)
	(_lens.material as ShaderMaterial).set_shader_parameter("progress", progress)
