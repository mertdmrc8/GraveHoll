shader_type canvas_item;

// GPU Dissolve with Glowing Edge (shader-programming skill Pattern 3!)
// amount = 0.0 -> 100% intact with ZERO specks; amount = 1.0 -> fully dissolved!
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float edge_width : hint_range(0.01, 0.25) = 0.09;
uniform vec4 edge_color : source_color = vec4(1.0, 0.56, 0.14, 1.0);
uniform float noise_scale = 14.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	if (tex.a < 0.01) {
		discard;
	}
	float n = value_noise(UV * noise_scale) * 0.65 + value_noise(UV * noise_scale * 2.3) * 0.35;
	float cut = amount * (1.0 + edge_width) - edge_width;
	if (n <= cut) {
		discard;
	}
	float e = smoothstep(cut, cut + edge_width, n);
	vec3 col = mix(edge_color.rgb * 1.45, tex.rgb, e);
	COLOR = vec4(col, tex.a);
}
