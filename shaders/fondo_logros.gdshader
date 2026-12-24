shader_type canvas_item;

uniform int calidad : hint_range(0, 2) = 2;
uniform vec4 color_oro_claro : source_color = vec4(1.0, 0.86, 0.28, 1.0);
uniform vec4 color_oro_oscuro : source_color = vec4(0.84, 0.56, 0.08, 1.0);
uniform vec4 color_rayo : source_color = vec4(1.0, 0.96, 0.72, 0.18);
uniform vec4 color_hueco : source_color = vec4(0.72, 0.44, 0.04, 1.0);

void fragment() {
	float aspecto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 centro = (UV - 0.5) * vec2(aspecto, 1.0);
	float dist = length(centro);
	
	vec3 col = mix(color_oro_claro.rgb, color_oro_oscuro.rgb, smoothstep(0.0, 0.9, dist));
	
	// Rayos de gloria girando desde el centro
	float ang = atan(centro.y, centro.x) + TIME * 0.14;
	float rayos = smoothstep(0.35, 0.65, sin(ang * 18.0) * 0.5 + 0.5);
	col = mix(col, color_rayo.rgb, rayos * color_rayo.a * clamp(1.0 - dist * 0.5, 0.0, 1.0));
	
	// Agujeros vectoriales suaves de fondo
	if (calidad >= 1) {
		vec2 p = (vec2(UV.x * aspecto, UV.y) + vec2(TIME * 0.04, -TIME * 0.03)) * 4.0;
		vec2 f = fract(p) - 0.5;
		vec2 id = floor(p);
		float rnd = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
		if (rnd > 0.45) {
			float r = mix(0.10, 0.22, rnd);
			float d = length(f - (vec2(rnd, fract(rnd * 13.7)) - 0.5) * 0.25);
			float m = 1.0 - smoothstep(r - 0.015, r, d);
			col = mix(col, color_hueco.rgb, m * 0.45);
		}
	}
	
	col *= clamp(1.0 - dist * 0.35, 0.72, 1.0);
	COLOR = vec4(col, 1.0);
}
