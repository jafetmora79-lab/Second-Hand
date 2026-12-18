shader_type spatial;
// The snow in the air: one flake per instance of a MultiMesh, all of it worked out here from the instance's number and the time, so
// it costs the page nothing per frame. The flakes fill a wide box that travels with the camera (wrapping round its sides, so none
// ever pop up in view) from the ground to above the roofs, and none shows inside the shop or under its porch. (scripts/outside.gd)
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, world_vertex_coords, shadows_disabled;

uniform vec3 fall_box = vec3(44.0, 16.0, 44.0);	// metres: across, up from the ground, deep
uniform float ahead = 14.0;						// the box's middle, this far in front of the eye
uniform vec4 shop_ground = vec4(-3.45, -4.35, 5.2, 1.45);	// the shop's footprint: x and z from, x and z to
uniform vec4 porch_ground = vec4(-3.55, -6.45, -0.85, -4.35);
uniform float eaves = 2.75;						// the roof's edge; it rises to `ridge` half way between front and back
uniform float ridge = 4.95;

varying float fade;

float chance(int flake, int what) {
	uint h = uint(flake) * 1664525u + uint(what) * 1013904223u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	h = (h ^ (h >> 13u)) * 3266489917u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}

bool over(vec2 p, vec4 ground) {
	return p.x > ground.x && p.y > ground.y && p.x < ground.z && p.y < ground.w;
}

void vertex() {
	vec3 seed = vec3(chance(INSTANCE_ID, 0), chance(INSTANCE_ID, 1), chance(INSTANCE_ID, 2));
	float speed = mix(0.55, 1.2, chance(INSTANCE_ID, 3));
	vec3 p = seed * fall_box + vec3(0.22, -speed, 0.06) * TIME;
	// A slow gust moves groups of flakes together without another particle system.
	p.x += sin(TIME * 0.43 + seed.z * 2.0) * (0.34 + 0.38 * seed.y);
	p.x += sin(TIME * 0.9 + seed.y * 40.0) * 0.18;		// each flake wavers on its own
	p.z += cos(TIME * 0.7 + seed.x * 40.0) * 0.15;
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec2 look = -INV_VIEW_MATRIX[2].xz;
	vec2 middle = eye.xz + (length(look) > 0.01 ? normalize(look) : vec2(0.0)) * ahead;
	p.xz = mod(p.xz - middle + fall_box.xz * 0.5, fall_box.xz) - fall_box.xz * 0.5 + middle;
	p.y = mod(p.y, fall_box.y);
	vec2 edge = abs(p.xz - middle) / (fall_box.xz * 0.5);
	float near_eye = distance(p, eye);
	fade = (1.0 - smoothstep(0.75, 1.0, max(edge.x, edge.y))) * smoothstep(0.5, 1.4, near_eye);
	float roof = mix(ridge, eaves, clamp(abs(p.z - (shop_ground.y + shop_ground.w) * 0.5) / ((shop_ground.w - shop_ground.y) * 0.5), 0.0, 1.0));
	bool indoors = (over(p.xz, shop_ground) && p.y < roof) || (over(p.xz, porch_ground) && p.y < eaves);
	float size = indoors ? 0.0 : mix(0.026, 0.05, chance(INSTANCE_ID, 4)) * clamp(near_eye / 8.0, 0.3, 1.0);	// near ones stay small
	vec2 corner = (UV - vec2(0.5)) * size;
	VERTEX = p + INV_VIEW_MATRIX[0].xyz * corner.x + INV_VIEW_MATRIX[1].xyz * corner.y;
}

void fragment() {
	ALBEDO = vec3(1.0);
	ALPHA = 0.88 * fade;
}
