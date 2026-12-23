shader_type canvas_item;

uniform int calidad : hint_range(0, 2) = 2; // 0 = Bajo, 1 = Medio, 2 = Alto
uniform float grosor_borde_negro : hint_range(0.0, 0.08) = 0.024;
uniform vec4 color_borde : source_color = vec4(0.08, 0.04, 0.01, 1.0);

uniform float profundidad_agujeros : hint_range(0.0, 12.0) = 5.5;
uniform float curvatura_galleta : hint_range(0.0, 2.5) = 1.25;
uniform float brillo_especular : hint_range(0.0, 1.0) = 0.28;
uniform float luz_ambiente : hint_range(0.4, 1.0) = 0.65;
uniform vec2 direccion_luz = vec2(-0.5, -0.6);

varying vec3 dir_luz_vert;
varying vec3 mitad_vert;

void vertex() {
	float angulo = atan(MODEL_MATRIX[0][1], MODEL_MATRIX[0][0]);
	float c = cos(angulo);
	float s = sin(angulo);
	vec2 luz_rotada = vec2(
		direccion_luz.x * c + direccion_luz.y * s,
		-direccion_luz.x * s + direccion_luz.y * c
	);
	dir_luz_vert = normalize(vec3(luz_rotada, 0.85));
	mitad_vert = normalize(dir_luz_vert + vec3(0.0, 0.0, 1.0));
}

float obtener_altura(sampler2D tex, vec2 uv) {
	return dot(texture(tex, uv).rgb, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec4 tex_color = texture(TEXTURE, UV);
	if (tex_color.a < 0.05) {
		discard;
	}
	
	// Distancia desde el centro de la galleta (0.0 en el centro, 1.0 en el borde circular)
	vec2 centro = (UV - 0.5) * 2.0;
	float radio_dist = length(centro);
	
	// 1. Borde negro nítido dibujado sobre el contorno exterior (sin cortarse en los bordes del PNG)
	float limite_interno = 1.0 - grosor_borde_negro;
	float mascara_borde = smoothstep(limite_interno - 0.008, limite_interno + 0.004, radio_dist);
	
	if (mascara_borde > 0.98) {
		COLOR = vec4(color_borde.rgb, tex_color.a);
	} else {
		// 2. Perfil 3D tipo galleta gruesa (bisel curvo pronunciado cerca del borde)
		float perfil_bisel = pow(clamp(radio_dist / limite_interno, 0.0, 1.0), 2.4);
		vec2 dir_radial = (radio_dist > 0.0001) ? (centro / radio_dist) : vec2(0.0);
		vec2 normal_xy = dir_radial * perfil_bisel * curvatura_galleta;
		
		// 3. Relieve 3D de los agujeros del queso (en Medio y Alto)
		if (calidad >= 1) {
			vec2 paso = TEXTURE_PIXEL_SIZE * 2.5;
			float h_izq = obtener_altura(TEXTURE, UV - vec2(paso.x, 0.0));
			float h_der = obtener_altura(TEXTURE, UV + vec2(paso.x, 0.0));
			float h_arr = obtener_altura(TEXTURE, UV - vec2(0.0, paso.y));
			float h_aba = obtener_altura(TEXTURE, UV + vec2(0.0, paso.y));
			
			normal_xy += vec2(
				(h_izq - h_der) * profundidad_agujeros,
				(h_arr - h_aba) * profundidad_agujeros
			);
		}
		
		vec3 normal_final = normalize(vec3(normal_xy, 1.0));
		float difusa = max(dot(normal_final, dir_luz_vert), 0.0);
		
		// Reflejo especular húmedo en Calidad Alta (2)
		float especular = 0.0;
		if (calidad == 2) {
			float ndh = max(dot(normal_final, mitad_vert), 0.0);
			float ndh4 = ndh * ndh * ndh * ndh;
			float ndh16 = ndh4 * ndh4 * ndh4 * ndh4;
			especular = (ndh16 * ndh16 * ndh16) * brillo_especular;
		}
		
		// Sombra de volumen en el borde inferior-derecho para dar grosor 3D de galleta
		float sombra_grosor = mix(1.0, 0.68, perfil_bisel * clamp(dot(dir_radial, -dir_luz_vert.xy) * 0.5 + 0.5, 0.0, 1.0));
		vec3 iluminacion = clamp((vec3(luz_ambiente) + vec3(difusa * 0.45)) * sombra_grosor + vec3(especular), 0.0, 1.15);
		
		vec3 color_queso_3d = tex_color.rgb * iluminacion;
		vec3 color_final = mix(color_queso_3d, color_borde.rgb, mascara_borde);
		
		COLOR = vec4(color_final, tex_color.a);
	}
}
