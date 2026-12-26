shader_type canvas_item;

uniform vec4 color_fantasma : source_color = vec4(1.0, 0.15, 0.15, 1.0);
uniform bool usar_color_original = false;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.05) {
		discard;
	}
	
	if (usar_color_original) {
		COLOR = tex;
	} else {
		float es_blanco_ojo = step(0.82, tex.r) * step(0.82, tex.g) * step(0.82, tex.b);
		float es_pupila = step(tex.r + tex.g + tex.b, 0.35);
		float es_cuerpo = (1.0 - es_blanco_ojo) * (1.0 - es_pupila);
		
		float lum = max(tex.r, max(tex.g, tex.b));
		vec3 cuerpo_tenido = color_fantasma.rgb * clamp(lum * 1.25, 0.55, 1.15);
		
		vec3 final_rgb = mix(tex.rgb, cuerpo_tenido, es_cuerpo);
		COLOR = vec4(final_rgb, tex.a);
	}
}
