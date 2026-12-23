shader_type canvas_item;

uniform vec4 color_queso_centro : source_color = vec4(0.99, 0.85, 0.30, 1.0);
uniform vec4 color_queso_borde : source_color = vec4(0.91, 0.68, 0.14, 1.0);
uniform vec4 color_agujero_pared : source_color = vec4(0.76, 0.51, 0.08, 1.0);
uniform vec4 color_agujero_fondo : source_color = vec4(0.56, 0.34, 0.03, 1.0);
uniform vec4 color_filo_luz : source_color = vec4(1.0, 0.96, 0.72, 1.0);
uniform vec4 color_rayos : source_color = vec4(1.0, 0.97, 0.80, 0.18);

uniform float escala_agujeros : hint_range(2.0, 8.0) = 3.8;
uniform float velocidad_movimiento : hint_range(0.0, 0.4) = 0.07;
uniform float velocidad_rayos : hint_range(-0.5, 0.5) = 0.08;
uniform float cantidad_rayos : hint_range(8.0, 24.0) = 16.0;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

void fragment() {
	float aspecto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 uv = UV;
	vec2 centro = (uv - 0.5) * vec2(aspecto, 1.0);
	float dist_centro = length(centro);
	
	// 1. Base de queso Emmental con degradado radial luminoso
	vec3 col = mix(color_queso_centro.rgb, color_queso_borde.rgb, smoothstep(0.0, 0.85, dist_centro));
	
	// 2. Rayos cálidos emanando desde detrás del título y queso
	float angulo = atan(centro.y, centro.x) + TIME * velocidad_rayos;
	float rayos = smoothstep(0.32, 0.68, sin(angulo * cantidad_rayos) * 0.5 + 0.5);
	col = mix(col, color_rayos.rgb, rayos * color_rayos.a * (1.0 - dist_centro * 0.5));
	
	// 3. Agujeros grandes de queso suizo con pared interior 3D
	vec2 uv_desplazada = vec2(uv.x * aspecto, uv.y) + vec2(TIME * velocidad_movimiento, TIME * velocidad_movimiento * 0.5);
	vec2 grid = uv_desplazada * escala_agujeros;
	vec2 id = floor(grid);
	vec2 f = fract(grid);
	
	float min_dist_sq = 8.0;
	float radio = 0.22;
	vec2 diff_centro = vec2(0.0);
	
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 vecino = vec2(float(x), float(y));
			vec2 rnd = hash2(id + vecino);
			
			if (rnd.y > 0.38) {
				vec2 pos = 0.5 + 0.24 * (rnd - 0.5);
				vec2 diff = vecino + pos - f;
				float d_sq = dot(diff, diff);
				if (d_sq < min_dist_sq) {
					min_dist_sq = d_sq;
					diff_centro = diff;
					radio = mix(0.14, 0.31, rnd.x);
				}
			}
		}
	}
	
	float min_dist = sqrt(min_dist_sq);
	float dentro = 1.0 - smoothstep(radio - 0.015, radio, min_dist);
	float profundidad = clamp(1.0 - (min_dist / max(radio, 0.001)), 0.0, 1.0);
	
	// Bisel exterior del agujero (filo brillante abajo, sombra arriba)
	float anillo = smoothstep(radio - 0.015, radio + 0.01, min_dist) * (1.0 - smoothstep(radio + 0.01, radio + 0.038, min_dist));
	float luz_dir = clamp(diff_centro.y * 3.8, 0.0, 1.0);
	col = mix(col, color_filo_luz.rgb, anillo * luz_dir * 0.85);
	col = mix(col, color_agujero_pared.rgb, anillo * (1.0 - luz_dir) * 0.7);
	
	// Interior cóncavo en 2 niveles (pared curva + fondo profundo)
	vec3 interior = mix(color_agujero_pared.rgb, color_agujero_fondo.rgb, smoothstep(0.15, 0.75, profundidad));
	col = mix(col, interior, dentro * 0.95);
	
	// 4. Viñeta tostada suave en las esquinas
	col *= clamp(1.0 - dist_centro * 0.38, 0.70, 1.0);
	
	COLOR = vec4(col, 1.0);
}
