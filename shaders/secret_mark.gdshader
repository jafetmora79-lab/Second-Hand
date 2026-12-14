shader_type spatial;
// Writing under the grime (scripts/secrets.gd): shows only as far as the dirt over it has been rubbed off. It reads the same dirt
// cells as the film (shaders/dirt.gdshader), one set for each layer, so it comes into view exactly where the brush has been.
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D art : source_color, filter_nearest;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D mask_t : filter_linear, repeat_disable;
uniform sampler2D mask_c : filter_linear, repeat_disable;
uniform bool use_mask = false;
uniform bool use_mask_t = false;
uniform bool use_mask_c = false;
uniform float amount = 0.0;
uniform float amount_t = 0.0;
uniform float amount_c = 0.0;
uniform mat4 to_item = mat4(1.0);
uniform vec3 box_pos = vec3(0.0);
uniform vec3 box_size = vec3(1.0);
uniform float grid = 32.0;
uniform bool turned = false;      // the writing is read the other way up

varying vec3 ip;
varying vec3 inrm;

void vertex() {
	ip = (to_item * vec4(VERTEX, 1.0)).xyz;
	inrm = mat3(to_item) * NORMAL;
}

float facing(sampler2D m, vec3 g, float bin) {
	vec3 c = clamp(g - 0.5, vec3(0.0), vec3(grid - 1.0));
	float z0 = floor(c.z);
	float z1 = min(z0 + 1.0, grid - 1.0);
	vec2 tsz = vec2(grid * grid, grid * 6.0);
	vec2 a = vec2(c.x + 0.5 + z0 * grid, c.y + 0.5 + bin * grid) / tsz;
	vec2 b = vec2(c.x + 0.5 + z1 * grid, c.y + 0.5 + bin * grid) / tsz;
	return mix(texture(m, a).r, texture(m, b).r, c.z - z0);
}

float dirt_at(sampler2D m, bool use, float all, vec3 g, vec3 n) {
	if (!use) {
		return all;
	}
	vec3 w = n * n;
	return w.x * facing(m, g, n.x >= 0.0 ? 0.0 : 1.0) + w.y * facing(m, g, n.y >= 0.0 ? 2.0 : 3.0) + w.z * facing(m, g, n.z >= 0.0 ? 4.0 : 5.0);
}

void fragment() {
	vec3 n = normalize(inrm);
	vec3 g = (ip - box_pos) / box_size * grid;
	float d = max(dirt_at(mask, use_mask, amount, g, n), max(dirt_at(mask_t, use_mask_t, amount_t, g, n), dirt_at(mask_c, use_mask_c, amount_c, g, n)));
	vec4 t = texture(art, turned ? vec2(1.0) - UV : UV);
	ALBEDO = t.rgb;
	ROUGHNESS = 0.8;
	ALPHA = t.a * COLOR.a * (1.0 - smoothstep(0.12, 0.55, d));
}
