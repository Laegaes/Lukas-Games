// Gemeinsames Licht aller Modelle. Farben kommen je Berg und Stimmung aus scripts/stimmung.gd (globale Werte, siehe project.godot).
global uniform vec3 l_himmel;       // weiches Licht von oben, färbt die Schatten
global uniform vec3 l_grund;        // Widerschein vom Boden
global uniform vec3 l_rand;         // Randlicht
global uniform vec4 l_wolke;        // Wolkenschatten: Stärke, Zug x, Zug z, frei

vec3 umgebung(vec3 n, vec3 up) { return mix(l_grund, l_himmel, smoothstep(-0.9, 0.9, dot(n, up))); }
vec3 rand_licht(vec3 n, vec3 v, vec3 up) {
	float r = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	return l_rand * (r * r * r * (0.35 + 0.65 * clamp(dot(n, up) * 0.7 + 0.5, 0.0, 1.0)));
}
float wolkenschatten(vec2 p, float t) {     // 1 = Sonne
	p = p * 0.045 - l_wolke.yz * t;
	float a = sin(p.x + 1.3 * sin(p.y * 0.71)) + sin(p.y * 1.13 + 1.7 * sin(p.x * 0.53 + 2.0)) + 0.35 * sin(p.x * 2.7 + p.y * 2.1);
	return 1.0 - l_wolke.x * smoothstep(0.35, 1.05, a);
}
// Zwei weiche Stufen mit warmem Saum an der Schattengrenze. a = Schatten der Karte
vec3 stufen(float l, float a) {
	float hell = (smoothstep(-0.10, 0.24, l) * 0.66 + smoothstep(0.34, 0.68, l) * 0.34) * a;
	return hell * mix(vec3(1.32, 0.80, 0.58), vec3(1.0), smoothstep(0.05, 0.62, hell)) / PI;
}
