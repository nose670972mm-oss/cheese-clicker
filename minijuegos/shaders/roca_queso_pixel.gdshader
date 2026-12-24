shader_type canvas_item;

uniform float semilla : hint_range(0.0, 100.0) = 1.0;
uniform vec4 color_queso_luz : source_color = vec4(1.0, 0.84, 0.22, 1.0);
uniform vec4 color_queso_medio : source_color = vec4(0.93, 0.65, 0.10, 1.0);
uniform vec4 color_queso_sombra : source_color = vec4(0.68, 0.36, 0.02, 1.0);
uniform vec4 color_agujero : source_color = vec4(0.55, 0.28, 0.01, 1.0);
uniform vec4 color_borde : source_color = vec4(0.24, 0.11, 0.01, 1.0);

void fragment() {
	// Rejilla de pixeles gruesos
	vec2 rejilla_px = vec2(18.0, 20.0);
	vec2 uv_px = (floor(UV * rejilla_px) + 0.5) / rejilla_px;

	float nx = uv_px.x * 2.0 - 1.0;
	float ny = uv_px.y;

	// Silueta escalonada que se ensancha al tocar el suelo (ny -> 1.0)
	float ensanche_base = smoothstep(0.65, 1.0, ny) * 0.22;
	float onda = sin(nx * 5.0 + semilla) * 0.13 + cos(nx * 9.0 - semilla) * 0.06;
	float perfil = pow(max(abs(nx) - ensanche_base, 0.0001), 1.1) * 0.92 + onda;

	if (ny < perfil) {
		discard;
	}

	float dist_borde = ny - perfil;

	// 3 tonos solidos estilo 16-bits iguales al suelo
	vec3 col = color_queso_medio.rgb;
	if (nx < -0.15) {
		col = color_queso_luz.rgb;
	} else if (nx > 0.22) {
		col = color_queso_sombra.rgb;
	}

	// Agujeros pixelados dentro de la roca
	vec2 grid = uv_px * vec2(3.5, 4.0) + vec2(semilla * 0.31, 0.0);
	vec2 id = floor(grid);
	vec2 f = fract(grid) - 0.5;
	float rnd = fract(sin(dot(id, vec2(127.1, 311.7))) * 43758.5453);

	if (rnd > 0.42 && length(f) < 0.26) {
		col = color_agujero.rgb;
	}

	// Borde superior y lateral oscuro (SIN borde en la base ny > 0.88 para fundirse con el suelo)
	if (ny <= 0.88 && (dist_borde < 0.095 || abs(nx) > 0.90)) {
		col = color_borde.rgb;
	} else if (ny <= 0.88 && dist_borde < 0.17 && nx < 0.05) {
		col = color_queso_luz.rgb;
	}

	// Transicion pixelada en la base para conectar con el brillo superior del suelo
	if (ny > 0.86) {
		float diente_base = mod(floor(uv_px.x * 18.0), 2.0);
		vec3 col_suelo = mix(color_queso_medio.rgb, color_queso_luz.rgb, diente_base * 0.65);
		col = mix(col, col_suelo, smoothstep(0.86, 0.98, ny));
	}

	COLOR = vec4(col, 1.0);
}
