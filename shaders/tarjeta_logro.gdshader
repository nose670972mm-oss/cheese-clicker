shader_type canvas_item;

uniform int calidad : hint_range(0, 2) = 2;
uniform float desbloqueado : hint_range(0.0, 1.0) = 1.0;
uniform vec4 color_activo_arriba : source_color = vec4(0.99, 0.84, 0.25, 1.0);
uniform vec4 color_activo_abajo : source_color = vec4(0.88, 0.62, 0.10, 1.0);
uniform vec4 color_bloqueado : source_color = vec4(0.28, 0.26, 0.24, 0.88);
uniform vec4 color_brillo : source_color = vec4(1.0, 0.98, 0.80, 0.45);

void fragment() {
	vec3 col_oro = mix(color_activo_abajo.rgb, color_activo_arriba.rgb, 1.0 - UV.y);
	vec3 col = mix(color_bloqueado.rgb, col_oro, desbloqueado);
	
	// Borde biselado limpio
	if (UV.y < 0.08) {
		col += vec3(0.12) * desbloqueado;
	} else if (UV.y > 0.92) {
		col -= vec3(0.12);
	}
	
	// Destello holográfico deslizante solo en tarjetas desbloqueadas
	if (calidad >= 1 && desbloqueado > 0.5) {
		float pos = mix(-0.6, 1.6, fract(TIME * 0.35));
		float haz = 1.0 - smoothstep(0.0, 0.12, abs((UV.x * 0.8 + UV.y * 0.2) - pos));
		col = mix(col, color_brillo.rgb, haz * color_brillo.a);
	}
	
	COLOR = vec4(col, mix(0.88, 1.0, desbloqueado));
}
