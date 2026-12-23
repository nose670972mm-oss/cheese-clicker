shader_type canvas_item;

uniform vec4 color_queso_brillante : source_color = vec4(1.0, 0.85, 0.25, 1.0);
uniform vec4 color_queso_base : source_color = vec4(0.92, 0.67, 0.14, 1.0);
uniform vec4 color_queso_profundo : source_color = vec4(0.74, 0.45, 0.06, 1.0);
uniform vec4 color_brillo_humedo : source_color = vec4(1.0, 0.98, 0.85, 1.0);
uniform vec4 color_agujero_oscuro : source_color = vec4(0.48, 0.26, 0.03, 1.0);

uniform float velocidad : hint_range(0.05, 1.0) = 0.22;
uniform float escala_gotas : hint_range(2.0, 10.0) = 4.5;
uniform float viscosidad : hint_range(0.2, 2.5) = 1.25;
uniform float contraste_caricatura : hint_range(0.0, 1.0) = 0.45;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453123);
}

// Simula lenguas de queso espeso con gotas colgantes e hilos viscosos
float mapa_queso_derretido(vec2 uv, float t) {
	// Onda principal de gotas gruesas que caen a ritmos distintos
	float x1 = uv.x * escala_gotas;
	float gota1 = sin(x1 + sin(x1 * 0.5 + t * 0.8) * 2.0) * 0.55;
	float gota2 = sin(x1 * 2.3 - t * 0.6 + cos(uv.y * 3.0)) * 0.28;
	float hilo_fino = pow(abs(sin(x1 * 1.5 + t * 0.3)), 3.0) * 0.35;
	
	float deformacion_y = (gota1 + gota2 + hilo_fino) * viscosidad;
	float y_fluida = (uv.y - t * 1.3) * 3.2 + deformacion_y;
	
	// Crea pliegues de cascada superpuestos
	float cascada = sin(y_fluida + sin(x1 * 0.8 + y_fluida * 0.5) * 1.1);
	
	// Segunda capa más lenta por debajo para dar sensación de grosor
	float y_fondo = (uv.y - t * 0.75) * 2.1 - deformacion_y * 0.5;
	float capa_base = cos(y_fondo + cos(x1 * 1.2) * 0.9) * 0.45;
	
	return clamp((cascada * 0.5 + 0.5) * 0.72 + (capa_base * 0.5 + 0.5) * 0.28, 0.0, 1.0);
}

void fragment() {
	float aspecto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 uv = UV;
	uv.x *= aspecto;

	float t = TIME * velocidad;

	// 1. Relieve 3D de alta precisión para el volumen del queso fundido
	float eps = 0.0035;
	float h = mapa_queso_derretido(uv, t);
	float hx = mapa_queso_derretido(uv + vec2(eps, 0.0), t);
	float hy = mapa_queso_derretido(uv + vec2(0.0, eps), t);

	vec3 normal = normalize(vec3((h - hx) * 16.0, (h - hy) * 16.0, 1.0));
	vec3 luz = normalize(vec3(-0.35, -0.75, 0.82));
	vec3 vista = vec3(0.0, 0.0, 1.0);
	vec3 half_vec = normalize(luz + vista);

	// Iluminación mezclada (suave + toque cel-shading caricaturesco)
	float difusa = clamp(dot(normal, luz), 0.0, 1.0);
	float difusa_toon = mix(difusa, floor(difusa * 4.0) / 3.0, contraste_caricatura * 0.5);
	
	// Brillos húmedos intensos (especular principal + reflejo secundario)
	float brillo_principal = pow(max(dot(normal, half_vec), 0.0), 36.0);
	float brillo_borde = smoothstep(0.55, 0.75, brillo_principal);

	vec4 col = mix(color_queso_profundo, color_queso_base, smoothstep(0.18, 0.62, h));
	col = mix(col, color_queso_brillante, difusa_toon * 0.82);
	col = mix(col, color_brillo_humedo, brillo_principal * 0.5 + brillo_borde * 0.45);

	// 2. Arrastre de coordenadas para que los agujeros caigan y se estiren con el queso
	float arrastre_x = (h - 0.5) * 0.055;
	float arrastre_y = sin(uv.x * escala_gotas + sin(uv.x * 2.0 + t) * 1.5) * 0.14 * viscosidad;
	vec2 uv_agujeros = vec2(uv.x + arrastre_x, uv.y - t * 0.85 + arrastre_y);

	// 3. Agujeros cóncavos con interior sombreado y labio inferior iluminado
	vec2 grid = uv_agujeros * vec2(4.2, 3.1);
	vec2 id = floor(grid);
	vec2 f = fract(grid);

	float min_dist = 8.0;
	float radio_final = 0.2;
	vec2 dir_centro = vec2(0.0);

	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 vecino = vec2(float(x), float(y));
			vec2 rnd = hash2(id + vecino);

			if (rnd.y > 0.30) {
				vec2 pos = 0.5 + 0.25 * vec2(
					sin(t * 1.4 + rnd.x * 6.2831),
					cos(t * 1.8 + rnd.y * 6.2831)
				);
				vec2 diff = vecino + pos - f;
				// Forma de lágrima invertida (más ancha abajo por la gravedad)
				diff.y *= mix(0.75, 0.92, clamp(diff.y + 0.5, 0.0, 1.0));
				float d = length(diff);

				if (d < min_dist) {
					min_dist = d;
					dir_centro = diff;
					radio_final = mix(0.11, 0.27, rnd.x) + sin(t * 2.4 + rnd.y * 6.28) * 0.02;
				}
			}
		}
	}

	// Profundidad interna del agujero (gradiente hacia el fondo)
	float dentro = 1.0 - smoothstep(radio_final - 0.03, radio_final, min_dist);
	float profundidad_agujero = clamp(1.0 - (min_dist / max(radio_final, 0.001)), 0.0, 1.0);
	
	// Labio iluminado alrededor del agujero
	float labio = smoothstep(radio_final - 0.025, radio_final + 0.005, min_dist) * (1.0 - smoothstep(radio_final + 0.005, radio_final + 0.045, min_dist));
	float luz_labio = clamp(dot(normalize(vec3(dir_centro, 0.15)), luz), 0.0, 1.0);

	vec4 interior_col = mix(color_queso_profundo, color_agujero_oscuro, smoothstep(0.0, 0.7, profundidad_agujero));
	col = mix(col, mix(color_queso_profundo, color_brillo_humedo, luz_labio), labio * 0.85);
	col = mix(col, interior_col, dentro * 0.92);

	// 4. Viñeta cálida en las esquinas para enmarcar el juego
	vec2 centro_pantalla = UV - 0.5;
	float vineta = 1.0 - dot(centro_pantalla, centro_pantalla) * 0.58;
	col.rgb *= clamp(vineta, 0.62, 1.0);

	COLOR = col;
}
