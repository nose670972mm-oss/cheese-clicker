shader_type canvas_item;

uniform vec4 color_base : source_color = vec4(1.0, 0.80, 0.16, 1.0);
uniform vec4 color_corteza : source_color = vec4(1.0, 0.94, 0.48, 1.0);
uniform vec4 color_sombra : source_color = vec4(0.76, 0.44, 0.04, 1.0);
uniform float semilla = 1.0;
uniform float destello_perfecto = 0.0;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p + semilla) * 43758.5453);
}

void fragment() {
	vec3 col = mix(color_base.rgb, color_sombra.rgb, smoothstep(0.55, 1.0, UV.y));

	// Corteza cremosa brillante en la parte superior del bloque
	if (UV.y < 0.22) {
		col = mix(color_corteza.rgb, col, smoothstep(0.14, 0.22, UV.y));
	}

	// Agujeros de queso suizo con relieve interior
	vec2 grid = vec2(UV.x * 6.0, UV.y * 1.4);
	vec2 id = floor(grid);
	vec2 f = fract(grid);
	vec2 rnd = hash2(id);

	if (rnd.x > 0.42 && UV.y > 0.22 && UV.y < 0.86) {
		vec2 centro = 0.5 + (rnd - 0.5) * 0.35;
		float radio = mix(0.16, 0.28, rnd.y);
		float d = length(f - centro);
		if (d < radio) {
			float borde_int = smoothstep(radio, radio * 0.65, d);
			vec3 col_hueco = mix(color_sombra.rgb * 0.72, color_sombra.rgb * 0.95, clamp((f.y - centro.y + radio) / (radio * 2.0), 0.0, 1.0));
			col = mix(col, col_hueco, borde_int);
		}
	}

	// Borde exterior oscuro nítido para separar pisos
	float borde = step(UV.x, 0.012) + step(0.988, UV.x) + step(UV.y, 0.05) + step(0.94, UV.y);
	col = mix(col, color_sombra.rgb * 0.55, clamp(borde, 0.0, 1.0));

	// Destello dorado al hacer corte perfecto
	col += vec3(1.0, 0.96, 0.70) * destello_perfecto * 0.65;

	COLOR = vec4(col, 1.0);
}
