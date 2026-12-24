shader_type canvas_item;

uniform int tipo : hint_range(0, 2) = 0; // 0 = Roca de queso, 1 = Moneda de queso, 2 = Diamante de queso

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;

	if (tipo == 0) {
		// ROCA DE QUESO QUE SOBRESALE DEL SUELO
		float pico = abs(uv.x) * 1.15 + sin(uv.x * 5.0) * 0.14;
		float borde_roca = mix(-0.85, 0.95, pico);
		if (uv.y < borde_roca) {
			discard;
		}
		vec3 col_roca = mix(vec3(0.86, 0.56, 0.08), vec3(0.55, 0.32, 0.03), (uv.y + 1.0) * 0.5);
		// Agujeros de queso en la roca
		vec2 p = UV * 4.2;
		vec2 f = fract(p) - 0.5;
		float rnd = fract(sin(dot(floor(p), vec2(12.98, 78.23))) * 43758.54);
		if (rnd > 0.45 && length(f) < 0.24) {
			col_roca *= 0.62;
		}
		if (abs(uv.y - borde_roca) < 0.10) {
			col_roca = vec3(1.0, 0.82, 0.25);
		}
		COLOR = vec4(col_roca, 1.0);
	} else if (tipo == 1) {
		// MONEDA DE QUESO GIRATORIA
		float ancho_giro = max(0.22, abs(cos(TIME * 4.5)));
		vec2 p = vec2(uv.x / ancho_giro, uv.y);
		float d = length(p);
		if (d > 0.92) {
			discard;
		}
		vec3 col_moneda = mix(vec3(1.0, 0.88, 0.22), vec3(0.88, 0.60, 0.06), d);
		if (d > 0.76) {
			col_moneda = vec3(0.72, 0.44, 0.03);
		} else if (length(p - vec2(-0.22, -0.20)) < 0.15 || length(p - vec2(0.25, 0.18)) < 0.12) {
			col_moneda *= 0.68;
		}
		COLOR = vec4(col_moneda, 1.0);
	} else {
		// DIAMANTE DE QUESO CRISTALINO
		float rombo = abs(uv.x) * 1.15 + abs(uv.y) * 0.95;
		if (rombo > 0.92) {
			discard;
		}
		float faceta = step(0.0, uv.x * uv.y) * 0.18 + (1.0 - rombo) * 0.35;
		float brillo = smoothstep(0.2, 0.0, abs((uv.x + uv.y) - sin(TIME * 3.5) * 0.8));
		vec3 col_diamante = mix(vec3(0.18, 0.85, 1.0), vec3(1.0, 0.94, 0.45), 0.35 + faceta) + vec3(brillo * 0.45);
		if (rombo > 0.80) {
			col_diamante = vec3(1.0, 1.0, 0.85);
		}
		COLOR = vec4(col_diamante, 1.0);
	}
}
