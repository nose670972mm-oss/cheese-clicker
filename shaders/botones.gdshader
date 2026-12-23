shader_type canvas_item;

uniform vec4 color_queso_arriba : source_color = vec4(0.99, 0.84, 0.25, 1.0);
uniform vec4 color_queso_abajo : source_color = vec4(0.88, 0.64, 0.12, 1.0);
uniform vec4 color_agujero : source_color = vec4(0.68, 0.42, 0.05, 1.0);
uniform vec4 color_destello : source_color = vec4(1.0, 0.98, 0.85, 0.60);

uniform float escala_agujeros : hint_range(1.0, 10.0) = 3.2;
uniform float tamano_agujeros : hint_range(0.0, 0.45) = 0.25;
uniform float profundidad_huecos : hint_range(0.0, 3.0) = 1.6;
uniform float semilla_queso : hint_range(0.0, 100.0) = 15.0;
uniform float velocidad_destello : hint_range(0.0, 4.0) = 1.6;
uniform float oscuridad_de_colores_seleccionados : hint_range(0.0, 1.0) = 1.0;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)) + semilla_queso, dot(p, vec2(269.5, 183.3)) - semilla_queso);
	return fract(sin(p) * 43758.5453);
}

void fragment() {
	if (TEXTURE_PIXEL_SIZE.x < 0.5 || TEXTURE_PIXEL_SIZE.y < 0.5) {
		COLOR = texture(TEXTURE, UV) * COLOR;
	} else {
		bool esta_disabled = COLOR.a < 0.45;
		vec2 d_uv = fwidth(UV);
		float aspecto = (d_uv.y > 0.00001) ? (d_uv.y / max(d_uv.x, 0.00001)) : 3.5;
		
		vec2 b = (UV - 0.5) * 2.0;
		vec3 normal_bloque = vec3((b.x * b.x * b.x) * 0.45, (b.y * abs(b.y)) * 0.65, 1.0);
		
		vec4 col = mix(color_queso_arriba, color_queso_abajo, UV.y);
		float mascara_agujero = 0.0;
		float profundidad_interna = 0.0;
		
		if (tamano_agujeros > 0.01) {
			vec2 grid = vec2(UV.x * aspecto, UV.y) * escala_agujeros;
			vec2 id = floor(grid);
			vec2 f = fract(grid);
			
			float dist_min_sq = 8.0;
			float radio_celda = 0.2;
			vec2 diff_centro = vec2(0.0);
			
			for (int y = -1; y <= 1; y++) {
				for (int x = -1; x <= 1; x++) {
					vec2 vecino = vec2(float(x), float(y));
					vec2 rnd = hash2(id + vecino);
					
					if (rnd.y > 0.35) {
						vec2 diff = vecino + 0.5 + 0.24 * (rnd - 0.5) - f;
						float d_sq = dot(diff, diff);
						if (d_sq < dist_min_sq) {
							dist_min_sq = d_sq;
							diff_centro = diff;
							radio_celda = tamano_agujeros * mix(0.6, 1.25, rnd.x);
						}
					}
				}
			}
			
			float dist_min = sqrt(dist_min_sq);
			float borde_zona = smoothstep(radio_celda - 0.09, radio_celda + 0.04, dist_min) * (1.0 - smoothstep(radio_celda + 0.04, radio_celda + 0.12, dist_min));
			vec2 dir_hueco = (dist_min > 0.0001) ? (diff_centro / dist_min) : vec2(0.0);
			normal_bloque.xy += dir_hueco * borde_zona * profundidad_huecos;
			
			mascara_agujero = 1.0 - smoothstep(radio_celda - 0.03, radio_celda, dist_min);
			profundidad_interna = clamp(1.0 - (dist_min / max(radio_celda, 0.001)), 0.0, 1.0);
		}
		
		vec3 normal_final = normalize(normal_bloque);
		const vec3 dir_luz = normalize(vec3(-0.35, -0.75, 0.85));
		const vec3 mitad = normalize(vec3(-0.35, -0.75, 1.85));
		
		float difusa = max(dot(normal_final, dir_luz), 0.0);
		float ndh = max(dot(normal_final, mitad), 0.0);
		float ndh4 = ndh * ndh * ndh * ndh;
		float ndh16 = ndh4 * ndh4 * ndh4 * ndh4;
		float especular = (ndh16 * ndh4 * ndh4 * ndh4) * 0.22; // ndh^28 sin pow()
		
		vec4 color_hueco_gradiente = mix(color_agujero, color_agujero * 0.65, smoothstep(0.0, 0.8, profundidad_interna));
		col = mix(col, color_hueco_gradiente, mascara_agujero * 0.90);
		col.rgb = col.rgb * mix(0.78, 1.05, difusa) + vec3(especular);
		
		if (velocidad_destello > 0.01) {
			float pos_raya = mix(-0.8, 1.8, fract(TIME * (velocidad_destello * 0.25)));
			float brillo_cruzado = smoothstep(0.14, 0.0, abs((UV.x * 0.75 + UV.y * 0.25) - pos_raya));
			col = mix(col, color_destello, brillo_cruzado * color_destello.a);
		}
		
		col.rgb *= oscuridad_de_colores_seleccionados;
		
		float opacidad_estado = esta_disabled ? 0.45 : 1.0;
		vec3 color_final = esta_disabled ? col.rgb * 0.62 : clamp(col.rgb, 0.0, 1.0);
		COLOR = vec4(color_final, texture(TEXTURE, UV).a * opacidad_estado);
	}
}
