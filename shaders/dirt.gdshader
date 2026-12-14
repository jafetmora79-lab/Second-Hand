shader_type spatial;
// The grime film over a piece (scripts/dirt.gd): an overlay on each of its meshes. With `use_mask` the dirt comes from the piece's cell
// texture, looked up in item space (so it stays on the piece as it turns, and a lid carries its own), blending the facings the surface
// points along; without it the piece is `amount` dirty all over.
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform bool use_mask = false;
uniform float amount = 1.0;
uniform mat4 to_item = mat4(1.0);
uniform vec3 box_pos = vec3(0.0);
uniform vec3 box_size = vec3(1.0);
uniform float grid = 32.0;
uniform vec4 tint : source_color = vec4(0.22, 0.16, 0.1, 0.62);
uniform float noise_scale = 5.0;
uniform float blotch = 0.0;      // 0: an even film (grime); 1: in patches (rust, verdigris)
uniform float seed_off = 0.0;    // each layer's blotches fall in their own places
uniform float reveal = 0.0;      // 1: the close look, where dirt is left it glows
uniform float glow_lo = 0.0;     // ... no glow at this much dirt (what the tool in hand leaves behind) ...
uniform float glow_hi = 1.0;     // ... and full glow at this much, so heavy and light read apart

varying vec3 ip;
varying vec3 inrm;

void vertex() {
	ip = (to_item * vec4(VERTEX, 1.0)).xyz;
	inrm = mat3(to_item) * NORMAL;
	// Separate the film from its exact source surface in view space.
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	view_pos.z += 0.0004;
	POSITION = PROJECTION_MATRIX * view_pos;
}

// One facing's dirt at cell coordinates g (0..grid), smooth across cells.
float facing(vec3 g, float bin) {
	vec3 c = clamp(g - 0.5, vec3(0.0), vec3(grid - 1.0));
	float z0 = floor(c.z);
	float z1 = min(z0 + 1.0, grid - 1.0);
	float tz = c.z - z0;
	vec2 tsz = vec2(grid * grid, grid * 6.0);
	vec2 a = vec2(c.x + 0.5 + z0 * grid, c.y + 0.5 + bin * grid) / tsz;
	vec2 b = vec2(c.x + 0.5 + z1 * grid, c.y + 0.5 + bin * grid) / tsz;
	return mix(texture(mask, a).r, texture(mask, b).r, tz);
}

void fragment() {
	float d = amount;
	vec3 n = normalize(inrm) * (FRONT_FACING ? 1.0 : -1.0);   // a two-sided part (a dial) seen from its back: the side you see
	if (use_mask) {
		vec3 w = n * n;
		vec3 g = (ip - box_pos) / box_size * grid;
		d = w.x * facing(g, n.x >= 0.0 ? 0.0 : 1.0) + w.y * facing(g, n.y >= 0.0 ? 2.0 : 3.0) + w.z * facing(g, n.z >= 0.0 ? 4.0 : 5.0);
	}
	// the film's blotches, triplanar in item space
	vec3 an = abs(n);
	an /= (an.x + an.y + an.z);
	vec3 q = ip * noise_scale;
	float nz = texture(noise_tex, q.yz).r * an.x + texture(noise_tex, q.xz).r * an.y + texture(noise_tex, q.xy).r * an.z;
	ALBEDO = tint.rgb * mix(nz, 0.75 + 0.5 * nz, blotch);
	ROUGHNESS = 1.0;
	vec3 r = q * 0.37 + vec3(seed_off * 5.0);
	float patch = texture(noise_tex, r.yz).r * an.x + texture(noise_tex, r.xz).r * an.y + texture(noise_tex, r.xy).r * an.z;
	float spots = smoothstep(0.42, 0.62, patch);
	ALPHA = tint.a * clamp(d, 0.0, 1.0) * mix(1.0, spots, blotch);
	if (reveal > 0.0) {
		// The close look: the dirt that is left shows as fluorescent lime (#65FF32), lit from itself (not by the piece's colour or the
		// lamp), pulsing gently, with a paler rim where it thins out. Only this overlay draws it: depth-tested like the film, so it never
		// shows through the piece, and it is the same mask, so a cleaned spot loses it at once.
		float left = smoothstep(0.02, 0.9, clamp((d - glow_lo) / max(glow_hi - glow_lo, 0.05), 0.0, 1.0)) * (blotch > 0.0 ? mix(1.0, spots, blotch * 0.6) : 1.0);
		float pulse = 0.5 + 0.5 * sin(TIME * 3.0);
		float thin = left * (1.0 - smoothstep(0.3, 0.8, left));            // the edge of a patch: where it is nearly clean
		vec3 lime = vec3(0.396, 1.0, 0.196);
		vec3 pale = vec3(0.86, 1.0, 0.8);
		vec3 glow = mix(lime, pale, thin * 0.45);
		ALBEDO = glow * left + ALBEDO * (1.0 - left);
		EMISSION = glow * left * (0.55 + 0.3 * pulse);
		ALPHA = mix(ALPHA, 0.9 - 0.12 * pulse, left);
	}
}
