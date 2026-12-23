shader_type canvas_item;

uniform int calidad : hint_range(0, 2) = 2; // 0 = Bajo, 1 = Medio, 2 = Alto
uniform vec4 color_cheddar_claro : source_color = vec4(0.96, 0.72, 0.14, 1.0);
uniform vec4 color_cheddar_base : source_color = vec4(0.91, 0.64, 0.10, 1.0);
uniform vec4 color_sombra_hueco : source_color = vec4(0.76, 0.45, 0.04, 1.0);
uniform vec4 color_fondo_hueco : source_color = vec4(0.84, 0.54, 0.07, 1.0);
uniform vec4 color_brillo_centro : source_color = vec4(1.0, 0.89, 0.35, 1.0);

uniform float escala_patron : hint_range(2.0, 8.0) = 4.4;
uniform float velocidad_movimiento : hint_range(0.0, 0.4) = 0.07;
uniform vec2 direccion_sombra = vec2(0.045, 0.055);

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

vec3 dibujar_agujero_cheddar(vec3 col_actual, vec2 uv_celda, vec2 id, float prob, float r_min, float r_max) {
	vec2 rnd = hash2(id);
	if (rnd.x < prob) {
		return col_actual;
	}
	
	vec2 centro = 0.5 + (rnd - 0.5) * 0.34;
	float radio = mix(r_min, r_max, fract(rnd.y * 7.13));
	vec2 diff = uv_celda - centro;
	float dist = length(diff);
	
	float aa = fwidth(dist);
	float mascara_circulo = 1.0 - smoothstep(radio - aa, radio + aa, dist);
	
	if (mascara_circulo > 0.001) {
		vec2 diff_interior = diff - direccion_sombra * (radio * 3.2);
		float dist_interior = length(diff_interior);
		float radio_interior = radio * 0.95;
		float mascara_interior = 1.0 - smoothstep(radio_interior - aa, radio_interior + aa, dist_interior);
		
		vec3 color_hueco = mix(color_sombra_hueco.rgb, color_fondo_hueco.rgb, mascara_interior);
		col_actual = mix(col_actual, color_hueco, mascara_circulo);
	}
	
	return col_actual;
}

void fragment() {
	float aspecto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 centro_pantalla = (UV - 0.5) * vec2(aspecto, 1.0);
	float dist_centro = length(centro_pantalla);
	
	// 1. Base Cheddar con franjas diagonales muy sutiles (diferencia visual clara respecto al menú)
	vec2 uv_mov = vec2(UV.x * aspecto, UV.y) + vec2(-TIME * velocidad_movimiento, TIME * velocidad_movimiento * 0.65);
	float franja = smoothstep(0.45, 0.55, sin((uv_mov.x + uv_mov.y) * 9.0) * 0.5 + 0.5);
	vec3 col = mix(color_cheddar_base.rgb, color_cheddar_claro.rgb, franja * 0.45);
	
	// Foco cálido detrás de la rueda de queso central
	col = mix(col, color_brillo_centro.rgb, (1.0 - smoothstep(0.0, 0.65, dist_centro)) * 0.35);
	
	// 2. Agujeros vectoriales en movimiento diagonal opuesto al del menú
	vec2 p1 = uv_mov * escala_patron;
	col = dibujar_agujero_cheddar(col, fract(p1), floor(p1), 0.38, 0.13, 0.24);
	
	if (calidad >= 1) {
		vec2 p2 = (uv_mov + vec2(0.48, 0.52)) * (escala_patron * 1.5);
		col = dibujar_agujero_cheddar(col, fract(p2), floor(p2) + vec2(17.0, 23.0), 0.48, 0.08, 0.15);
	}
	
	if (calidad == 2) {
		vec2 p3 = (uv_mov + vec2(0.21, 0.79)) * (escala_patron * 2.4);
		col = dibujar_agujero_cheddar(col, fract(p3), floor(p3) + vec2(37.0, 11.0), 0.58, 0.05, 0.10);
	}
	
	// Viñeta suave en los bordes para enmarcar la tienda y el HUD
	col *= clamp(1.0 - dist_centro * 0.32, 0.74, 1.0);
	
	COLOR = vec4(col, 1.0);
}
