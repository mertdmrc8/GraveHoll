shader_type canvas_item;

// Atmospheric Biome Vignette & Subtle Color Grading (Zero screen-texture overhead!)
uniform float vignette_strength : hint_range(0.0, 0.85) = 0.28;
uniform vec4 vignette_color : source_color = vec4(0.04, 0.05, 0.07, 1.0);
uniform vec4 ambient_wash : source_color = vec4(1.0, 0.96, 0.88, 0.04);

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float dist = length(uv * vec2(1.15, 1.0));
	float vig = smoothstep(0.38, 0.86, dist) * vignette_strength;
	vec3 col = mix(ambient_wash.rgb, vignette_color.rgb, clamp(vig * 2.2, 0.0, 1.0));
	float alpha = clamp(vig + ambient_wash.a * (1.0 - vig), 0.0, 0.65);
	COLOR = vec4(col, alpha);
}
