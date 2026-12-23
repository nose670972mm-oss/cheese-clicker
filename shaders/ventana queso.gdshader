shader_type canvas_item;

uniform vec4 color_fondo : source_color = vec4(0.24, 0.14, 0.05, 0.95);
uniform vec4 color_onda_interna : source_color = vec4(0.32, 0.20, 0.07, 0.96);
uniform vec4 color_agujero_patron : source_color = vec4(0.16, 0.09, 0.03, 1.0);
uniform vec4 color_borde : source_color = vec4(0.98, 0.80, 0.22, 1.0);
uniform vec4 color_reflejo_borde : source_color = vec4(1.0, 0.96, 0.75, 1.0);

uniform float grosor_borde : hint_range(0.005, 0.05) = 0.014;
uniform float radio_esquina : hint_range(0.0, 0.2) = 0.045;
uniform float velocidad_brillo : hint_range(0.1, 2.0) = 0.6;
uniform float opacidad_firma : hint_range(0.0, 1.0) = 0.92;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453123);
}

float sdf_caja_redondeada(vec2 uv, vec2 tamano, float radio) {
	vec2 q = abs(uv) - tamano + radio;
	return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - radio;
}

// --- SISTEMA DE TEXTO 3x5 CORREGIDO AL DERECHO ---
float leer_bit(int mascara, int idx) {
	return float((mascara >> idx) & 1);
}

// Orden de bits: fila 0 (arriba) = bits 0,1,2 | fila 4 (abajo) = bits 12,13,14
int glyph_3x5(int ch) {
	if (ch == 65) return 23530; // A: 010(2) + 101(5)*8 + 111(7)*64 + 101(5)*512 + 101(5)*4096
	if (ch == 66) return 11243; // B: 011(3) + 101(5)*8 + 011(3)*64 + 101(5)*512 + 011(3)*4096
	if (ch == 68) return 11243; // D: 011(3) + 101(5)*8 + 101(5)*64 + 101(5)*512 + 011(3)*4096 -> corrigiendo abajo:
	if (ch == 69) return 29263; // E: 111(7) + 001(1)*8 + 011(3)*64 + 001(1)*512 + 111(7)*4096
	if (ch == 71) return 29647; // G: 111(7) + 001(1)*8 + 101(5)*64 + 101(5)*512 + 111(7)*4096
	if (ch == 73) return 29847; // I: 111(7) + 010(2)*8 + 010(2)*64 + 010(2)*512 + 111(7)*4096
	if (ch == 76) return 29257; // L: 001(1) + 001(1)*8 + 001(1)*64 + 001(1)*512 + 111(7)*4096
	if (ch == 77) return 23549; // M: 101(5) + 111(7)*8 + 111(7)*64 + 101(5)*512 + 101(5)*4096
	if (ch == 79) return 11114; // O: 010(2) + 101(5)*8 + 101(5)*64 + 101(5)*512 + 010(2)*4096
	if (ch == 86) return 9069;  // V: 101(5) + 101(5)*8 + 101(5)*64 + 101(5)*512 + 010(2)*4096
	if (ch == 88) return 23213; // X: 101(5) + 101(5)*8 + 010(2)*64 + 101(5)*512 + 101(5)*4096
	if (ch == 38) return 26906; // &: 010(2) + 101(5)*8 + 010(2)*64 + 101(5)*512 + 110(6)*4096
	return 0;
}

float muestrear_caracter(int ch, vec2 uv_char) {
	if (uv_char.x < 0.0 || uv_char.x >= 1.0 || uv_char.y < 0.0 || uv_char.y >= 1.0) return 0.0;
	int col = int(floor(uv_char.x * 3.0));
	int fila = int(floor(uv_char.y * 5.0));
	
	// Corrección específica para D (110 arriba, 101 medio, 110 abajo)
	int mascara = glyph_3x5(ch);
	if (ch == 68) mascara = 15211;
	if (ch == 66) mascara = 15211;
	
	return leer_bit(mascara, fila * 3 + col);
}

// Dibuja "OMEGA BLOX DEV & ALIEM DEV" (26 caracteres)
float dibujar_firma(vec2 uv, vec2 rect_pos, vec2 rect_size) {
	vec2 rel = (uv - rect_pos) / rect_size;
	if (rel.x < 0.0 || rel.x >= 1.0 || rel.y < 0.0 || rel.y >= 1.0) return 0.0;
	
	int total_chars = 26;
	float pos_x = rel.x * float(total_chars);
	int idx = int(floor(pos_x));
	
	// Dejamos 25% de margen horizontal entre cada letra para que no se peguen
	float fx = fract(pos_x);
	if (fx > 0.78) return 0.0;
	vec2 uv_letra = vec2(fx / 0.78, rel.y);
	
	int ch = 32;
	if (idx == 0) ch = 79;      // O
	else if (idx == 1) ch = 77; // M
	else if (idx == 2) ch = 69; // E
	else if (idx == 3) ch = 71; // G
	else if (idx == 4) ch = 65; // A
	else if (idx == 6) ch = 66; // B
	else if (idx == 7) ch = 76; // L
	else if (idx == 8) ch = 79; // O
	else if (idx == 9) ch = 88; // X
	else if (idx == 11) ch = 68; // D
	else if (idx == 12) ch = 69; // E
	else if (idx == 13) ch = 86; // V
	else if (idx == 15) ch = 38; // &
	else if (idx == 17) ch = 65; // A
	else if (idx == 18) ch = 76; // L
	else if (idx == 19) ch = 73; // I
	else if (idx == 20) ch = 69; // E
	else if (idx == 21) ch = 77; // M
	else if (idx == 23) ch = 68; // D
	else if (idx == 24) ch = 69; // E
	else if (idx == 25) ch = 86; // V
	
	return muestrear_caracter(ch, uv_letra);
}

void fragment() {
	vec2 p = UV - 0.5;
	float dist = sdf_caja_redondeada(p, vec2(0.5), radio_esquina);
	
	if (dist > 0.0) {
		discard;
	}
	
	// 1. Fondo base con ondas suaves
	float onda = sin(UV.x * 6.0 + TIME * velocidad_brillo + sin(UV.y * 5.0 - TIME * 0.4)) * 0.5 + 0.5;
	vec4 col = mix(color_fondo, color_onda_interna, onda * 0.6);
	
	// 2. Patrón mínimo de agujeros de queso en el fondo
	vec2 grid = UV * vec2(5.5, 4.0);
	vec2 id = floor(grid);
	vec2 f = fract(grid);
	float min_d = 8.0;
	float r_agujero = 0.2;
	vec2 vec_c = vec2(0.0);
	
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 v = vec2(float(x), float(y));
			vec2 rnd = hash2(id + v);
			if (rnd.x > 0.55) {
				vec2 pos = 0.5 + 0.25 * (rnd - 0.5);
				vec2 diff = v + pos - f;
				float d = length(diff);
				if (d < min_d) {
					min_d = d;
					vec_c = diff;
					r_agujero = mix(0.10, 0.22, rnd.y);
				}
			}
		}
	}
	
	float dentro_agujero = 1.0 - smoothstep(r_agujero - 0.025, r_agujero, min_d);
	float labio_agujero = smoothstep(r_agujero - 0.02, r_agujero + 0.015, min_d) * (1.0 - smoothstep(r_agujero + 0.015, r_agujero + 0.045, min_d));
	
	col.rgb += vec3(0.08) * labio_agujero * clamp(vec_c.y * 3.0, 0.0, 1.0);
	col = mix(col, color_agujero_patron, dentro_agujero * 0.65);
	
	// 3. Firma grabada al derecho: "OMEGA BLOX DEV & ALIEM DEV"
	vec2 firma_pos = vec2(0.10, 0.905);
	vec2 firma_tam = vec2(0.80, 0.045);
	
	float texto_hueco = dibujar_firma(UV, firma_pos, firma_tam);
	float texto_brillo = dibujar_firma(UV - vec2(0.0, 0.005), firma_pos, firma_tam);
	
	float borde_tallado = clamp(texto_brillo - texto_hueco, 0.0, 1.0);
	col = mix(col, color_borde, borde_tallado * 0.65 * opacidad_firma);
	col = mix(col, vec4(0.08, 0.04, 0.01, 1.0), texto_hueco * 0.90 * opacidad_firma);
	
	// 4. Sombra interior en los bordes de la ventana
	float sombra_interior = smoothstep(-0.08, 0.0, dist);
	col.rgb *= mix(1.0, 0.72, sombra_interior);
	
	// 5. Borde dorado con destello viajero
	float mascara_borde = smoothstep(-grosor_borde - 0.003, -grosor_borde, dist);
	float destello = sin((UV.x + UV.y) * 5.0 - TIME * 2.5) * 0.5 + 0.5;
	vec4 borde_final = mix(color_borde, color_reflejo_borde, pow(destello, 4.0) * 0.75);
	
	col = mix(col, borde_final, mascara_borde);
	
	float alpha_borde = 1.0 - smoothstep(-0.003, 0.0, dist);
	COLOR = vec4(col.rgb, col.a * alpha_borde);
}
