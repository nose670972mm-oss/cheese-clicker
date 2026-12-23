shader_type canvas_item;

uniform int calidad : hint_range(0, 2) = 2;
uniform vec4 color_queso_arriba : source_color = vec4(0.99, 0.84, 0.25, 1.0);
uniform vec4 color_queso_abajo : source_color = vec4(0.88, 0.64, 0.12, 1.0);
uniform vec4 color_agujero : source_color = vec4(0.68, 0.42, 0.05, 1.0);
uniform vec4 color_destello : source_color = vec4(1.0, 0.98, 0.85, 0.60);

uniform float escala_agujeros : hint_range(1.5, 6.0) = 2.8;
uniform float semilla_queso : hint_range(0.0, 100.0) = 15.0;
uniform float velocidad_destello : hint_range(0.0, 4.0) = 1.4;
uniform float oscuridad_de_colores_seleccionados : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	if (TEXTURE_PIXEL_SIZE.x < 0.5 || TEXTURE_PIXEL_SIZE.y < 0.5) {
		COLOR = texture(TEXTURE, UV) * COLOR;
	} else {
		bool esta_disabled = COLOR.a < 0.45;
		vec2 d_uv = fwidth(UV);
		float aspecto = (d_uv.y > 0.00001) ? (d_uv.y / max(d_uv.x, 0.00001)) : 3.5;
		
		// Degradado limpio usando tus variables originales color_queso_arriba y color_queso_abajo
		vec3 col = mix(color_queso_arriba.rgb, color_queso_abajo.rgb, UV.y);
		
		// Bisel vectorial superior e inferior
		if (UV.y < 0.12) {
			col = mix(col, color_destello.rgb, 0.25);
		} else if (UV.y > 0.88) {
			col = mix(col, color_agujero.rgb, 0.30);
		}
		
		// Agujero vectorial con medialuna de profundidad usando color_agujero
		vec2 grid = vec2(UV.x * aspecto, UV.y) * escala_agujeros;
		vec2 id = floor(grid);
		vec2 f = fract(grid);
		float rnd = fract(sin(dot(id, vec2(127.1, 311.7)) + semilla_queso) * 43758.5453);
		
		if (rnd > 0.32) {
			vec2 centro = 0.5 + (vec2(rnd, fract(rnd * 13.7)) - 0.5) * 0.25;
			float radio = mix(0.14, 0.26, fract(rnd * 5.3));
			float dist = length(f - centro);
			float aa = fwidth(dist);
			float mascara = 1.0 - smoothstep(radio - aa, radio + aa, dist);
			
			if (mascara > 0.001) {
				float dist_int = length((f - centro) - vec2(0.035, 0.045) * (radio * 3.2));
				float mascara_int = 1.0 - smoothstep(radio * 0.95 - aa, radio * 0.95 + aa, dist_int);
				// Medialuna oscura (color_agujero) + fondo medio del hueco
				vec3 c_hueco = mix(color_agujero.rgb * 0.82, mix(color_queso_abajo.rgb, color_agujero.rgb, 0.55), mascara_int);
				col = mix(col, c_hueco, mascara);
			}
		}
		
		if (calidad == 2 && velocidad_destello > 0.01) {
			float pos_raya = mix(-0.8, 1.8, fract(TIME * (velocidad_destello * 0.25)));
			float brillo = smoothstep(0.12, 0.0, abs((UV.x * 0.75 + UV.y * 0.25) - pos_raya));
			col = mix(col, color_destello.rgb, brillo * color_destello.a);
		}
		
		col *= oscuridad_de_colores_seleccionados;
		
		float opacidad = esta_disabled ? 0.45 : 1.0;
		vec3 final_rgb = esta_disabled ? col * 0.65 : clamp(col, 0.0, 1.0);
		COLOR = vec4(final_rgb, texture(TEXTURE, UV).a * opacidad);
	}
}
