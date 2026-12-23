shader_type canvas_item;

uniform vec4 color_base_claro : source_color = vec4(0.96, 0.82, 0.36, 1.0);
uniform vec4 color_base_oscuro : source_color = vec4(0.88, 0.69, 0.20, 1.0);
uniform vec4 color_cuna_queso : source_color = vec4(0.99, 0.88, 0.44, 1.0);
uniform vec4 color_agujero : source_color = vec4(0.72, 0.50, 0.10, 1.0);
uniform vec4 color_borde_cuna : source_color = vec4(0.80, 0.58, 0.14, 1.0);

uniform float escala_mosaico : hint_range(3.0, 10.0) = 5.2;
uniform float velocidad_cinta : hint_range(0.0, 0.4) = 0.09;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

mat2 rotar(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c, -s), vec2(s, c));
}

// Distancia firmada para una cuña triangular de queso con esquinas suavizadas
float sd_cuna_queso(vec2 p, float r) {
	const float k = sqrt(3.0);
	p.x = abs(p.x) - r;
	p.y = p.y + r / k;
	if (p.x + k * p.y > 0.0) {
		p = vec2(p.x - k * p.y, -k * p.x - p.y) * 0.5;
	}
	p.x -= clamp(p.x, -2.0 * r, 0.0);
	return -length(p) * sign(p.y) - 0.02;
}

void fragment() {
	float aspecto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 uv = UV;
	vec2 centro = (uv - 0.5) * vec2(aspecto, 1.0);
	float dist_centro = length(centro);
	
	// 1. Fondo base de queso suave con degradado radial para resaltar el centro
	vec3 col = mix(color_base_claro.rgb, color_base_oscuro.rgb, smoothstep(0.0, 0.9, dist_centro));
	
	// 2. Mosaico en movimiento con cuñas de queso con agujeros
	vec2 uv_mov = vec2(uv.x * aspecto, uv.y) + vec2(-TIME * velocidad_cinta, TIME * velocidad_cinta * 0.7);
	vec2 grid = uv_mov * escala_mosaico;
	vec2 id = floor(grid);
	vec2 f = fract(grid) - 0.5;
	
	vec2 rnd = hash2(id);
	
	// Alternamos celdas: unas tienen cuñas de queso triangulares y otras tienen agujeros en la base
	if (mod(id.x + id.y, 2.0) < 0.5) {
		// Celda con cuña de queso triangular inclinada
		float angulo = (rnd.x - 0.5) * 1.4 + sin(TIME * 0.8 + rnd.y * 6.28) * 0.12;
		vec2 p_cuna = rotar(angulo) * (f - (rnd - 0.5) * 0.16);
		float tam = 0.21;
		float d_cuna = sd_cuna_queso(p_cuna, tam);
		
		if (d_cuna < 0.03) {
			// Borde tostado de la cuña
			float borde = 1.0 - smoothstep(0.0, 0.025, d_cuna);
			col = mix(col, color_borde_cuna.rgb, borde * 0.75);
			
			// Interior amarillo brillante de la cuña
			if (d_cuna < 0.0) {
				vec3 c_pieza = mix(color_cuna_queso.rgb, color_base_claro.rgb, smoothstep(-0.15, 0.0, p_cuna.y));
				
				// 3 agujeritos dentro de la cuña de queso
				float h1 = length(p_cuna - vec2(-0.04, 0.02)) - 0.042;
				float h2 = length(p_cuna - vec2(0.06, 0.05)) - 0.035;
				float h3 = length(p_cuna - vec2(0.01, -0.06)) - 0.030;
				float huecos = min(h1, min(h2, h3));
				
				if (huecos < 0.0) {
					c_pieza = color_agujero.rgb;
				}
				col = c_pieza;
			}
		}
	} else {
		// Celda intermedia con agujeros redondos de queso suizo en la superficie
		vec2 p_agujero = f - (rnd - 0.5) * 0.28;
		float r_agujero = mix(0.09, 0.18, rnd.y);
		float d = length(p_agujero);
		
		float dentro = 1.0 - smoothstep(r_agujero - 0.015, r_agujero, d);
		float labio = smoothstep(r_agujero - 0.01, r_agujero + 0.01, d) * (1.0 - smoothstep(r_agujero + 0.01, r_agujero + 0.03, d));
		
		col = mix(col, color_cuna_queso.rgb, labio * clamp(p_agujero.y * 4.0, 0.0, 1.0) * 0.7);
		col = mix(col, color_agujero.rgb, dentro * 0.75);
	}
	
	// 3. Viñeta cálida suave en las esquinas
	col *= clamp(1.0 - dist_centro * 0.40, 0.70, 1.0);
	
	COLOR = vec4(col, 1.0);
}
