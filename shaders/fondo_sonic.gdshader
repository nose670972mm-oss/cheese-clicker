shader_type canvas_item;
render_mode unshaded;

uniform int calidad : hint_range(0, 2) = 2;
uniform bool modo_pixel = true;
uniform float tamano_pixel : hint_range(1.0, 8.0) = 3.0;
uniform float hora_dia : hint_range(0.0, 1.0) = 0.0; // 0.0 = dia, 0.5 = atardecer, 1.0 = noche
uniform float altura_horizonte : hint_range(0.25, 1.0) = 0.72;
uniform float velocidad_nubes : hint_range(0.0, 2.0) = 0.35;

uniform bool mostrar_sol = true;
uniform vec2 pos_sol = vec2(0.76, 0.24);
uniform bool mostrar_nubes_horizonte = true;
uniform float niveles_dither : hint_range(6.0, 32.0) = 14.0;
uniform vec2 tamano_nodo = vec2(1024.0, 768.0); // sonic_runner.gd lo actualiza solo

varying flat vec4 v_c_arriba;      // rgb = color, a = factor_noche
varying flat vec4 v_c_medio;       // rgb = color, a = es_luna
varying flat vec4 v_c_horiz;       // rgb = color, a = halo_intensidad
varying flat vec4 v_c_halo;        // rgb = color, a = inv_niveles_dither
varying flat vec4 v_c_sol;         // rgb = color, a = cos(rot_rayos)
varying flat vec4 v_c_n_luz;       // rgb = color, a = sin(rot_rayos)
varying flat vec4 v_c_n_base;      // rgb = color, a = aspecto
varying flat vec4 v_c_n_som;       // rgb = color, a = inv_altura_horizonte
varying flat vec4 v_desplaz_nubes; // x=horizonte, y=lejos, z=media, w=cerca
varying flat vec4 v_grid_info;     // xy = tam_px / px, zw = px / tam_px
varying flat vec4 v_nube_y;        // x=cerca, y=media, z=lejos, w=altura_horizonte-0.050

vec2 hash2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float bayer4(vec2 p) {
	vec2 b1 = fract(p * 0.5);
	vec2 b2 = fract(floor(p * 0.5) * 0.5);
	return fract(b2.x + b2.y * 1.5) * 0.25 + fract(b1.x + b1.y * 1.5);
}

// Devuelve vec2(alpha, tono): 0 = base, 1 = luz, 2 = sombra (sin divisiones ni vec3)
vec2 evaluar_nube_capa(
	vec2 uv,
	float aspecto,
	float y_base,
	float ancho_celda,
	float inv_ancho,
	float desplaz,
	float semilla,
	float inv_min,
	float inv_max,
	float prob_hueco,
	bool es_pixel
) {
	float qx = (uv.x * aspecto + desplaz) * inv_ancho;
	float cell_id = floor(qx);
	float fx = fract(qx);

	vec2 r = hash2(vec2(cell_id, semilla));
	if (r.x < prob_hueco) {
		return vec2(0.0);
	}

	float lx = ((0.5 + (r.x - 0.5) * 0.22) - fx) * ancho_celda;
	float ly = uv.y - (y_base + (r.y - 0.5) * 0.06);

	float inv_tam = mix(inv_min, inv_max, fract(r.x * 5.17));
	vec2 d = vec2(lx, ly) * inv_tam;

	float lim_x = es_pixel ? 0.102 : 0.108;
	float lim_sup = es_pixel ? -0.070 : -0.076;
	float lim_inf = es_pixel ? 0.022 : 0.027;
	if (abs(d.x) > lim_x || d.y < lim_sup || d.y > lim_inf) {
		return vec2(0.0);
	}

	vec2 p1 = d - vec2(0.0, -0.022);
	vec2 p2 = d - vec2(-0.048, -0.004);
	vec2 p3 = d - vec2(0.046, -0.002);
	vec2 p4 = d - vec2(-0.080, 0.010);
	vec2 p5 = d - vec2(0.080, 0.010);

	float k = min(
		min(dot(p1, p1) * 434.0278, dot(p2, p2) * 865.0519),
		min(dot(p3, p3) * 771.6049, min(dot(p4, p4), dot(p5, p5)) * 2066.1157)
	);

	float alpha = es_pixel
		? step(k, 1.0)
		: (1.0 - smoothstep(0.84, 1.16, k)) * smoothstep(0.027, 0.018, d.y);

	if (alpha <= 0.001) {
		return vec2(0.0);
	}

	float tono = 0.0;
	if (d.y < -0.026) {
		tono = 1.0;
	} else if (d.y > 0.003) {
		tono = 2.0;
	}
	return vec2(alpha, tono);
}

vec3 color_tono_nube(float tono, vec3 c_luz, vec3 c_base, vec3 c_som) {
	if (tono > 1.5) {
		return c_som;
	} else if (tono > 0.5) {
		return c_luz;
	}
	return c_base;
}

void vertex() {
	vec2 escala_nodo = vec2(length(MODEL_MATRIX[0].xy), length(MODEL_MATRIX[1].xy));
	float px = max(tamano_pixel, 1.0);
	vec2 base_tam = (tamano_nodo.x > 1.0 && tamano_nodo.y > 1.0) ? tamano_nodo : vec2(1024.0, 768.0);
	vec2 tam_px = max(base_tam * escala_nodo, vec2(px));
	float aspecto = tam_px.x / tam_px.y;
	v_grid_info = vec4(tam_px / px, px / tam_px);

	float dia_a_tarde = smoothstep(0.0, 0.5, hora_dia);
	float tarde_a_noche = smoothstep(0.5, 1.0, hora_dia);
	float factor_noche = smoothstep(0.32, 0.85, hora_dia);
	float es_luna = smoothstep(0.45, 0.72, hora_dia);
	float halo_int = mix(0.28, 0.18, tarde_a_noche);
	float inv_dither = 1.0 / max(niveles_dither, 1.0);
	float inv_horiz = 1.0 / max(altura_horizonte, 0.05);

	vec3 c_arr = mix(mix(vec3(0.11, 0.39, 0.88), vec3(0.20, 0.14, 0.45), dia_a_tarde), vec3(0.03, 0.05, 0.18), tarde_a_noche);
	vec3 c_med = mix(mix(vec3(0.28, 0.68, 0.98), vec3(0.92, 0.36, 0.42), dia_a_tarde), vec3(0.08, 0.14, 0.35), tarde_a_noche);
	vec3 c_hor = mix(mix(vec3(0.76, 0.95, 1.00), vec3(1.00, 0.78, 0.34), dia_a_tarde), vec3(0.18, 0.28, 0.48), tarde_a_noche);

	vec3 c_hal = mix(mix(vec3(1.0, 0.95, 0.72), vec3(1.0, 0.58, 0.28), dia_a_tarde), vec3(0.55, 0.74, 1.0), tarde_a_noche);
	vec3 c_sl = mix(vec3(1.0, 0.98, 0.82), vec3(1.0, 0.82, 0.40), dia_a_tarde);

	vec3 c_nl = mix(mix(vec3(1.00, 1.00, 1.00), vec3(1.00, 0.88, 0.62), dia_a_tarde), vec3(0.46, 0.56, 0.80), tarde_a_noche);
	vec3 c_nb = mix(mix(vec3(0.92, 0.96, 1.00), vec3(0.98, 0.62, 0.52), dia_a_tarde), vec3(0.28, 0.36, 0.60), tarde_a_noche);
	vec3 c_ns = mix(mix(vec3(0.66, 0.80, 0.96), vec3(0.56, 0.30, 0.54), dia_a_tarde), vec3(0.14, 0.19, 0.38), tarde_a_noche);

	float ang_ray = TIME * 0.22;
	v_c_arriba = vec4(c_arr, factor_noche);
	v_c_medio = vec4(c_med, es_luna);
	v_c_horiz = vec4(c_hor, halo_int);
	v_c_halo = vec4(c_hal, inv_dither);
	v_c_sol = vec4(c_sl, cos(ang_ray));
	v_c_n_luz = vec4(c_nl, sin(ang_ray));
	v_c_n_base = vec4(c_nb, aspecto);
	v_c_n_som = vec4(c_ns, inv_horiz);

	float t_n = TIME * velocidad_nubes;
	v_desplaz_nubes = vec4(t_n * 0.04, t_n * 0.055, t_n * 0.11, t_n * 0.18);
	v_nube_y = vec4(altura_horizonte * 0.22, altura_horizonte * 0.44, altura_horizonte * 0.66, altura_horizonte - 0.050);
}

void fragment() {
	vec2 coord_pix = floor(UV * v_grid_info.xy);
	vec2 uv = modo_pixel ? (coord_pix + 0.5) * v_grid_info.zw : UV;
	float aspecto = v_c_n_base.a;

	float alpha_base = COLOR.a;
	vec3 c_horiz = v_c_horiz.rgb;
	vec3 c_n_luz = v_c_n_luz.rgb;
	vec3 c_n_base = v_c_n_base.rgb;
	vec3 c_n_som = v_c_n_som.rgb;

	vec3 acc_rgb = vec3(0.0);
	float acc_a = 0.0;

	// Capa 1: Nubes cercanas (ramas por franja horizontal = optimas en TeraScale-2)
	if (calidad >= 2 && abs(uv.y - v_nube_y.x + 0.032) < 0.105) {
		vec2 n_cerca = evaluar_nube_capa(
			uv, aspecto, v_nube_y.x, 0.68, 1.4705882, v_desplaz_nubes.w,
			73.0, 1.0504202, 0.7440476, 0.48, modo_pixel
		);
		if (n_cerca.x > 0.0) {
			acc_rgb = color_tono_nube(n_cerca.y, c_n_luz, c_n_base, c_n_som) * n_cerca.x;
			acc_a = n_cerca.x;
		}
	}

	// Capa 2: Nubes medias
	if (acc_a < 0.999 && abs(uv.y - v_nube_y.y + 0.028) < 0.092) {
		vec2 n_media = evaluar_nube_capa(
			uv, aspecto, v_nube_y.y, 0.52, 1.9230769, v_desplaz_nubes.z,
			37.0, 1.2383901, 0.8771930, 0.35, modo_pixel
		);
		if (n_media.x > 0.0) {
			float resto = 1.0 - acc_a;
			acc_rgb += resto * n_media.x * color_tono_nube(n_media.y, c_n_luz, c_n_base, c_n_som);
			acc_a += resto * n_media.x;
		}
	}

	// Capa 3: Nubes lejanas (mezcla con horizonte solo cuando si toca una nube)
	if (calidad >= 1 && acc_a < 0.999 && abs(uv.y - v_nube_y.z + 0.019) < 0.071) {
		vec2 n_lejos = evaluar_nube_capa(
			uv, aspecto, v_nube_y.z, 0.38, 2.6315789, v_desplaz_nubes.y,
			11.0, 1.8099548, 1.2820513, 0.30, modo_pixel
		);
		if (n_lejos.x > 0.0) {
			vec3 c_l = color_tono_nube(n_lejos.y, c_n_luz, c_n_base, c_n_som);
			float mix_h = (n_lejos.y > 1.5) ? 0.30 : ((n_lejos.y > 0.5) ? 0.25 : 0.32);
			c_l = mix(c_l, c_horiz, mix_h);
			float resto = 1.0 - acc_a;
			acc_rgb += resto * n_lejos.x * c_l;
			acc_a += resto * n_lejos.x;
		}
	}

	// Banco de nubes en el horizonte (sin sin(), ondas triangulares)
	if (mostrar_nubes_horizonte && calidad >= 2 && acc_a < 0.999 && uv.y >= v_nube_y.w - 0.058) {
		vec3 c_banco;
		float en_banco;
		if (uv.y >= v_nube_y.w + 0.020) {
			en_banco = 1.0;
			c_banco = mix(c_n_base, c_horiz, 0.35);
		} else {
			float qx_h = uv.x * aspecto * 0.65 + v_desplaz_nubes.x * 0.3;
			float w1 = abs(fract(qx_h) - 0.5) * 2.0;
			float w2 = abs(fract(qx_h * 2.47 + 0.21) - 0.5) * 2.0;
			float cresta = v_nube_y.w - w1 * 0.036 - w2 * 0.018;
			en_banco = modo_pixel ? step(cresta, uv.y) : smoothstep(cresta - 0.004, cresta + 0.004, uv.y);
			float es_borde_luz = 1.0 - smoothstep(0.0, 0.020, uv.y - cresta);
			c_banco = mix(mix(c_n_base, c_n_luz, es_borde_luz * 0.65), c_horiz, 0.35);
		}
		if (en_banco > 0.001) {
			float resto = 1.0 - acc_a;
			acc_rgb += resto * en_banco * c_banco;
			acc_a += resto * en_banco;
		}
	}

	vec3 col = acc_rgb;
	if (acc_a < 0.999) {
		float factor_noche = v_c_arriba.a;
		float es_luna = v_c_medio.a;
		float halo_int = v_c_horiz.a;
		float inv_dither = v_c_halo.a;
		vec3 c_halo = v_c_halo.rgb;

		float t = clamp(uv.y * v_c_n_som.a, 0.0, 1.0);
		vec3 sky = mix(v_c_arriba.rgb, v_c_medio.rgb, smoothstep(0.0, 0.58, t));
		sky = mix(sky, c_horiz, smoothstep(0.48, 1.0, t));

		vec2 p_sol = (uv - pos_sol) * vec2(aspecto, 1.0);
		float d2_sol = dot(p_sol, p_sol);
		bool cerca_sol = mostrar_sol && d2_sol < 0.1296;

		if (cerca_sol) {
			float halo = max(1.0 - d2_sol * 7.716049, 0.0);
			sky += c_halo * (halo * halo * halo_int);

			if (calidad >= 2 && factor_noche < 0.8) {
				vec2 u = p_sol * inversesqrt(max(d2_sol, 0.000001));
				vec2 u2 = vec2(u.x * u.x - u.y * u.y, 2.0 * u.x * u.y);
				vec2 u4 = vec2(u2.x * u2.x - u2.y * u2.y, 2.0 * u2.x * u2.y);
				float sin8 = 2.0 * u4.x * u4.y;
				float cos8 = u4.x * u4.x - u4.y * u4.y;
				float onda = (sin8 * v_c_sol.a + cos8 * v_c_n_luz.a) * 0.5 + 0.5;
				float rayos = onda * onda * onda;
				float intensidad_rayos = rayos * halo * (1.0 - factor_noche);
				sky += c_halo * (intensidad_rayos * 0.16);
			}
		}

		if (modo_pixel && calidad >= 1) {
			sky = floor(clamp(sky * niveles_dither + (bayer4(coord_pix) - 0.5), 0.0, niveles_dither)) * inv_dither;
		}

		if (factor_noche > 0.01 && calidad >= 1 && uv.y < altura_horizonte) {
			vec2 rejilla_est = vec2(uv.x * aspecto, uv.y) * 26.0;
			vec2 sr = hash2(floor(rejilla_est));
			if (sr.x > 0.68) {
				vec2 sp = vec2(fract(sr.x * 13.7), fract(sr.y * 19.3)) * 0.56 + 0.22;
				vec2 diff_st = fract(rejilla_est) - sp;
				float d2_st = dot(diff_st, diff_st);
				float tam_st = mix(0.055, 0.10, fract(sr.x * 7.3));
				float r2_max = modo_pixel ? (tam_st * tam_st) : (tam_st * tam_st * 1.96);
				if (d2_st < r2_max) {
					float estrella = modo_pixel ? 1.0 : (1.0 - smoothstep(tam_st * tam_st * 0.25, r2_max, d2_st));
					float parpadeo = 0.55 + 0.45 * sin(TIME * (1.6 + sr.y * 2.4) + sr.x * 25.0);
					float desvanecer = 1.0 - smoothstep(altura_horizonte - 0.28, altura_horizonte, uv.y);
					vec3 c_est = mix(vec3(1.0, 0.96, 0.85), vec3(0.75, 0.88, 1.0), sr.y);
					sky = mix(sky, c_est, estrella * parpadeo * desvanecer * factor_noche);
				}
			}
		}

		if (cerca_sol && d2_sol < 0.0044) {
			float disco_sol = modo_pixel ? step(d2_sol, 0.004096) : (1.0 - smoothstep(0.0036, 0.004356, d2_sol));
			vec2 p_mord = p_sol - vec2(0.024, -0.016);
			float d2_mord = dot(p_mord, p_mord);
			float luna = modo_pixel
				? (step(d2_sol, 0.0036) * step(0.002304, d2_mord))
				: ((1.0 - smoothstep(0.003136, 0.003844, d2_sol)) * smoothstep(0.002025, 0.002601, d2_mord));
			sky = mix(sky, v_c_sol.rgb, disco_sol * (1.0 - es_luna));
			sky = mix(sky, vec3(0.95, 0.97, 1.0), luna * es_luna);
		}

		col = acc_rgb + (1.0 - acc_a) * sky;
	}

	COLOR = vec4(col, alpha_base);
}
