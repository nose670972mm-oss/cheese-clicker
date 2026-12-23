shader_type canvas_item;

uniform vec4 color_fondo_oscuro : source_color = vec4(0.18, 0.28, 0.45, 1.0);
uniform vec4 color_fondo_claro : source_color = vec4(0.26, 0.42, 0.65, 1.0);
uniform vec4 color_rayo : source_color = vec4(1.0, 0.92, 0.65, 0.14);
uniform vec4 color_queso_flotante : source_color = vec4(0.98, 0.80, 0.22, 0.22);

uniform float cantidad_rayos : hint_range(6.0, 32.0) = 16.0;
uniform float velocidad_giro : hint_range(-1.0, 1.0) = 0.12;
uniform float velocidad_flotacion : hint_range(0.05, 1.0) = 0.25;
uniform float densidad_quesos : hint_range(2.0, 10.0) = 4.5;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

mat2 rotar(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c, -s), vec2(s, c));
}

// Distancia firmada (SDF) para dibujar un triángulo / cuña de queso
float sd_triangulo_queso(vec2 p, float r) {
	const float k = sqrt(3.0);
	p.x = abs(p.x) - r;
	p.y = p.y + r / k;
	if (p.x + k * p.y > 0.0) {
		p = vec2(p.x - k * p.y, -k * p.x - p.y) * 0.5;
	}
	p.x -= clamp(p.x, -2.0 * r, 0.0);
	return -length(p) * sign(p.y);
}

void fragment() {
	float aspecto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 uv = UV;
	
	// 1. Degradado radial azul cobalto / cielo cálido (hace resaltar el queso amarillo al máximo)
	vec2 centro = (uv - 0.5) * vec2(aspecto, 1.0);
	float dist_centro = length(centro);
	vec3 col = mix(color_fondo_claro.rgb, color_fondo_oscuro.rgb, smoothstep(0.0, 0.85, dist_centro));
	
	// 2. Rayos giratorios estilo Cookie Clicker emanando desde el centro
	float angulo = atan(centro.y, centro.x) + TIME * velocidad_giro;
	float rayos = sin(angulo * cantidad_rayos) * 0.5 + 0.5;
	rayos = smoothstep(0.35, 0.65, rayos); // Suaviza los bordes de cada haz de luz
	float desvanecer_rayos = 1.0 - smoothstep(0.1, 0.95, dist_centro);
	col = mix(col, color_rayo.rgb, rayos * color_rayo.a * desvanecer_rayos);
	
	// 3. Cuñas de queso minimalistas flotando y girando suavemente hacia arriba
	vec2 uv_grid = vec2(uv.x * aspecto, uv.y + TIME * velocidad_flotacion) * densidad_quesos;
	vec2 id = floor(uv_grid);
	vec2 f = fract(uv_grid) - 0.5;
	
	vec2 rnd = hash2(id);
	if (rnd.x > 0.45) {
		// Posición y rotación individual por celda
		vec2 offset = (rnd - 0.5) * 0.45;
		float giro_pieza = TIME * (rnd.y - 0.5) * 2.5 + rnd.x * 6.28;
		vec2 p_pieza = rotar(giro_pieza) * (f - offset);
		
		float tam = mix(0.08, 0.16, rnd.y);
		float d_queso = sd_triangulo_queso(p_pieza, tam);
		
		// Agujerito dentro de la cuña flotante
		float d_agujero = length(p_pieza - vec2(tam * 0.25, -tam * 0.1)) - (tam * 0.28);
		float mascara = (1.0 - smoothstep(-0.015, 0.0, d_queso)) * smoothstep(-0.01, 0.005, d_agujero);
		
		col = mix(col, color_queso_flotante.rgb, mascara * color_queso_flotante.a);
	}
	
	// 4. Viñeta suave en los bordes
	float vineta = 1.0 - dist_centro * 0.42;
	col *= clamp(vineta, 0.65, 1.0);
	
	COLOR = vec4(col, 1.0);
}
