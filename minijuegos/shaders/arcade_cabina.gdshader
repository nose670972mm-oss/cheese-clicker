shader_type canvas_item;

uniform bool es_crt = true;
uniform float intensidad_scanlines : hint_range(0.0, 0.5) = 0.14;

void fragment() {
	if (es_crt) {
		// Efecto vidrio CRT sutil: líneas de escaneo horizontales + viñeta en esquinas del monitor
		vec2 uv_c = UV * 2.0 - 1.0;
		float vineta = 1.0 - dot(uv_c * uv_c, uv_c * uv_c) * 0.16;
		float scan = 1.0 - intensidad_scanlines * (0.5 + 0.5 * sin(UV.y * 620.0));
		float reflejo = smoothstep(0.65, 0.0, length(UV - vec2(0.22, 0.18))) * 0.06;
		COLOR = vec4(vec3(reflejo), (1.0 - vineta * scan) * 0.55);
	} else {
		// Textura metálica/plástica oscura granulada para la carcasa de la máquina
		float grano = fract(sin(dot(floor(UV * vec2(320.0, 240.0)), vec2(12.9898, 78.233))) * 43758.5453);
		vec3 base = mix(vec3(0.07, 0.06, 0.10), vec3(0.12, 0.10, 0.17), UV.y);
		base += (grano - 0.5) * 0.025;
		COLOR = vec4(base, 1.0);
	}
}
