shader_type canvas_item;

// Clean 2D Outline + Hit-Flash + Status Tint Shader (shader-programming & godot-shaders skills!)
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 status_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float status_strength : hint_range(0.0, 1.0) = 0.0;

uniform float outline_strength : hint_range(0.0, 1.0) = 0.0;
uniform float outline_px : hint_range(0.0, 6.0) = 2.4;
uniform vec4 outline_color : source_color = vec4(0.42, 0.94, 1.0, 1.0);

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec4 tinted = base * COLOR;

	if (outline_strength > 0.01 && base.a < 0.25) {
		vec2 px = TEXTURE_PIXEL_SIZE * outline_px;
		float a = 0.0;
		a = max(a, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
		a = max(a, texture(TEXTURE, UV + vec2(-px.x, 0.0)).a);
		a = max(a, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
		a = max(a, texture(TEXTURE, UV + vec2(0.0, -px.y)).a);
		a = max(a, texture(TEXTURE, UV + vec2(px.x, px.y) * 0.72).a);
		a = max(a, texture(TEXTURE, UV + vec2(-px.x, px.y) * 0.72).a);
		a = max(a, texture(TEXTURE, UV + vec2(px.x, -px.y) * 0.72).a);
		a = max(a, texture(TEXTURE, UV + vec2(-px.x, -px.y) * 0.72).a);
		if (a > 0.35) {
			float pulse = 0.78 + 0.22 * sin(TIME * 5.2);
			COLOR = vec4(outline_color.rgb * (1.12 * pulse), a * outline_strength * outline_color.a);
		} else {
			COLOR = vec4(0.0);
		}
	} else {
		vec3 rgb = mix(tinted.rgb, tinted.rgb * status_tint.rgb * 1.25, status_strength);
		rgb = mix(rgb, vec3(1.0, 0.97, 0.90), flash_amount);
		COLOR = vec4(rgb, tinted.a);
	}
}
