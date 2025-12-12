shader_type canvas_item;

uniform vec2 u_scroll_speed = vec2(0.04, 0.02);

void fragment() {
	vec4 colour = texture(TEXTURE, UV + u_scroll_speed * TIME);
    COLOR = colour;
}