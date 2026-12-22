shader_type spatial;
// Der ganze Berg: Piste, Hang, Fels, Gipfel, Schanzen, Ziel und Trampelpfade. UV = (s, lat) wie in track.gd, alles andere rechnet der Shader je Bildpunkt,
// damit die Übergänge scharf sind. Bilder: textures/boden_*.webp (tools/boden_malen.py), Flecken: scripts/boden.gd
render_mode specular_disabled;
#include "res://shaders/licht.gdshaderinc"
uniform int art = 0;                     // 0 Wiese, 1 Schnee, 2 Lava, 3 Mond
uniform sampler2D bild : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D felsbild : filter_linear_mipmap, repeat_enable;
uniform sampler2D rausch : filter_linear_mipmap, repeat_enable;
uniform sampler2D flecken : filter_linear, repeat_disable;      // R Trampelpfad, G Schatten unter Bäumen
uniform vec3 g1; uniform vec3 g2; uniform vec3 side; uniform vec3 rock; uniform vec3 peak; uniform vec3 goal; uniform vec3 ramp1; uniform vec3 ramp2;
uniform vec3 weg; uniform vec3 strom;    // Trampelpfad, Zunge am Hang (Geröll, Eis, Lava, Fondue)
uniform vec3 blume1; uniform vec3 blume2;
uniform float strom_glut = 0.0;
uniform float breite = 0.02;             // Breite der Zungen, negativ = keine
uniform float gross = 8.0;               // Kantenlänge der Kachel in m
uniform float kraft = 1.0;               // Stärke der Pinselstruktur
uniform float fels_ab = 31.0;           // Abstand zur Mitte, ab dem Fels und Gipfel beginnen
uniform float gipfel_ab = 42.5;
uniform float ramps[5];
uniform float ziel = 610.0;
uniform vec3 pflaster; uniform vec4 gassen[8]; uniform float gassen_breit[8];      // Dorf: Wege von (quer, s) nach (quer, s), siehe scripts/dorf.gd
varying vec3 wpos;
varying float fern;
varying float schatten;

vec3 f(vec3 c) { return pow(c, vec3(1.75)); }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	fern = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}
void fragment() {
	float s = UV.x, lat = UV.y;
	vec2 p = wpos.xz;
	float d = abs(lat) - 72.0 * (1.0 - smoothstep(-14.0, 6.0, s)) + max(-175.0 - s, 0.0) - 44.0 * smoothstep(612.0, 652.0, s);     // Abstand zur Mitte, Rand der Piste = 16
	vec3 r = texture(rausch, p / 95.0).rgb;
	float rm = texture(rausch, p.yx / 31.0 + 0.3).g;
	vec4 t = texture(bild, p / gross);
	vec4 weit = texture(bild, vec2(p.x * 0.8 + p.y * 0.6, p.y * 0.8 - p.x * 0.6) / (gross * 3.3));
	float nah = 1.0 - smoothstep(12.0, 70.0, fern);
	vec3 st = mix(vec3(1.0), mix(weit.rgb, t.rgb, 0.35 + 0.65 * nah) * 2.0, kraft);
	float hoch = t.g + (rm - 0.5) * 0.8;                 // Halme und Buckel fransen jede Grenze aus
	vec2 fl = texture(flecken, vec2((p.x + 115.0) / 230.0, (p.y + 720.0) / 920.0)).rg * step(s, 719.0);
	float leucht = 0.0;

	// Grundfläche: gemähte Bahnen auf der Piste, Flecken auf dem Plateau, Wildwuchs am Hang
	float bahn = smoothstep(-0.10, 0.10, sin((s + (rm - 0.5) * 1.6) * 0.41888) + (t.g - 0.5) * 0.5);
	float platt = 1.0 - smoothstep(-6.0, 4.0, s) + smoothstep(608.0, 622.0, s);
	vec3 c = mix(f(g1), f(g2), mix(bahn, smoothstep(0.38, 0.62, r.r + (t.g - 0.5) * 0.4), platt));
	float hang = smoothstep(-0.5, 0.5, d - 15.4 + (hoch - 0.5) * 3.0);
	c = mix(c, f(side), hang);
	if (art == 0) c = mix(c, c * vec3(1.30, 1.06, 0.55), smoothstep(0.50, 0.78, r.g + (t.g - 0.5) * 0.3) * 0.55);       // sonnige, trockene Stellen
	c *= 0.86 + 0.28 * r.r;
	c *= st;

	// Trampelpfade
	float pfad = smoothstep(0.42, 0.60, fl.r + (hoch - 0.5) * 0.42);
	c = mix(c, f(weg) * (0.80 + 0.35 * rm) * mix(vec3(1.0), weit.rgb * 2.0, 0.5), pfad * 0.88);
	c *= 1.0 - 0.28 * smoothstep(0.30, 0.46, fl.r + (hoch - 0.5) * 0.42) * (1.0 - pfad);

	if (art == 0) {                                      // Blumen in Inseln
		float insel = smoothstep(0.55, 0.62, texture(rausch, p / 47.0 + 0.7).g + hang * 0.05) * (1.0 - pfad) * (1.0 - smoothstep(40.0, 110.0, fern));
		float b = smoothstep(0.42, 0.62, (t.a - 0.2) * 1.25 + 0.10) * insel;
		vec3 bc = mix(f(blume1), f(blume2), step(0.5, texture(rausch, p / 60.0).b));
		c = mix(c, mix(bc, vec3(0.95, 0.55, 0.06), smoothstep(0.78, 0.92, (t.a - 0.2) * 1.25)), b);
	} else if (art == 1) {                               // Glitzer, der mit dem Blick wandert
		float g = (t.a - 0.2) * 1.25;
		leucht += g * nah * pow(max(sin(p.x * 3.1 + p.y * 2.3 + dot(VIEW, vec3(9.0, 14.0, 5.0))), 0.0), 6.0) * 0.9;
	} else if (art == 2) {                               // Glut in den Ritzen, atmet
		float rand = max(smoothstep(12.0, 16.5, d + (hoch - 0.5) * 3.0), platt * 0.35 * step(s, 100.0));      // auf der Fahrbahn nur dunkle Ritzen, dort sollen Pfützen und Münzen leuchten
		float g = (t.a - 0.2) * 1.25 * smoothstep(mix(0.54, 0.42, rand), mix(0.74, 0.66, rand), r.g + hang * 0.12);
		float puls = 0.75 + 0.25 * sin(TIME * 1.3 + p.x * 0.4 + p.y * 0.3);
		c = mix(c, mix(vec3(0.20, 0.035, 0.03), vec3(1.0, 0.24, 0.02), rand), g * 0.9);
		leucht += g * 1.5 * puls * rand;
	} else {                                             // Löcher im Käsemond
		c = mix(c, c * vec3(0.80, 0.58, 0.34), clamp((t.a - 0.2) * 1.25, 0.0, 1.0) * mix(0.32, 0.55, smoothstep(11.0, 16.0, d)) * (0.35 + 0.65 * nah));      // auf der Fahrbahn schwächer
	}

	// Fels, Zungen und Gipfel gibt es nur am Hang: auf der Piste spart das vier Bildzugriffe
	float fels = 0.0;
	float piste = d;
	d -= 26.0 * smoothstep(600.0, 624.0, s) * smoothstep(18.0, 30.0, d);      // ums Dorf grüne Hügel statt Gipfel
	if (d > 16.0) {
		// Fels, darüber der Gipfel
		vec4 k = texture(felsbild, vec2(p.y, lat * 1.35) / 17.0);
		float unruhe = (r.g - 0.5) * 16.0 + (rm - 0.5) * 7.0;
		fels = smoothstep(-0.35, 0.35, (d - fels_ab + unruhe) * 0.22 + (k.a - 0.5) * 1.7);
		vec3 fc = f(rock) * mix(vec3(1.0), k.rgb * 2.0, art == 3 ? 0.6 : 0.95) * (0.85 + 0.3 * r.b);
		c *= 1.0 - 0.35 * smoothstep(-2.2, 0.0, (d - fels_ab + unruhe) * 0.22 + (k.a - 0.5) * 1.7) * (1.0 - fels);      // Fuss des Felsens
		c = mix(c, fc, fels);

		// Zungen, die vom Grat herunterlaufen
		float quer = texture(rausch, vec2(s / 70.0, 0.31 + sign(lat) * 0.2)).r + (texture(rausch, vec2(s / 26.0, d / 60.0)).g - 0.5) * 0.16;
		float zw = breite - abs(quer - 0.5) - max(24.0 - d, 0.0) * 0.0035 - max(18.0 - d, 0.0) * 0.05;
		float zunge = smoothstep(0.0, 0.004, zw + (t.g - 0.5) * 0.012);
		if (zunge > 0.0 || zw > -0.02) {
			float lauf = texture(rausch, vec2(s / (art == 3 ? 26.0 : 9.0), d / (art == 3 ? 40.0 : 22.0) + TIME * 0.035 * step(0.01, strom_glut))).g;
			vec3 zc = f(strom) * (0.65 + 0.7 * smoothstep(0.35, 0.65, lauf));
			if (strom_glut > 0.0) zc = mix(zc * vec3(0.45, 0.25, 0.3), zc * vec3(1.15, 1.25, 1.1), smoothstep(0.0, 0.014, zw + (lauf - 0.5) * 0.03));
			else zc *= mix(vec3(1.0), k.rgb * 2.0, 0.8);
			c = mix(c * (1.0 - 0.45 * smoothstep(-0.012, 0.0, zw)), zc, zunge);
			leucht = mix(leucht, strom_glut * (0.35 + 0.65 * smoothstep(0.0, 0.016, zw)), zunge);
		}

		float gz = (d - gipfel_ab + unruhe * 0.55) * 0.34 + (0.5 - k.a) * 1.5;
		float gipfel = smoothstep(-0.25, 0.25, gz);
		c = mix(c * (1.0 - 0.38 * smoothstep(-1.3, -0.1, gz)), f(peak) * (0.90 + 0.2 * weit.g), gipfel);
		leucht *= 1.0 - gipfel;
		if (art == 2) leucht += gipfel * 0.55;
	}

	// Ziel: Sand und Karo-Streifen
	float zs = smoothstep(-0.3, 0.3, s - ziel + 3.0 + (hoch - 0.5) * 1.5) * (1.0 - smoothstep(-0.6, 0.6, abs(lat) - 24.0 + (hoch - 0.5) * 3.0));
	zs *= 1.0 - smoothstep(-1.5, 1.5, s - 640.0 + (hoch - 0.5) * 6.0);
	c = mix(c, f(goal) * (0.92 + 0.16 * rm) * mix(vec3(1.0), weit.rgb * 2.0, 0.45), zs);
	if (s > ziel + 8.0) {                                // Dorfplatz und Gassen mit Kopfsteinen
		vec2 q = abs(vec2(lat, s - 663.0)) - vec2(12.0, 27.0);
		float weg_d = length(max(q, 0.0)) - 10.0;
		for (int i = 0; i < 8; i++) {
			vec2 a = vec2(lat, s) - gassen[i].xy, b = gassen[i].zw - gassen[i].xy;
			weg_d = min(weg_d, length(a - b * clamp(dot(a, b) / dot(b, b), 0.0, 1.0)) - gassen_breit[i]);
		}
		float da = smoothstep(0.35, -0.35, weg_d + (hoch - 0.5) * 1.4);
		vec2 k = vec2(lat, s * 1.25) / 0.78;
		float px = clamp(max(fwidth(k.x), fwidth(k.y)) * 1.3, 0.0, 1.0);
		k.x += 0.5 * mod(floor(k.y), 2.0) + 0.12 * sin(floor(k.y) * 2.7);
		vec2 e = abs(fract(k) - 0.5);
		float stein = smoothstep(0.47, 0.36 - px * 0.3, length(max(e - 0.22, 0.0)) + 0.22);
		float zufall = fract(sin(dot(floor(k), vec2(12.99, 78.23))) * 43758.5);
		vec3 pc = f(pflaster) * mix(1.0, 0.80 + 0.34 * zufall, 1.0 - px) * (0.9 + 0.2 * r.b);
		pc *= mix(mix(0.55, 1.06, stein), 0.93, px);
		pc = mix(pc, pc * 0.7, smoothstep(-0.9, -0.2, weg_d) * smoothstep(0.1, -0.2, weg_d));       // Randstein
		pc *= 1.0 - 0.35 * fl.g;
		c = mix(c, pc, da);
		leucht *= 1.0 - da;
	}
	float ks = step(abs(s - ziel - 1.0), 2.0) * step(piste, 15.5);
	c = mix(c, mix(vec3(0.05, 0.04, 0.05), vec3(0.86, 0.83, 0.76), mod(floor(lat) + floor(s), 2.0)) * (0.8 + 0.4 * t.g), ks * 0.9);

	// Schanzen: Bohlen mit Pfeilen bergab
	if (d < 17.2) for (int i = 0; i < 5; i++) {
		float u = s - ramps[i];
		if (u > -15.0 && u < 0.5 && d < 16.6 + (hoch - 0.5)) {
			float b = (u + 15.0) / 1.29;                  // zwölf Bohlen
			float fu = abs(fract(b) - 0.5);
			float mas = texture(rausch, vec2(lat / 24.0 + floor(b) * 0.37, b * 0.55)).b;
			float px = clamp(fwidth(b), 0.0, 0.5);
			vec3 h = f(ramp1) * (0.82 + 0.45 * mas) * (0.9 + 0.2 * fract(floor(b) * 0.618));
			float pf = abs(mod(lat + 8.0, 8.0) - 4.0) * 0.8 + mod(u + 15.0, 7.75);
			h = mix(h, f(ramp2) * (0.9 + 0.2 * mas), smoothstep(-0.06, 0.06, pf - 3.1) * smoothstep(0.06, -0.06, pf - 4.9));
			h *= 1.0 - 0.55 * smoothstep(0.44 - px, 0.47, fu) * (1.0 - px * 1.6);
			h *= mix(1.0, 1.25, smoothstep(-0.55, -0.35, u));                       // helle Absprungkante
			c = h;
			leucht = art == 2 ? 0.12 : 0.0;
		}
	}

	vec3 up = VIEW_MATRIX[1].xyz;
	float samt = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * (1.0 - fels);
	ALBEDO = min(c, vec3(0.95));
	ROUGHNESS = 1.0;
	IRRADIANCE = vec4(umgebung(NORMAL, up) * (1.0 - 0.45 * fl.g), 1.0);
	EMISSION = c * leucht + c * l_rand * samt * 0.35;
	schatten = (1.0 - fl.g * 0.75) * wolkenschatten(p, TIME);
}
void light() {
	DIFFUSE_LIGHT += stufen(dot(NORMAL, LIGHT), ATTENUATION * (LIGHT_IS_DIRECTIONAL ? schatten : 1.0)) * LIGHT_COLOR;
}
