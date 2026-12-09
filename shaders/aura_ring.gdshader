shader_type canvas_item;

uniform vec4 glow_color : source_color = vec4(0.35, 0.85, 1.0, 0.45);
uniform float pulse_speed : hint_range(0.2, 8.0) = 2.4;
uniform float ring_width : hint_range(0.02, 0.35) = 0.12;

void fragment() {
	vec2 centered = UV * 2.0 - vec2(1.0);
	float d = length(centered);
	float pulse = 0.78 + 0.22 * sin(TIME * pulse_speed);
	float outer = smoothstep(1.0, 0.94, d) * smoothstep(1.0 - ring_width, 1.0 - ring_width * 0.35, d);
	float inner = smoothstep(0.92, 0.0, d) * 0.18;
	float alpha = (outer * 0.85 + inner) * glow_color.a * pulse;
	COLOR = vec4(glow_color.rgb, alpha);
}
