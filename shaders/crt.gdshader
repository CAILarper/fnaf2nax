shader_type canvas_item;

uniform float scanline_alpha : hint_range(0.0, 0.4) = 0.08;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.52;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centered = uv - vec2(0.5);
	float dist = length(centered * vec2(1.15, 1.0));
	float vignette = smoothstep(0.38, 0.86, dist) * vignette_strength;
	float scan = sin(uv.y * 540.0 * 3.14159) * 0.5 + 0.5;
	float line = scan * scanline_alpha;
	float alpha = clamp(vignette + line, 0.0, 0.82);
	COLOR = vec4(0.0, 0.0, 0.0, alpha);
}
