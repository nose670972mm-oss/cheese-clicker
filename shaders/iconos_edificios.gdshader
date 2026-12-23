shader_type canvas_item;

uniform int tipo_icono : hint_range(0, 10) = 0;

float sdBox(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

float sdCircle(vec2 p, float r) {
	return length(p) - r;
}

float sdTriangle(vec2 p, vec2 q) {
	p.x = abs(p.x);
	vec2 a = p - q * clamp(dot(p, q) / dot(q, q), 0.0, 1.0);
	vec2 b = p - q * vec2(clamp(p.x / q.x, 0.0, 1.0), 1.0);
	float s = -sign(q.y);
	vec2 d = min(vec2(dot(a, a), s * (p.x * q.y - p.y * q.x)),
				 vec2(dot(b, b), s * (p.y - q.y)));
	return -sqrt(d.x) * sign(d.y);
}

void fragment() {
	// Fondo cuadrado redondeado estilo medalla oscura
	vec2 p = UV - 0.5;
	float marco = sdBox(p, vec2(0.46)) - 0.04;
	if (marco > 0.0) discard;
	
	vec3 col = vec3(0.18, 0.11, 0.04); // Fondo base madera oscura
	
	if (tipo_icono == 0) {
		// 0: CURSOR AUTOMÁTICO (Flecha con pulso)
		float pulso = 1.0 + sin(TIME * 6.0) * 0.08;
		vec2 q = p * pulso;
		float punta = sdTriangle(q + vec2(0.0, 0.25), vec2(0.24, 0.34));
		float palo = sdBox(q - vec2(0.0, 0.18), vec2(0.06, 0.16));
		float d = min(punta, palo);
		if (d < 0.0) col = vec3(0.98, 0.98, 1.0);
		else if (d < 0.03) col = vec3(0.1, 0.1, 0.1);
		
	} else if (tipo_icono == 1) {
		// 1: RALLADOR MANUAL (Metal gris con agujeros)
		float cuerpo = sdBox(p - vec2(0.0, 0.03), vec2(0.22, 0.28));
		float asa = sdBox(p + vec2(0.0, 0.31), vec2(0.12, 0.04));
		if (asa < 0.0 && asa > -0.025) col = vec3(0.9, 0.65, 0.15);
		if (cuerpo < 0.0) {
			col = vec3(0.75, 0.78, 0.82);
			vec2 g = fract((p + 0.2) * 14.0) - 0.5;
			if (length(g) < 0.22 && abs(p.x) < 0.16 && abs(p.y - 0.03) < 0.22) {
				col = vec3(0.2, 0.22, 0.25);
			}
		}
		
	} else if (tipo_icono == 2) {
		// 2: RATÓN BECARIO (Orejas redondas, cara gris y nariz rosa)
		float oreja_izq = sdCircle(p - vec2(-0.20, -0.16), 0.13);
		float oreja_der = sdCircle(p - vec2(0.20, -0.16), 0.13);
		float cara = sdCircle(p - vec2(0.0, 0.06), 0.22);
		float nariz = sdCircle(p - vec2(0.0, 0.22), 0.05);
		if (min(oreja_izq, oreja_der) < 0.0) col = vec3(0.62, 0.64, 0.68);
		if (min(oreja_izq, oreja_der) < -0.05) col = vec3(0.95, 0.65, 0.72);
		if (cara < 0.0) col = vec3(0.68, 0.70, 0.74);
		if (nariz < 0.0) col = vec3(1.0, 0.45, 0.60);
		
	} else if (tipo_icono == 3) {
		// 3: VACA FELIZ (Blanca con mancha negra y hocico rosado)
		float cuernos = sdBox(p - vec2(0.0, -0.24), vec2(0.24, 0.04));
		float cabeza = sdBox(p - vec2(0.0, 0.0), vec2(0.22, 0.24)) - 0.05;
		float mancha = sdCircle(p - vec2(-0.10, -0.08), 0.11);
		float hocico = sdBox(p - vec2(0.0, 0.15), vec2(0.19, 0.10)) - 0.04;
		if (cuernos < 0.0) col = vec3(0.92, 0.85, 0.65);
		if (cabeza < 0.0) col = vec3(0.97, 0.97, 0.97);
		if (cabeza < 0.0 && mancha < 0.0) col = vec3(0.18, 0.18, 0.20);
		if (hocico < 0.0) col = vec3(0.98, 0.68, 0.75);
		
	} else if (tipo_icono == 4) {
		// 4: GRANJA LÁCTEA (Granero rojo)
		float techo = sdTriangle(p + vec2(0.0, 0.30), vec2(0.32, 0.22));
		float pared = sdBox(p - vec2(0.0, 0.12), vec2(0.25, 0.20));
		float puerta = sdBox(p - vec2(0.0, 0.18), vec2(0.10, 0.14));
		if (min(techo, pared) < 0.0) col = vec3(0.85, 0.18, 0.15);
		if (puerta < 0.0) col = vec3(0.95, 0.95, 0.95);
		
	} else if (tipo_icono == 5) {
		// 5: FÁBRICA CHEDDAR (Nave industrial con chimenea y humo)
		float nave = sdBox(p - vec2(-0.04, 0.14), vec2(0.26, 0.16));
		float chimenea = sdBox(p - vec2(0.16, -0.06), vec2(0.06, 0.22));
		float humo_y = fract(TIME * 0.8);
		float humo = sdCircle(p - vec2(0.16 + sin(TIME * 3.0) * 0.04, -0.26 - humo_y * 0.14), 0.06 * (1.0 - humo_y * 0.5));
		if (min(nave, chimenea) < 0.0) col = vec3(0.45, 0.48, 0.55);
		if (humo < 0.0) col = vec3(0.85, 0.85, 0.88);
		
	} else if (tipo_icono == 6) {
		// 6: CUEVA MADURACIÓN (Roca con queso dorado brillando dentro)
		float roca = sdCircle(p - vec2(0.0, 0.10), 0.34);
		float hueco = sdCircle(p - vec2(0.0, 0.16), 0.20);
		float queso_int = sdCircle(p - vec2(0.0, 0.18), 0.11);
		if (roca < 0.0 && p.y < 0.30) col = vec3(0.38, 0.36, 0.35);
		if (hueco < 0.0 && p.y < 0.30) col = vec3(0.08, 0.06, 0.05);
		if (queso_int < 0.0) col = vec3(1.0, 0.85, 0.15) * (0.9 + sin(TIME * 4.0) * 0.15);
		
	} else if (tipo_icono == 7) {
		// 7: BANCO SUIZO (Templo dorado con columnas)
		float fronton = sdTriangle(p + vec2(0.0, 0.32), vec2(0.34, 0.16));
		float base = sdBox(p - vec2(0.0, 0.26), vec2(0.32, 0.05));
		float col1 = sdBox(p - vec2(-0.18, 0.04), vec2(0.04, 0.18));
		float col2 = sdBox(p - vec2(0.0, 0.04), vec2(0.04, 0.18));
		float col3 = sdBox(p - vec2(0.18, 0.04), vec2(0.04, 0.18));
		float d = min(min(fronton, base), min(col1, min(col2, col3)));
		if (d < 0.0) col = vec3(0.98, 0.82, 0.22);
		
	} else if (tipo_icono == 8) {
		// 8: TEMPLO PARMESANO (Pirámide escalonada con sol detrás)
		float sol = sdCircle(p - vec2(0.0, -0.05), 0.28);
		float piramide = sdTriangle(p + vec2(0.0, 0.26), vec2(0.34, 0.52));
		if (sol < 0.0) col = vec3(1.0, 0.65, 0.15) * 0.65;
		if (piramide < 0.0) {
			col = vec3(0.95, 0.78, 0.20);
			if (fract(p.y * 12.0) < 0.2) col *= 0.75; // Escalones
		}
		
	} else if (tipo_icono == 9) {
		// 9: MINA LUNAR (Luna de queso con cráteres)
		float luna = sdCircle(p, 0.30);
		if (luna < 0.0) {
			col = vec3(0.98, 0.88, 0.32);
			float c1 = sdCircle(p - vec2(-0.10, -0.08), 0.07);
			float c2 = sdCircle(p - vec2(0.12, 0.06), 0.09);
			float c3 = sdCircle(p - vec2(-0.04, 0.15), 0.05);
			if (min(c1, min(c2, c3)) < 0.0) col = vec3(0.80, 0.62, 0.14);
		}
		
	} else {
		// 10: PORTAL LÁCTEO (Remolino dimensional animado)
		float r = length(p);
		float a = atan(p.y, p.x) + r * 10.0 - TIME * 4.0;
		if (r < 0.34) {
			float espiral = sin(a * 3.0) * 0.5 + 0.5;
			vec3 c_morado = vec3(0.65, 0.15, 0.95);
			vec3 c_cian = vec3(0.15, 0.92, 1.0);
			col = mix(c_morado, c_cian, espiral) * (1.2 - r * 1.5);
		}
	}
	
	// Borde dorado fino alrededor de la medalla del icono
	if (marco > -0.035) {
		col = vec3(0.92, 0.72, 0.18);
	}
	
	COLOR = vec4(col, 1.0);
}
