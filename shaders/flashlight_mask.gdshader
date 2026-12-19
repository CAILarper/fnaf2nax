shader_type canvas_item;

uniform vec2 viewport_size = vec2(1280.0, 720.0);
uniform vec2 mouse_pos = vec2(640.0, 360.0);
uniform float radius_px = 172.0;
uniform float flash_on = 0.0;
uniform float slit_has_visitor = 0.0;
uniform float slit_glow_x = 0.5;
uniform float slit_glow_a = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 frag_px = uv * viewport_size;
	float dist = distance(frag_px, mouse_pos);
	float inner = radius_px * 0.48;
	float outer = radius_px * 1.02;
	float beam = 1.0 - smoothstep(inner, outer, dist);
	float dark_alpha = mix(0.955, 0.975, clamp(dist / (radius_px * 2.2), 0.0, 1.0));

	// Faint horizontal gap under the counter (x: 0.16..0.84, y: 0.16..0.30)
	// Keeps Cola bottles (y ~ 0.66) completely hidden unless inside the cursor beam!
	float sx = smoothstep(0.145, 0.19, uv.x) * (1.0 - smoothstep(0.81, 0.855, uv.x));
	float sy = smoothstep(0.145, 0.175, uv.y) * (1.0 - smoothstep(0.285, 0.315, uv.y));
	float slit_mask = sx * sy;

	float base_a = flash_on > 0.5 ? mix(dark_alpha, 0.0, beam) : 0.935;
	vec3 tint = flash_on > 0.5 ? mix(vec3(0.0, 0.0, 0.0), vec3(0.14, 0.11, 0.04), beam * 0.08) : vec3(0.0);

	// Allow faint leg silhouettes to show through the upper slit even without the flashlight
	if (slit_mask > 0.001) {
		float slit_max_a = mix(0.84, 0.72, slit_has_visitor);
		float sweep_d = abs(uv.x - slit_glow_x);
		float sweep = (1.0 - smoothstep(0.02, 0.24, sweep_d)) * slit_glow_a;
		slit_max_a = max(0.32, slit_max_a - sweep * 0.40);
		float slit_target_a = min(base_a, mix(base_a, slit_max_a, slit_mask));
		base_a = slit_target_a;
		tint = mix(tint, vec3(0.18, 0.15, 0.06), sweep * slit_mask * 0.22);
	}

	COLOR = vec4(tint, base_a);
}
