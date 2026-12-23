shader_type canvas_item;

uniform float profundidad_agujeros : hint_range(0.0, 10.0) = 3.5;
uniform float curvatura_3d : hint_range(0.0, 1.5) = 0.45;
uniform float brillo_especular : hint_range(0.0, 1.0) = 0.12;
uniform float luz_ambiente : hint_range(0.4, 1.0) = 0.68;
uniform vec2 direccion_luz = vec2(-0.5, -0.6);

varying float angulo_nodo;

void vertex() {
	angulo_nodo = atan(MODEL_MATRIX[0][1], MODEL_MATRIX[0][0]);
}

float obtener_altura(sampler2D tex, vec2 uv) {
	vec4 c = texture(tex, uv);
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	return lum;
}

void fragment() {
	vec4 tex_color = texture(TEXTURE, UV);
	
	vec2 paso = TEXTURE_PIXEL_SIZE * 2.5;
	float h_izq = obtener_altura(TEXTURE, UV - vec2(paso.x, 0.0));
	float h_der = obtener_altura(TEXTURE, UV + vec2(paso.x, 0.0));
	float h_arr = obtener_altura(TEXTURE, UV - vec2(0.0, paso.y));
	float h_aba = obtener_altura(TEXTURE, UV + vec2(0.0, paso.y));
	
	vec3 normal_agujeros = vec3((h_izq - h_der) * profundidad_agujeros, (h_arr - h_aba) * profundidad_agujeros, 1.0);
	
	vec2 centro = (UV - 0.5) * 2.0;
	vec3 normal_esfera = vec3(centro.x * curvatura_3d, centro.y * curvatura_3d, 0.0);
	
	vec3 normal_final = normalize(normal_agujeros + normal_esfera);
	
	vec2 luz_rotada = vec2(
		direccion_luz.x * cos(angulo_nodo) + direccion_luz.y * sin(angulo_nodo),
		-direccion_luz.x * sin(angulo_nodo) + direccion_luz.y * cos(angulo_nodo)
	);
	
	vec3 dir_luz = normalize(vec3(luz_rotada, 0.85));
	vec3 vista = vec3(0.0, 0.0, 1.0);
	vec3 mitad = normalize(dir_luz + vista);
	
	float difusa = max(dot(normal_final, dir_luz), 0.0);
	// Exponente más alto (48.0) para que el reflejo sea fino y no cubra todo el queso
	float especular = pow(max(dot(normal_final, mitad), 0.0), 48.0) * brillo_especular;
	
	// Limitamos la iluminación máxima a 1.08 para conservar el amarillo original sin quemarlo
	vec3 iluminacion = clamp(vec3(luz_ambiente) + vec3(difusa * 0.28) + vec3(especular), 0.0, 1.08);
	
	COLOR = vec4(tex_color.rgb * iluminacion, tex_color.a);
}
