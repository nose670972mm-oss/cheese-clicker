shader_type canvas_item;

uniform float velocidad_x: hint_range(-0.5, 0.5) = 0.1;
uniform float velocidad_y: hint_range(-0.5, 0.5) = 0.0;

void fragment() {
	vec2 uv = UV;
	uv.x += velocidad_x * TIME;
	uv.y += velocidad_y * TIME;
	uv = fract(uv);
	COLOR = texture(TEXTURE, uv);
}
