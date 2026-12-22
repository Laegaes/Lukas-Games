shader_type spatial;
#include "res://shaders/licht.gdshaderinc"
// Fabrik: alles, was sich dreht, stampft oder läuft, bewegt die Grafikkarte. Aufbau der Netze: scripts/works.gd
// UV = (Fläche, Koordinate), UV2 = (Bewegung, Stärke), CUSTOM0 = Drehpunkt + Gruppe. ph/dens/alarm: ein Wert je Gruppe.
uniform float ph[8];
uniform float dens[8];
uniform float alarm[8];
uniform float gold = 0.0;
varying flat vec2 vm;            // Fläche, Gruppe
varying float vc;
varying float wy;                // Höhe über dem Boden

// Schlag mit Vorholen, Aufprall und Nachfedern: 0 = oben, 1 = ganz unten. u = Takt 0..1, Aufprall bei u = 0
float hit(float u) {
	float back = smoothstep(0.55, 0.82, u) * (1.0 - smoothstep(0.86, 0.97, u)) * -0.22;     // erst ausholen
	float down = smoothstep(0.88, 0.985, u);                                                // dann runter
	float up = 1.0 - smoothstep(0.1, 0.42, u);
	float wob = sin(u * 60.0) * exp(-u * 14.0) * 0.1;                                      // und nachfedern
	return u < 0.5 ? up - wob * step(0.02, u) - sin(max(u - 0.36, 0.0) * 40.0) * exp(-max(u - 0.36, 0.0) * 22.0) * 0.12 : back + down;
}

mat3 rot(int ax, float a) {
	float s = sin(a), c = cos(a);
	if (ax == 0) return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c));
	if (ax == 1) return mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c));
	return mat3(vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1));
}
void vertex() {
	int g = int(CUSTOM0.w + 0.5);
	int kind = int(UV2.x + 0.5);
	float a = UV2.y;
	float p = ph[g];
	vec3 pv = CUSTOM0.xyz;
	vm = vec2(UV.x, float(g));
	vc = UV.y;
	if (kind == 1) VERTEX.y -= a * hit(fract(p));                                              // stampfen
	else if (kind >= 2 && kind <= 4) {                                                         // drehen um x, y, z
		mat3 r = rot(kind - 2, 6.2832 * fract(p * a));
		VERTEX = pv + r * (VERTEX - pv);
		NORMAL = r * NORMAL;
	} else if (kind == 5) {                                                                    // schwenken
		float w = sin(1.5708 * p);                                                             // holt kurz aus, schwingt über und pendelt ein
		float e = smoothstep(-0.62, 0.62, w);
		mat3 r = rot(1, a * (e * 2.0 - 1.0 + sin(e * 6.2832) * -0.16));
		VERTEX = pv + r * (VERTEX - pv);
		NORMAL = r * NORMAL;
	} else if (kind == 6) VERTEX.y += mod(pv.z + p * a, pv.x);                                 // Aufzug: pv = (Höhe, -, Versatz)
	else if (kind == 7) VERTEX.y += abs(sin(3.1416 * p + pv.x * 3.0)) * a;                     // hüpfen
	else if (kind == 8) {                                                                      // Dampfwolke
		float f = fract(p * 0.5 + a);
		VERTEX = pv + (VERTEX - pv) * sin(3.1416 * f) + vec3(f * 0.8, f * 2.6, 0.0);
	} else if (kind == 10) {                                                                   // Pressenkopf: holt Luft, staucht beim Schlag
		float h = hit(fract(p)) * a;
		VERTEX = pv + (VERTEX - pv) * vec3(1.0 + h * 0.7, 1.0 - h, 1.0 + h * 0.7);
		VERTEX.y -= max(h, 0.0) * 0.4;
	} else if (kind == 11) {                                                                   // Dampfstoss im Takt aus dem Schlot
		float f = clamp(fract(p) * 1.5 - a, 0.0, 1.0);
		VERTEX = pv + (VERTEX - pv) * sin(3.1416 * sqrt(f)) + vec3(f * f * 1.2, f * 3.2 - f * f, a);
	} else if (kind == 13) {                                                                   // Dampf zischt seitlich beim Schlag, a = Seite
		float f = clamp(fract(p) * 2.6, 0.0, 1.0);
		VERTEX = pv + (VERTEX - pv) * sin(3.1416 * sqrt(f)) * 1.2 + vec3(a * f * 1.5, f * 0.5, 0.0);
	} else if (kind == 14) {
		float f = clamp(fract(p) * 3.0, 0.0, 1.0);
		VERTEX = pv + (VERTEX - pv) * sin(3.1416 * sqrt(f)) + vec3(0.0, f * 0.5, a * f * 1.1);
	} else if (kind == 12) {                                                                   // schnaufen
		float h = sin(6.2832 * p) * a;
		VERTEX = pv + (VERTEX - pv) * vec3(1.0 - h * 0.5, 1.0 + h, 1.0 - h * 0.5);
	} else if (kind == 9) VERTEX.y += a * sin(6.2832 * p + pv.x);                              // pumpen
	wy = VERTEX.y;
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(1.75));
	int m = int(vm.x + 0.5);
	int g = int(vm.y + 0.5);
	float lit = COLOR.a < 0.9 ? 1.6 : 0.0;
	if (m == 1) {                                          // Gummiband mit Stegen
		float f = fract((vc - ph[g]) * 3.0);
		c = mix(vec3(0.045, 0.04, 0.06), vec3(0.16, 0.145, 0.2), smoothstep(0.0, 0.08, f) * (1.0 - smoothstep(0.2, 0.28, f)));
	} else if (m == 2) {                                   // Glasrohr mit Milch
		float f = fract(vc - ph[g]);
		float blob = smoothstep(0.02, 0.12, f) * (1.0 - smoothstep(0.78, 0.92, f)) * step(0.02, dens[g]);
		c = mix(vec3(0.25, 0.55, 0.8), vec3(1.0, 0.98, 0.92), blob * 0.92);
		lit = 0.25;
	} else if (m == 3) {                                   // Ampel
		float bl = 0.65 + 0.35 * sin(TIME * 9.0);
		c = mix(vec3(0.1, 0.9, 0.2), vec3(1.0, 0.05, 0.03) * bl, alarm[g]);
		lit = 2.2;
	} else if (m == 4) {                                   // Schauglas
		c = vc < dens[g] ? vec3(1.0, 0.98, 0.92) : vec3(0.3, 0.6, 0.82);
		lit = 0.2;
	} else if (m == 5) {                                   // Lauflicht
		float on = step(0.5, fract(vc - TIME * 0.9));
		lit = 0.3 + 2.2 * on;
	} else if (m == 6) c = mix(c, vec3(1.0, 0.6, 0.06), gold);
	if (m == 6 && gold > 0.5) lit = 0.35;
	if (m == 0 || m == 6) {                                // Schatten zum Boden hin und unter Vorsprüngen
		vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		float foot = 1.0 - smoothstep(-0.2, 1.5, wy);
		c *= mix(vec3(1.0), vec3(0.62, 0.5, 0.52), foot * foot * (1.0 - max(n.y, 0.0)) * 0.6);
		c *= mix(vec3(1.0), vec3(0.72, 0.66, 0.78), smoothstep(0.1, 0.9, -n.y));
	}
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	vec3 up = VIEW_MATRIX[1].xyz;
	IRRADIANCE = vec4(umgebung(NORMAL, up), 1.0);
	EMISSION = c * (lit * 0.85 + 0.10) + (c * 0.8 + 0.06) * rand_licht(NORMAL, VIEW, up);
}
void light() { DIFFUSE_LIGHT += stufen(dot(NORMAL, LIGHT), ATTENUATION) * LIGHT_COLOR; }
