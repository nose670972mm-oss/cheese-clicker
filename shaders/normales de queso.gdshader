shader_type canvas_item;

uniform float profundidad_agujeros : hint_range(0.0, 10.0) = 3.5;
uniform float curvatura_3d : hint_range(0.0, 1.5) = 0.45;
uniform float brillo_especular : hint_range(0.0, 1.0) = 0.12;
uniform float luz_ambiente : hint_range(0.4, 1.0) = 0.68;
uniform vec2 direccion_luz = vec2(-0.5, -0.6);

varying vec3 dir_luz_vert;
varying vec3 mitad_vert;

void vertex() {
	// Precalcular la rotación de la luz por vértice (ahorra millones de cálculos sin/cos)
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
	
	// Si el píxel es totalmente transparente fuera de la rueda, salimos rápido
	if (tex_color.a < 0.01) {
		discard;
	}
	
	vec2 paso = TEXTURE_PIXEL_SIZE * 2.5;
	float h_izq = obtener_altura(TEXTURE, UV - vec2(paso.x, 0.0));
	float h_der = obtener_altura(TEXTURE, UV + vec2(paso.x, 0.0));
	float h_arr = obtener_altura(TEXTURE, UV - vec2(0.0, paso.y));
	float h_aba = obtener_altura(TEXTURE, UV + vec2(0.0, paso.y));
	
	vec2 centro = (UV - 0.5) * 2.0;
	vec3 normal_final = normalize(vec3(
		(h_izq - h_der) * profundidad_agujeros + centro.x * curvatura_3d,
		(h_arr - h_aba) * profundidad_agujeros + centro.y * curvatura_3d,
		1.0
	));
	
	float difusa = max(dot(normal_final, dir_luz_vert), 0.0);
	float ndh = max(dot(normal_final, mitad_vert), 0.0);
	float ndh4 = ndh * ndh * ndh * ndh;
	float ndh16 = ndh4 * ndh4 * ndh4 * ndh4;
	float especular = (ndh16 * ndh16 * ndh16) * brillo_especular; // ndh^48 sin pow()
	
	vec3 iluminacion = clamp(vec3(luz_ambiente) + vec3(difusa * 0.28) + vec3(especular), 0.0, 1.08);
	COLOR = vec4(tex_color.rgb * iluminacion, tex_color.a);
}
