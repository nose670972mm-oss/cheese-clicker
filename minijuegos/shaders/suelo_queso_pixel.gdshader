shader_type canvas_item;

uniform int calidad : hint_range(0, 2) = 2;
uniform float tamano_pixel : hint_range(1.0, 8.0) = 4.0;
uniform bool escala_por_altura = false;
uniform float tamano_referencia : hint_range(32.0, 1024.0) = 260.0;
uniform bool mostrar_borde_superior = true;

uniform vec4 color_cheddar_claro : source_color = vec4(1.0, 0.84, 0.22, 1.0);
uniform vec4 color_cheddar_base : source_color = vec4(0.93, 0.65, 0.10, 1.0);
uniform vec4 color_sombra_hueco : source_color = vec4(0.68, 0.36, 0.02, 1.0);
uniform vec4 color_fondo_hueco : source_color = vec4(0.80, 0.48, 0.05, 1.0);

uniform float escala_patron : hint_range(2.0, 10.0) = 5.5;
uniform float velocidad_movimiento : hint_range(0.0, 2.0) = 0.45;
uniform vec2 direccion_sombra = vec2(0.06, 0.07);

varying vec2 pos_local_px;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

vec3 dibujar_agujero_pixel(vec3 col_actual, vec2 uv_celda, vec2 id, float prob, float r_min, float r_max) {
	vec2 rnd = hash2(id);
	if (rnd.x < prob) {
		return col_actual;
	}
	vec2 centro = 0.5 + (rnd - 0.5) * 0.32;
	float radio = mix(r_min, r_max, fract(rnd.y * 7.13));
	vec2 diff = uv_celda - centro;
	float dist = length(diff);

	if (dist < radio) {
		vec2 diff_interior = diff - direccion_sombra * (radio * 3.0);
		float dist_interior = length(diff_interior);
		col_actual = (dist_interior < radio * 0.92) ? color_fondo_hueco.rgb : color_sombra_hueco.rgb;
	}
	return col_actual;
}

void vertex() {
	vec2 escala_nodo = vec2(length(MODEL_MATRIX[0].xy), length(MODEL_MATRIX[1].xy));
	pos_local_px = VERTEX * escala_nodo;
}

void fragment() {
	float px = max(tamano_pixel, 1.0);

	// Calcula la altura real del objeto en pixeles locales escalados (inmune a rotacion y zoom)
	float dp_y = length(vec2(dFdx(pos_local_px.y), dFdy(pos_local_px.y)));
	float du_y = length(vec2(dFdx(UV.y), dFdy(UV.y)));
	float altura_obj_px = (du_y > 0.00001) ? max(dp_y / du_y, px) : tamano_referencia;

	// false = mismo tamano de queso en cualquier objeto | true = ajusta el patron a la altura del objeto
	float base_h = escala_por_altura ? altura_obj_px : max(tamano_referencia, px);

	// Movimiento cuantizado a la rejilla de pixeles para evitar parpadeos
	float desplazamiento_px = TIME * velocidad_movimiento * base_h;
	vec2 pos_mov_px = vec2(pos_local_px.x + desplazamiento_px, pos_local_px.y);
	vec2 coord_pix = floor(pos_mov_px / px);
	vec2 uv_mov = (coord_pix * px) / base_h;

	// Patron cuadriculado clasico estilo Green Hill Zone en tonos queso
	vec2 cuadro = floor(uv_mov * 6.0);
	float damero = mod(cuadro.x + cuadro.y, 2.0);
	vec3 col = mix(color_cheddar_base.rgb, color_cheddar_claro.rgb, damero * 0.35);

	// Agujeros de queso pixelados
	vec2 p1 = uv_mov * escala_patron;
	col = dibujar_agujero_pixel(col, fract(p1), floor(p1), 0.36, 0.14, 0.25);

	if (calidad >= 1) {
		vec2 p2 = (uv_mov + vec2(0.45, 0.52)) * (escala_patron * 1.6);
		col = dibujar_agujero_pixel(col, fract(p2), floor(p2) + vec2(17.0, 23.0), 0.48, 0.09, 0.16);
	}

	// Borde superior amarillo claro sin linea marron ni diente oscuro
	if (mostrar_borde_superior) {
		float fila_arriba = floor((UV.y * altura_obj_px) / px);
		float filas_brillo = min(3.0, max(1.0, floor((altura_obj_px / px) * 0.08)));
		if (fila_arriba < filas_brillo) {
			col = color_cheddar_claro.rgb;
		} else if (fila_arriba < filas_brillo + 1.0 && altura_obj_px > px * 5.0) {
			float onda_corteza = mod(floor(coord_pix.x * 0.5), 2.0);
			col = mix(color_cheddar_base.rgb, color_cheddar_claro.rgb, onda_corteza);
		}
	}

	// Respeta transparencia del sprite/modulate.a sin teñir los colores del queso
	COLOR = vec4(col, COLOR.a);
}
