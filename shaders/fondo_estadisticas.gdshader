shader_type canvas_item;

uniform int calidad : hint_range(0, 2) = 2;
uniform vec4 color_base : source_color = vec4(0.16, 0.22, 0.32, 1.0);
uniform vec4 color_centro : source_color = vec4(0.24, 0.34, 0.48, 1.0);
uniform vec4 color_linea_grid : source_color = vec4(1.0, 0.85, 0.30, 0.12);
uniform vec4 color_queso_sutil : source_color = vec4(1.0, 0.82, 0.24, 0.08);

void fragment() {
	float aspecto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 centro = (UV - 0.5) * vec2(aspecto, 1.0);
	float dist = length(centro);
	
	vec3 col = mix(color_centro.rgb, color_base.rgb, smoothstep(0.0, 0.9, dist));
	
	// Cuadrícula técnica de laboratorio quesero
	vec2 uv_grid = vec2(UV.x * aspecto, UV.y) * 14.0 + vec2(TIME * 0.08, TIME * 0.05);
	vec2 g = abs(fract(uv_grid) - 0.5);
	float linea = smoothstep(0.47, 0.495, max(g.x, g.y));
	col = mix(col, color_linea_grid.rgb, linea * color_linea_grid.a);
	
	// Círculos de queso translúcidos flotando en calidad Media/Alta
	if (calidad >= 1) {
		vec2 p = vec2(UV.x * aspecto, UV.y) * 3.5 - vec2(TIME * 0.05, TIME * 0.04);
		vec2 f = fract(p) - 0.5;
		float d = length(f);
		float aro = (1.0 - smoothstep(0.26, 0.28, d)) * smoothstep(0.20, 0.22, d);
		col = mix(col, color_queso_sutil.rgb, aro * color_queso_sutil.a * 2.0);
	}
	
	col *= clamp(1.0 - dist * 0.38, 0.70, 1.0);
	COLOR = vec4(col, 1.0);
}
