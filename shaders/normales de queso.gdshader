shader_type canvas_item;

uniform int calidad : hint_range(0, 2) = 2; // 0 = Bajo, 1 = Medio, 2 = Alto
uniform float grosor_borde_negro : hint_range(0.0, 0.08) = 0.024;
uniform vec4 color_borde : source_color = vec4(0.08, 0.04, 0.01, 1.0);

uniform float profundidad_agujeros : hint_range(0.0, 12.0) = 5.5;
uniform float curvatura_galleta : hint_range(0.0, 2.5) = 1.25;
uniform float brillo_especular : hint_range(0.0, 1.0) = 0.28;
uniform float luz_ambiente : hint_range(0.4, 1.0) = 0.65;
uniform vec2 direccion_luz = vec2(-0.5, -0.6);

uniform vec4 tinte_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform int tipo_skin : hint_range(0, 4) = 0; // 0=Color/Normal, 1=Cosmico, 2=Magma, 3=Arcoiris, 4=Holograma

varying flat vec3 dir_luz_vert;
varying flat vec3 mitad_vert;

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

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 tex_color = texture(TEXTURE, UV);
	if (tex_color.a < 0.05) {
		discard;
	}

	vec2 centro = (UV - 0.5) * 2.0;
	float radio_dist = length(centro);

	float limite_interno = max(1.0 - grosor_borde_negro, 0.001);
	float mascara_borde = smoothstep(limite_interno - 0.008, limite_interno + 0.004, radio_dist);

	if (mascara_borde > 0.98) {
		COLOR = vec4(color_borde.rgb, tex_color.a);
	} else {
		float ratio_r = clamp(radio_dist / limite_interno, 0.0, 1.0);
		float perfil_bisel = pow(max(ratio_r, 0.0001), 2.4);
		vec2 dir_radial = (radio_dist > 0.0001) ? (centro / radio_dist) : vec2(0.0);
		vec2 normal_xy = dir_radial * perfil_bisel * curvatura_galleta;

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

		float especular = 0.0;
		if (calidad == 2) {
			float ndh = max(dot(normal_final, mitad_vert), 0.0);
			float ndh4 = ndh * ndh;
			ndh4 = ndh4 * ndh4;
			float ndh16 = ndh4 * ndh4;
			ndh16 = ndh16 * ndh16;
			especular = (ndh16 * ndh16 * ndh16) * brillo_especular;
		}

		float lum = dot(tex_color.rgb, vec3(0.299, 0.587, 0.114));
		vec3 base_rgb = tex_color.rgb * tinte_color.rgb;

		if (tipo_skin == 1) {
			// SKIN 1: Queso cosmico (galaxia purpura con estrellas sin sin() en hash)
			vec3 galaxia = mix(vec3(0.12, 0.06, 0.28), vec3(0.58, 0.22, 0.95), lum);
			float rnd = hash12(floor(UV * 26.0));
			if (rnd > 0.92) {
				float parpadeo = 0.5 + 0.5 * sin(TIME * 4.5 + rnd * 30.0);
				galaxia += vec3(0.95, 0.98, 1.0) * parpadeo;
			}
			base_rgb = galaxia;
		} else if (tipo_skin == 2) {
			// SKIN 2: Queso magma (grietas de lava incandescente en los agujeros)
			float pulso = 0.75 + 0.25 * sin(TIME * 3.2 + UV.y * 8.0);
			vec3 corteza_obsidiana = vec3(0.22, 0.08, 0.05) * (lum * 1.4);
			vec3 lava = vec3(1.0, 0.42, 0.05) * (pulso * 1.35);
			base_rgb = mix(lava, corteza_obsidiana, smoothstep(0.42, 0.72, lum));
		} else if (tipo_skin == 3) {
			// SKIN 3: Queso arcoiris prismatico
			float hue = fract(UV.x * 0.45 + UV.y * 0.45 - TIME * 0.22);
			base_rgb = hsv2rgb(vec3(hue, 0.78, 1.0)) * (0.45 + lum * 0.65);
		} else if (tipo_skin == 4) {
			// SKIN 4: Queso cristal holografico
			float escaneo = 0.82 + 0.18 * sin(UV.y * 55.0 - TIME * 6.0);
			base_rgb = mix(vec3(0.15, 0.88, 1.0), vec3(0.85, 0.98, 1.0), lum) * escaneo;
		}

		float sombra_grosor = mix(1.0, 0.68, perfil_bisel * clamp(dot(dir_radial, -dir_luz_vert.xy) * 0.5 + 0.5, 0.0, 1.0));
		vec3 iluminacion = clamp((vec3(luz_ambiente) + vec3(difusa * 0.45)) * sombra_grosor + vec3(especular), 0.0, 1.2);

		vec3 color_queso_3d = base_rgb * iluminacion;
		vec3 color_final = mix(color_queso_3d, color_borde.rgb, mascara_borde);

		COLOR = vec4(color_final, tex_color.a * (tipo_skin == 4 ? 0.88 : 1.0));
	}
}
