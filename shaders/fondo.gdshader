shader_type canvas_item;

uniform vec4 color_base : source_color = vec4(0.96, 0.84, 0.45, 1.0);
uniform vec4 color_sombra_derretida : source_color = vec4(0.86, 0.68, 0.24, 1.0);
uniform vec4 color_brillo_fundido : source_color = vec4(1.0, 0.94, 0.72, 1.0);
uniform vec4 color_agujero : source_color = vec4(0.76, 0.56, 0.16, 1.0);
uniform vec4 color_borde_agujero : source_color = vec4(0.65, 0.45, 0.10, 1.0);

uniform float velocidad_caida : hint_range(0.05, 1.0) = 0.18;
uniform float cantidad_gotas : hint_range(2.0, 15.0) = 6.5;
uniform float viscosidad : hint_range(0.1, 1.5) = 0.65;
uniform float escala_agujeros : hint_range(2.0, 10.0) = 4.8;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453123);
}

// Función de gotas viscosas cayendo a distintas velocidades
float flujo_derretido(vec2 uv, float t) {
	float onda1 = sin(uv.x * cantidad_gotas + sin(uv.x * 2.3 + t * 0.7) * 1.5);
	float onda2 = cos(uv.x * (cantidad_gotas * 1.7) - t * 0.5) * 0.45;
	float goteo = (onda1 + onda2) * viscosidad;
	return uv.y - t + goteo * 0.22;
}

void fragment() {
	vec2 resolucion = 1.0 / SCREEN_PIXEL_SIZE;
	float aspecto = resolucion.x / resolucion.y;
	vec2 uv = UV;
	uv.x *= aspecto;

	float t = TIME * velocidad_caida;

	// 1. Deformación vertical tipo queso fundido escurriendo hacia abajo
	float y_derretida = flujo_derretido(uv, t);
	float estiramiento_x = sin(y_derretida * 6.0 + uv.x * 3.0) * 0.035;
	vec2 uv_queso = vec2(uv.x + estiramiento_x, y_derretida);

	// 2. Capas de queso fundido espeso (sombra, base y brillos)
	float capa_liquida = sin(uv_queso.y * 9.0 + sin(uv_queso.x * 5.0) * 1.4) * 0.5 + 0.5;
	vec4 col = mix(color_sombra_derretida, color_base, smoothstep(0.2, 0.8, capa_liquida));

	// Reflejos brillantes de queso caliente en los bordes de las gotas
	float brillo = smoothstep(0.78, 0.96, capa_liquida);
	col = mix(col, color_brillo_fundido, brillo * 0.45);

	// 3. Agujeros de queso estirados verticalmente por la gravedad
	vec2 p = uv_queso * vec2(escala_agujeros, escala_agujeros * 0.72);
	vec2 id_celda = floor(p);
	vec2 pos_local = fract(p);

	float dist_minima = 8.0;
	float radio_agujero = 0.22;

	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 vecino = vec2(float(x), float(y));
			vec2 semilla = hash2(id_celda + vecino);

			// Cada burbuja/agujero se desliza ligeramente y se deforma al caer
			vec2 desplazamiento = 0.5 + 0.28 * vec2(
				sin(t * 1.2 + semilla.x * 6.28),
				cos(t * 1.5 + semilla.y * 6.28)
			);
			vec2 diff = vecino + desplazamiento - pos_local;
			// Estira la distancia en Y para que los agujeros parezcan gotas alargadas
			diff.y *= 0.82;
			float d = length(diff);

			if (d < dist_minima) {
				dist_minima = d;
				radio_agujero = mix(0.12, 0.30, semilla.x) + sin(t * 2.5 + semilla.y * 6.28) * 0.02;
			}
		}
	}

	float interior = 1.0 - smoothstep(radio_agujero - 0.025, radio_agujero, dist_minima);
	float borde = 1.0 - smoothstep(radio_agujero, radio_agujero + 0.04, dist_minima);

	col = mix(col, color_borde_agujero, borde * 0.6);
	col = mix(col, color_agujero, interior);

	// 4. Viñeta cálida suave en las esquinas
	vec2 centro = UV - 0.5;
	float vineta = 1.0 - dot(centro, centro) * 0.4;
	col.rgb *= clamp(vineta, 0.75, 1.0);

	COLOR = col;
}
