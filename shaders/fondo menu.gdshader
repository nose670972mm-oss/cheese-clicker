shader_type canvas_item;

uniform int calidad : hint_range(0, 2) = 2;
uniform vec4 color_queso : source_color = vec4(1.0, 0.79, 0.16, 1.0);
uniform vec4 color_sombra_hueco : source_color = vec4(0.88, 0.54, 0.05, 1.0);
uniform vec4 color_fondo_hueco : source_color = vec4(0.96, 0.67, 0.10, 1.0);
uniform vec4 color_rayo_sutil : source_color = vec4(1.0, 0.94, 0.55, 0.16);

uniform float escala_patron : hint_range(2.0, 8.0) = 3.6;
uniform float velocidad_movimiento : hint_range(0.0, 0.3) = 0.07;
uniform vec2 direccion_sombra = vec2(0.045, 0.055);

vec2 hash2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

vec3 dibujar_agujero(vec3 col_actual, vec2 uv_celda, vec2 id, float prob, float r_min, float r_max) {
	vec2 rnd = hash2(id);
	if (rnd.x < prob) {
		return col_actual;
	}
	vec2 centro = 0.5 + (rnd - 0.5) * 0.34;
	float radio = mix(r_min, r_max, fract(rnd.y * 7.13));
	vec2 diff = uv_celda - centro;
	float d2 = dot(diff, diff);
	float r2 = radio * radio;

	if (d2 < r2) {
		vec2 diff_int = diff - direccion_sombra * (radio * 3.1);
		float d2_int = dot(diff_int, diff_int);
		vec3 hueco = (d2_int < r2 * 0.88) ? color_fondo_hueco.rgb : color_sombra_hueco.rgb;
		float borde_suave = 1.0 - smoothstep(r2 * 0.82, r2, d2);
		col_actual = mix(col_actual, hueco, borde_suave);
	}
	return col_actual;
}

void fragment() {
	float aspecto = SCREEN_PIXEL_SIZE.y / max(SCREEN_PIXEL_SIZE.x, 0.00001);
	vec2 uv_asp = vec2(UV.x * aspecto, UV.y);
	vec2 centro = (UV - 0.5) * vec2(aspecto, 1.0);
	float dist_centro = length(centro);

	vec3 col = color_queso.rgb;

	// Rayos solares giratorios suaves desde el centro (sin pow(0.0) y respetando alpha)
	if (calidad >= 1) {
		float ang = atan(centro.y, centro.x) + TIME * 0.08;
		float s_rayo = max(0.0, sin(ang * 7.0));
		float rayos = s_rayo * s_rayo * s_rayo;
		float caida_centro = 1.0 - smoothstep(0.0, 0.95, dist_centro);
		col += color_rayo_sutil.rgb * (color_rayo_sutil.a * rayos * caida_centro);
	}

	// Capas de agujeros de queso en paralaje
	vec2 uv_mov = uv_asp + vec2(TIME * velocidad_movimiento, -TIME * velocidad_movimiento * 0.6);
	vec2 p1 = uv_mov * escala_patron;
	col = dibujar_agujero(col, fract(p1), floor(p1), 0.36, 0.14, 0.25);

	if (calidad >= 1) {
		vec2 p2 = (uv_mov + vec2(0.42, 0.58)) * (escala_patron * 1.55);
		col = dibujar_agujero(col, fract(p2), floor(p2) + vec2(19.0, 31.0), 0.46, 0.08, 0.15);
	}

	// Particulas doradas flotantes en calidad alta
	if (calidad == 2) {
		vec2 p_part = uv_asp * 8.0 + vec2(sin(TIME * 0.4 + uv_asp.y * 3.0) * 0.25, -TIME * 0.18);
		vec2 id_p = floor(p_part);
		vec2 rnd_p = hash2(id_p);
		if (rnd_p.x > 0.72) {
			vec2 f_p = fract(p_part) - 0.5;
			float d2_p = dot(f_p, f_p);
			if (d2_p < 0.015) {
				float parpadeo = 0.5 + 0.5 * sin(TIME * 2.5 + rnd_p.y * 20.0);
				col += vec3(1.0, 0.96, 0.65) * ((1.0 - d2_p / 0.015) * 0.35 * parpadeo);
			}
		}
	}

	// Vineta calida en bordes
	col *= clamp(1.08 - dist_centro * 0.35, 0.72, 1.05);
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
