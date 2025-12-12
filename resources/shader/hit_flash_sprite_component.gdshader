shader_type canvas_item;

uniform float u_percent: hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec4 data = texture(TEXTURE, UV);
	COLOR = mix(data, vec4(1.0, 1.0, 1.0, data.a), u_percent);
}