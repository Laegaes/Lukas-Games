shader_type spatial;
// Tiere: Comic-Look wie toon.gdshader, dazu bewegt die Grafikkarte Beine, Kopf, Ohren, Kiefer, Lider und Schwanz.
// UV = (Körperteil / 16, Anteil an der Drehung), UV2.x = Fellart / 4. Bauteile und Nummern: tools/blender/tiere.py
#include "res://shaders/licht.gdshaderinc"
#define GLANZ 1.0
#include "res://shaders/toon_licht.gdshaderinc"
uniform int art = 0;             // 0 Kuh, 1 Maus, 2 Schaf, 3 Pinguin, 4 Alien, 5 Vogel
uniform vec3 pv[16];             // Drehpunkte
uniform vec4 tint : source_color = vec4(1.0);
uniform float glow = 0.0;
uniform vec4 fell : source_color = vec4(0.984, 0.965, 0.918, 1.0);
uniform vec4 fleck : source_color = vec4(0.22, 0.18, 0.173, 1.0);
uniform float regen = 0.0;       // Flecken schillern
uniform float seed = 0.0;        // Fleckenmuster
uniform float gang = 0.0;        // 1 = läuft, die Schritte folgen dem zurückgelegten Weg
uniform float schritt = 2.6;     // Schritte pro Meter
uniform float eigen = 0.0;       // 1 = scripts/kuh.gd steuert, sonst lebt das Tier von allein
uniform vec3 kopf = vec3(0.0);   // nicken, drehen, neigen
uniform float kau = 0.0;         // Kaustärke
uniform float muh = 0.0;         // Maul auf
uniform float druck = 0.0;       // Stauchung beim Melken
uniform float euter = 0.0;
uniform float zu = 0.0;          // Augen zu
uniform float wedel = 0.0;       // Schwanzausschlag
uniform vec2 ohr = vec2(0.0);
uniform float hub = 0.0;         // hebt ein Vorderbein, 0..1
uniform vec2 blick = vec2(0.0);  // Pupillen
uniform vec4 auge = vec4(0.168, 1.28, 0.70, 0.20);              // Halbmesser, Höhe zu Breite, Pupille, schielt nach außen
uniform vec4 iris : source_color = vec4(0.35, 0.2, 0.1, 1.0);
uniform vec3 held = vec3(0.0, -999.0, 0.0);                    // Spieler oder rollender Laib: alle schauen hin
uniform float neugier = 7.0;     // ab hier Meter
uniform float dir = 1.0;         // -1 = Tier schaut im Spiel nach -Z
varying vec3 lp;
varying float fa;
varying flat vec4 bl;            // Blick x/y, Schreck, Pupille

mat3 rx(float a) { float s = sin(a), c = cos(a); return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c)); }
mat3 ry(float a) { float s = sin(a), c = cos(a); return mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c)); }
mat3 rz(float a) { float s = sin(a), c = cos(a); return mat3(vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1)); }
void dreh(inout vec3 v, inout vec3 n, mat3 m, vec3 p) { v = p + m * (v - p); n = m * n; }
float puls(float t, float a, float b) { return smoothstep(0.0, a, t) * (1.0 - smoothstep(b - a, b, t)); }
float blinzel(float t) { float f = fract(t * 0.21); return max(puls(f, 0.012, 0.035), puls(f - 0.05, 0.012, 0.035) * step(0.5, fract(t * 0.105))); }

void lider(inout vec3 v, inout vec3 n, int t, float z, float h) {     // h = Höhe zu Breite des Auges
	vec3 p = pv[t];
	v = p + (v - p) * vec3(1.0, 1.0 / h, 1.0);
	dreh(v, n, rx(1.95 * z), p);
	v = p + (v - p) * vec3(1.0, h, 1.0);
}

void vertex() {
	sonne = wolkenschatten((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz, TIME);
	int t = int(UV.x * 16.0 + 0.5);
	float w = UV.y;
	fa = floor(UV2.x * 4.0 + 0.5);
	lp = VERTEX;
	vec3 v = VERTEX, n = NORMAL;
	vec3 o = MODEL_MATRIX[3].xyz;
	float up = normalize(MODEL_MATRIX[1].xyz).y;
	float wild = 1.0 - smoothstep(0.80, 0.95, up);                 // fliegt oder purzelt: zappeln
	float T = TIME + fract((o.x * 0.17 + o.z * 0.31) * (1.0 - wild)) * 40.0;
	float lauf = max(gang, wild);
	float ph = mix((o.x + o.z) * schritt, TIME * 22.0, wild);
	float bein = sin(ph) * lauf;
	vec3 zu_h = (inverse(MODEL_MATRIX) * vec4(held, 1.0)).xyz * vec3(dir, 1.0, dir);
	float fern = distance(held, o);
	float nah = (1.0 - smoothstep(neugier * 0.7, neugier, fern)) * (1.0 - wild);
	float hinz = atan(zu_h.x, zu_h.z);
	nah *= 1.0 - smoothstep(1.9, 2.6, abs(hinz));                // ganz hinten sieht es ihn nicht
	float hy = clamp(hinz, -1.0, 1.0) * nah;
	float hx = clamp((pv[1].y + 0.4 - zu_h.y - 0.9) / max(length(zu_h.xz), 1.0), -0.5, 0.5) * nah;
	float sy = length(MODEL_MATRIX[1].xyz) / max(length(MODEL_MATRIX[0].xyz), 0.01) - 1.0;      // Track._swing staucht und streckt beim Hüpfen
	bl = vec4(clamp(hinz - hy, -0.5, 0.5) * nah + 0.25 * sin(T * 0.7) * (1.0 - nah), -hx * 0.4, wild, 0.0);
	if (eigen > 0.5) bl.xy = blick;
	if (art == 0) {                                                // ---- Kuh
		vec3 k = kopf;
		float ka = kau, m = muh, au = zu, wd = wedel, dr = druck;
		vec2 oh = ohr;
		float hop = 0.0;
		if (eigen < 0.5) {
			float ruhe = 1.0 - lauf;
			float schnuff = smoothstep(0.6, 0.9, sin(T * 0.23)) * ruhe;
			k = vec3(0.05 * sin(T * 0.9) + schnuff * 0.55 - lauf * 0.12 * sin(ph * 2.0), (0.35 * sin(T * 0.37) + 0.2 * sin(T * 0.91)) * ruhe, 0.08 * sin(T * 0.6));
			k = mix(k, vec3(hx, hy, 0.1 * sin(T * 0.8)), nah) + vec3(-0.3, 0.25 * sin(TIME * 13.0), 0.2 * sin(TIME * 17.0)) * wild;
			ka = smoothstep(-0.2, 0.3, sin(T * 0.51 + 1.0)) * ruhe;
			m = wild * (0.6 + 0.4 * sin(TIME * 9.0));
			au = blinzel(T) * (1.0 - wild);
			wd = 0.35 * sin(T * 2.3) * (0.5 + 0.5 * sin(T * 0.4)) + 0.7 * sin(TIME * 15.0) * wild;
			oh = vec2(puls(fract(T * 0.13), 0.02, 0.06), puls(fract(T * 0.13 + 0.4), 0.02, 0.06)) + 0.5 * lauf * sin(ph);
			hop = abs(sin(ph)) * 0.08 * gang;
		}
		if (t == 9) {
			float a = T * 7.5;
			v += vec3(sin(a) * 0.045, -0.02 + 0.03 * cos(a), 0.0) * ka;
			dreh(v, n, rx(0.42 * m), pv[9]);
			v.y -= 0.03 * m;
		} else if (t == 10 || t == 11) lider(v, n, t, max(au, wild * -0.25), 1.28);
		else if (t == 7) dreh(v, n, rz(0.5 * oh.x) * ry(-0.35 * oh.x), pv[7]);
		else if (t == 8) dreh(v, n, rz(-0.5 * oh.y) * ry(0.35 * oh.y), pv[8]);
		else if (t == 12 || t == 13) dreh(v, n, rz((t == 13 ? 1.0 : -1.0) * (0.25 * sin(T * 3.0) + 0.5 * lauf * sin(TIME * 16.0))), pv[t]);
		else if (t == 14) dreh(v, n, rx(-k.x * 0.8 + 0.12 * sin(T * 3.1) + 0.5 * bein) * rz(-k.y * 0.5 - k.z + 0.1 * sin(T * 2.6)), pv[14]);
		if (t == 1 || t >= 7 && t <= 14 && t != 12 && t != 13) {
			float q = t == 1 ? w : 1.0;
			if (t == 14) q = 0.6;
			dreh(v, n, ry(k.y * q) * rx(k.x * q) * rz(k.z * q), pv[1]);
		} else if (t >= 2 && t <= 5) {
			float s = (t == 2 || t == 5) ? 1.0 : -1.0;
			dreh(v, n, rx(-0.62 * s * bein * w - (t == 3 ? 0.7 * hub * w : 0.0)), pv[t]);
			v.y += max(cos(ph) * s, 0.0) * 0.12 * lauf * w * (1.0 - wild);
		} else if (t == 6) {
			float l = clamp((pv[6].y - v.y) / 0.9, 0.0, 1.0);
			dreh(v, n, rz(wd * (0.25 + 0.9 * l)) * rx(0.15 * abs(wd) + 0.5 * lauf), pv[6]);
		} else if (t == 15) {
			vec3 p = pv[15];
			v = p + (v - p) * vec3(1.0 - 0.12 * euter, 1.0 + 0.3 * euter, 1.0 - 0.12 * euter);
			v.x += 0.04 * sin(TIME * 20.0) * wild;
		}
		float atem = sin(T * 1.7) * 0.008;
		float hoch = smoothstep(0.25, 1.0, v.y);
		v.x *= 1.0 + (0.09 * dr + atem) * hoch;
		v.y = v.y * (1.0 - 0.11 * dr * hoch) + atem * hoch + hop;
	} else if (art == 1) {                                         // ---- Maus
		float s1 = sin(ph) * lauf, hop = abs(sin(ph)) * 0.2 * gang;
		float rast = step(0.72, fract(T * 0.11)) * (1.0 - lauf);   // putzt sich zwischendurch die Schnauze
		vec3 k = mix(vec3(0.08 * sin(T * 1.3), (0.5 * sin(T * 0.6) + 0.3 * sin(T * 1.7)) * (1.0 - lauf), 0.12 * sin(T * 0.9)), vec3(hx, hy, 0.12), nah);
		k += vec3(rast * (0.18 + 0.08 * sin(TIME * 18.0)), 0.0, 0.0);
		if (t == 9) v += vec3(0.0, 0.012 * sin(TIME * 21.0 + T), 0.012 * sin(TIME * 26.0)) * step(0.4, fract(T * 0.4));
		else if (t == 10 || t == 11) v.y = pv[t].y + (v.y - pv[t].y) * (1.0 - 0.9 * blinzel(T));
		else if (t == 12 || t == 13) {
			float q = t == 12 ? 1.0 : -1.0;
			dreh(v, n, rz(q * (0.1 * sin(T * 1.9) + 0.35 * puls(fract(T * 0.17 + q * 0.2), 0.02, 0.07) + 0.22 * abs(s1))) * rx(-0.25 * lauf * abs(cos(ph))), pv[t]);
		}
		if (t == 1 || t >= 9 && t <= 13) dreh(v, n, ry(k.y * w) * rx(k.x * w) * rz(k.z * w), pv[1]);
		else if (t == 2 || t == 3) {
			float q = t == 2 ? 1.0 : -1.0;
			dreh(v, n, rx(-0.95 * q * s1), pv[t]);
			v.y += max(cos(ph) * q, 0.0) * 0.08 * lauf;
		} else if (t == 6) dreh(v, n, ry(0.5 * sin(T * 2.0 - v.z * 2.0) + 0.3 * s1), pv[6]);
		else if (t == 7 || t == 8) {
			float q = t == 7 ? 1.0 : -1.0;
			dreh(v, n, rx(0.1 * q * s1 - rast * (1.0 + 0.15 * sin(TIME * 18.0))), pv[t]);
		}
		if (t == 14 || t == 7 || t == 8) v.y += (t == 14 ? 0.09 : 0.045) * lauf * abs(sin(ph - 0.7));      // der Laib federt nach
		dreh(v, n, rz(0.1 * s1), vec3(0.0));
		float st = 1.0 - 0.07 * cos(2.0 * ph) * gang + 0.012 * sin(T * 3.0);
		v = vec3(v.x / sqrt(st), v.y * st + hop, v.z / sqrt(st));
	} else {                                                       // ---- Schaf, Pinguin, Alien
		vec3 k = mix(vec3(0.05 * sin(T * 1.1), 0.4 * sin(T * 0.5), 0.06 * sin(T * 0.8)), vec3(hx, hy, 0.08 * sin(T * 2.0)), nah);
		float luft = clamp(sy * 6.0, -1.0, 1.0);
		if (t == 10 || t == 11) lider(v, n, t, max(blinzel(T) * (1.0 - wild), 0.5 * max(-sy * 5.0, 0.0)), auge.y);
		else if (t == 9) dreh(v, n, rx(0.5 * max(wild, nah * max(sin(TIME * 9.0), 0.0) * step(0.6, fract(T * 0.3)))), pv[9]);
		if (art == 2) {                                            // Schaf: Ohren schlackern, Beine strecken sich im Sprung
			if (t == 7 || t == 8) dreh(v, n, rz((t == 7 ? 1.0 : -1.0) * (0.12 * sin(T * 2.0) - 0.9 * luft - 0.7 * sin(TIME * 18.0) * wild)), pv[t]);
			if (t >= 2 && t <= 5) dreh(v, n, rx((t < 4 ? -1.0 : 1.0) * (0.75 * max(luft, 0.0)) + 0.9 * sin(TIME * 21.0 + float(t) * 1.7) * wild), pv[t]);
			if (t == 6) dreh(v, n, ry(0.5 * sin(T * 9.0) * step(0.6, fract(T * 0.2))), pv[6]);
			if (t == 0) v += n * 0.012 * sin(T * 1.8);
		} else if (art == 3) {                                     // Pinguin: watschelt, auf dem Bauch rudert er
			float pw = (o.x + o.z) * 4.2;
			float an = gang * (1.0 - wild);
			if (t == 7 || t == 8) {
				float q = t == 7 ? -1.0 : 1.0;
				dreh(v, n, rz(q * (0.12 + 0.35 * an + 0.12 * sin(T * 2.0) + 0.25 * an * sin(pw * 2.0) + wild * (0.7 + 0.5 * sin(TIME * 20.0)) + nah * 0.5 * max(sin(TIME * 12.0), 0.0))), pv[t]);
			} else if (t == 2 || t == 3) {
				float q = t == 2 ? 1.0 : -1.0;
				v.y += max(sin(pw) * q, 0.0) * 0.12 * an;
				dreh(v, n, rx((0.9 + 0.5 * sin(TIME * 16.0 * q)) * wild - max(sin(pw) * q, 0.0) * 0.3 * an), pv[t]);
			} else if (t == 14) dreh(v, n, rx(-0.35 * an - 0.5 * wild + 0.12 * sin(T * 4.0)) * rz(0.25 * sin(pw) * an), pv[14]);
			k = mix(k, vec3(-0.75, 0.2 * sin(T * 3.0), 0.0), wild);
			k.z -= 0.16 * sin(pw) * an;
			if (t != 2 && t != 3) dreh(v, n, rz(0.2 * sin(pw) * an), vec3(0.0, 0.1, 0.0));
		} else if (art == 5) {                                     // Vogel: gang = fliegt, sonst wippt und pickt er
			float q = t == 7 ? -1.0 : 1.0;
			if (t == 7 || t == 8) dreh(v, n, rz(q * gang * (1.2 + 0.9 * sin(TIME * 38.0))), pv[t]);
			if (t == 2 || t == 3) dreh(v, n, rx(1.2 * gang), pv[t]);
			if (t == 6) dreh(v, n, rx(0.25 * sin(TIME * 7.0) * step(0.5, fract(TIME * 0.4))), pv[6]);
			k = vec3(0.9 * max(sin(TIME * 14.0), 0.0) * step(0.75, fract(TIME * 0.23)), 0.7 * sign(sin(TIME * 1.3)) * step(0.0, sin(TIME * 2.9)), 0.25 * sign(sin(TIME * 1.9))) * (1.0 - gang);
		} else {                                                   // Alien: Fühler wackeln, winkt dem Spieler
			if (t == 12 || t == 13) dreh(v, n, rz((t == 12 ? 1.0 : -1.0) * (0.14 * sin(T * 2.6) - 0.6 * luft)) * rx(0.2 * sin(T * 2.1 + float(t)) + 0.5 * sin(TIME * 17.0) * wild), pv[t]);
			if (t == 7 || t == 8) {
				float q = t == 7 ? -1.0 : 1.0;
				float wink = t == 8 ? nah * (2.1 + 0.4 * sin(TIME * 11.0)) : 0.0;
				dreh(v, n, rz(q * (max(wink, 1.7 * max(luft, 0.0)) + 0.1 * sin(T * 1.7) + wild * (1.8 + 0.6 * sin(TIME * 19.0)))), pv[t]);
			}
			if (t == 2 || t == 3) dreh(v, n, rx(0.6 * max(luft, 0.0) + 0.8 * sin(TIME * 20.0 + float(t) * 3.1) * wild), pv[t]);
		}
		if (t == 1 || t >= 7 && t <= 13 && !(art > 2 && t < 9)) {
			vec3 q = k * w;
			dreh(v, n, ry(q.y) * rx(q.x) * rz(q.z), pv[1]);
		}
	}
	if (dir < 0.0) { v.xz = -v.xz; n.xz = -n.xz; }
	VERTEX = v;
	NORMAL = n;
}

float h3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float n3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 bunt(float h) { return clamp(abs(mod(h * 6.0 + vec3(0, 4, 2), 6.0) - 3.0) - 1.0, 0.0, 1.0) * 0.6 + 0.4; }

void fragment() {
	vec3 c = COLOR.rgb;
	float gl = 0.0;
	if (fa > 3.5) {                                                // Auge: Iris, Pupille, zwei Glanzlichter
		vec3 a = pv[lp.x < 0.0 ? 10 : 11];
		vec3 d = normalize((lp - a) / vec3(1.0, auge.y, 1.0));
		vec3 g = normalize(vec3((lp.x < 0.0 ? -auge.w : auge.w) + bl.x, bl.y, 1.0));
		float r = length(d - g);
		float pu = auge.z * (1.0 - 0.45 * bl.z);
		if (pu > 0.0) {
			c = mix(c, iris.rgb, 1.0 - smoothstep(pu - 0.012, pu + 0.012, r));
			c = mix(c, vec3(0.09, 0.06, 0.07), 1.0 - smoothstep(pu - 0.14, pu - 0.115, r));
		}
		float s1 = 1.0 - smoothstep(0.19, 0.215, length(d - normalize(g + vec3(-0.30, 0.42, 0.15))));
		float s2 = 1.0 - smoothstep(0.08, 0.1, length(d - normalize(g + vec3(0.26, -0.30, 0.1))));
		gl = max(s1, s2 * 0.8);
		c = mix(c, vec3(1.0), gl);
	} else if (fa > 0.5) {
		vec3 flk = regen > 0.5 ? bunt(lp.y * 0.35 + lp.z * 0.25 + TIME * 0.12) : fleck.rgb;
		if (fa > 2.5) c = c / vec3(0.22, 0.18, 0.173) * flk;
		else {
			float k = 0.0;
			if (fa < 1.5 && art == 3) {                            // Pinguin: Bauch und Herzgesicht hell
				float b = 1.0 - length((lp - vec3(0.0, 0.62, 0.1)) * vec3(2.6, 1.85, 1.0) * vec3(1.0, 1.0, 0.0));
				float g = 0.235 - min(length(lp.xy - vec2(0.135, 1.49)), length(lp.xy - vec2(-0.135, 1.49)));
				g = max(g, 0.2 - length(lp.xy - vec2(0.0, 1.34)));
				k = 1.0 - smoothstep(-0.006, 0.006, max(b, g) - 4.0 * max(0.12 - lp.z, 0.0));
			} else if (fa < 1.5) {
				vec3 q = lp + 0.12 * sin(lp.yzx * 5.0 + seed * 3.0);
				float f = n3(q * vec3(2.1, 1.9, 1.75) + seed * 11.3 + 3.0) - 0.575 - 0.5 * smoothstep(0.62, 0.35, lp.y) - 0.6 * smoothstep(0.75, 1.15, lp.z);
				float e = 0.33 - length((lp - pv[seed > 1.5 ? 10 : 11] + vec3(0.0, 0.0, 0.03)) * vec3(1.0, 0.95, 0.8));     // ein Auge hat immer einen Fleck
				f = max(f, e);
				k = smoothstep(-0.006, 0.006, f);
			}
			c = c / vec3(0.984, 0.965, 0.918) * mix(fell.rgb, flk, k);
		}
	}
	c = pow(max(c, vec3(0.0)), vec3(1.75)) * tint.rgb;
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	vec3 up = VIEW_MATRIX[1].xyz;
	IRRADIANCE = vec4(umgebung(NORMAL, up), 1.0);
	EMISSION = (c * 0.8 + 0.06) * rand_licht(NORMAL, VIEW, up) + (COLOR.a < 0.9 ? c * 1.6 : vec3(0.0)) + c * max(glow, gl * 0.6);
}
