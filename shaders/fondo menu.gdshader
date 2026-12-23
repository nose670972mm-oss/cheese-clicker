shader_type canvas_item;

uniform int calidad : hint_range(0, 2) = 2; // 0 = Bajo, 1 = Medio, 2 = Alto
uniform vec4 color_queso : source_color = vec4(1.0, 0.79, 0.16, 1.0);       // Amarillo queso limpio (#FFCA28)
uniform vec4 color_sombra_hueco : source_color = vec4(0.90, 0.56, 0.06, 1.0); // Naranja tostado de la medialuna (#E68F0F)
uniform vec4 color_fondo_hueco : source_color = vec4(0.97, 0.68, 0.11, 1.0);  // Interior cálido del agujero (#F7AD1C)
uniform vec4 color_rayo_sutil : source_color = vec4(1.0, 0.90, 0.45, 0.12);

uniform float escala_patron : hint_range(2.0, 8.0) = 3.6;
uniform float velocidad_movimiento : hint_range(0.0, 0.4) = 0.06;
uniform vec2 direccion_sombra = vec2(0.045, 0.055); // Desplazamiento de la medialuna interna

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// Dibuja un agujero vectorial limpio con medialuna de profundidad estilo ilustración
vec3 dibujar_agujero_vectorial(vec3 col_actual, vec2 uv_celda, vec2 id, float prob, float r_min, float r_max) {
	vec2 rnd = hash2(id);
	if (rnd.x < prob) {
		return col_actual;
	}
	
	vec2 centro = 0.5 + (rnd - 0.5) * 0.36;
	float radio = mix(r_min, r_max, fract(rnd.y * 7.13));
	
	vec2 diff = uv_celda - centro;
	float dist = length(diff);
	
	// Antialiasing suave de 1 píxel para bordes vectoriales nítidos
	float aa = fwidth(dist);
	float mascara_circulo = 1.0 - smoothstep(radio - aa, radio + aa, dist);
	
	if (mascara_circulo > 0.001) {
		// Segundo círculo desplazado hacia abajo-derecha para recortar la medialuna superior-izquierda
		vec2 diff_interior = diff - direccion_sombra * (radio * 3.2);
		float dist_interior = length(diff_interior);
		float radio_interior = radio * 0.96;
		float mascara_interior = 1.0 - smoothstep(radio_interior - aa, radio_interior + aa, dist_interior);
		
		// Mezcla: borde medialuna (color_sombra_hueco) + interior plano (color_fondo_hueco)
		vec3 color_hueco = mix(color_sombra_hueco.rgb, color_fondo_hueco.rgb, mascara_interior);
		col_actual = mix(col_actual, color_hueco, mascara_circulo);
	}
	
	return col_actual;
}

void fragment() {
	float aspecto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 centro_pantalla = (UV - 0.5) * vec2(aspecto, 1.0);
	
	vec2 uv_mov = vec2(UV.x * aspecto, UV.y) + vec2(TIME * velocidad_movimiento, TIME * velocidad_movimiento * 0.5);
	vec3 col = color_queso.rgb;
	
	// Rayos sutiles en Calidad Alta (2)
	if (calidad == 2) {
		float ang = atan(centro_pantalla.y, centro_pantalla.x) + TIME * 0.05;
		float rayos = smoothstep(0.35, 0.65, sin(ang * 14.0) * 0.5 + 0.5);
		col = mix(col, color_rayo_sutil.rgb, rayos * color_rayo_sutil.a);
	}
	
	// Capa 1: Agujeros grandes (siempre activos en Bajo, Medio y Alto)
	vec2 p1 = uv_mov * escala_patron;
	col = dibujar_agujero_vectorial(col, fract(p1), floor(p1), 0.35, 0.14, 0.26);
	
	// Capa 2: Agujeros medianos intercalados (activos en Medio y Alto)
	if (calidad >= 1) {
		vec2 p2 = (uv_mov + vec2(0.53, 0.47)) * (escala_patron * 1.45);
		col = dibujar_agujero_vectorial(col, fract(p2), floor(p2) + vec2(19.0, 7.0), 0.45, 0.09, 0.17);
	}
	
	// Capa 3: Puntitos pequeños de detalle (activos en Alto)
	if (calidad == 2) {
		vec2 p3 = (uv_mov + vec2(0.27, 0.81)) * (escala_patron * 2.3);
		col = dibujar_agujero_vectorial(col, fract(p3), floor(p3) + vec2(43.0, 31.0), 0.55, 0.06, 0.11);
	}
	
	COLOR = vec4(col, 1.0);
}
