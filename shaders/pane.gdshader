shader_type spatial;
// A single sheet of old shop glass: all but clear, a little more visible at a glancing angle, with two faint slanting reflections and
// a thin light along its edges. Unlit, so the warm lamps never flare it white.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec3 tint : source_color = vec3(0.72, 0.82, 0.82);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float glance = pow(clamp(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 3.0);
	float s = (wpos.x + wpos.z) * 0.9 + wpos.y * 1.3;
	float streak = (1.0 - smoothstep(0.0, 0.1, abs(fract(s * 0.55) - 0.3))) + 0.5 * (1.0 - smoothstep(0.0, 0.04, abs(fract(s * 0.55) - 0.46)));
	vec2 e = min(UV, vec2(1.0) - UV);
	float lip = 1.0 - smoothstep(0.0, 0.018, min(e.x, e.y));
	ALBEDO = mix(tint, vec3(0.95, 0.97, 0.95), clamp(streak + lip, 0.0, 1.0));
	ALPHA = 0.025 + glance * 0.14 + streak * 0.045 + lip * 0.12;
}
