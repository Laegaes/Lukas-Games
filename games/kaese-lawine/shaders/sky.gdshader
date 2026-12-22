shader_type sky;
// Himmel aller Berge: Verlauf, Sonne, Wolkenband, Bergketten am Horizont, nachts Sterne und ein Mond aus Käse, auf dem Mond die Erde.
// Bilder: textures/ferne_*.webp (tools/ferne_malen.py) und textures/wolken.webp (tools/blender/wolken.py). Farben setzt scripts/stimmung.gd
uniform int art = 0;                    // Berg wie in Maps.LIST
uniform vec4 top : source_color = vec4(0.18, 0.52, 0.86, 1.0);
uniform vec4 hor : source_color = vec4(0.81, 0.92, 0.97, 1.0);
uniform vec4 sun : source_color = vec4(1.0, 0.94, 0.82, 1.0);
uniform vec4 dunst : source_color = vec4(0.81, 0.9, 0.95, 1.0);      // wie der Nebel am Boden, damit Gelände und Ferne verschmelzen
uniform vec4 berg : source_color = vec4(0.4, 0.5, 0.42, 1.0);
uniform vec4 kuppe : source_color = vec4(1.0);                       // Schnee, Lava, Käse
uniform vec4 dunkel : source_color = vec4(0.3, 0.42, 0.7, 1.0);      // Schattenseite
uniform sampler2D ferne : filter_linear, repeat_enable;
uniform sampler2D wolken : filter_linear, repeat_enable;
uniform sampler2D rausch : filter_linear_mipmap, repeat_enable;
uniform vec4 tal1 : source_color = vec4(0.3, 0.5, 0.2, 1.0);       // Talboden weit unten, zwei Farben und Seen (oder Lava)
uniform vec4 tal2 : source_color = vec4(0.5, 0.6, 0.3, 1.0);
uniform vec4 see : source_color = vec4(0.4, 0.7, 0.9, 1.0);
uniform float bewoelkt = 1.0;
uniform float night = 0.0;
uniform float moon = 1.0;       // auf dem Mond selbst scheint keiner
float h3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

vec3 sterne(vec3 e, float t) {
	vec3 q = e * 60.0;
	vec3 id = floor(q);
	float r = h3(id);
	float d = length(fract(q) - 0.5);
	float an = step(0.948, r) * smoothstep(0.34 * (0.4 + 0.6 * h3(id + 3.0)), 0.02, d);
	return mix(vec3(0.75, 0.85, 1.0), vec3(1.0, 0.86, 0.62), h3(id + 9.0)) * an * (0.45 + 0.55 * sin(t * (0.8 + 2.0 * h3(id + 5.0)) + r * 900.0)) * 1.3;
}
vec2 kugel(vec3 e, vec3 m) {            // Ebene um die Richtung m
	vec3 x = normalize(cross(m, vec3(0.0, 1.0, 0.0)));
	return vec2(dot(e, x), dot(e, cross(x, m)));
}

void sky() {
	vec3 e = EYEDIR;
	float el = asin(clamp(e.y, -1.0, 1.0));
	float az = atan(e.x, -e.z) / PI;
	float h = clamp(e.y, 0.0, 1.0);
	vec3 c = mix(hor.rgb, top.rgb, 1.0 - pow(1.0 - h, 4.2));
	if (AT_CUBEMAP_PASS) COLOR = c;
	else {
		bool dunkle_nacht = night > 0.5 || art == 3;
		float s = max(dot(e, LIGHT0_DIRECTION), 0.0);
		if (dunkle_nacht) {
			vec3 band = normalize(vec3(0.5, 0.62, 0.6));                 // Milchstrasse
			float w = abs(dot(e, band));
			float m = textureLod(rausch, vec2(az * 3.0, el * 1.3), 0.0).g;
			c += vec3(0.30, 0.28, 0.52) * smoothstep(0.34, 0.0, w + (m - 0.5) * 0.35) * (0.25 + m) * 0.30;
			c += sterne(e, TIME) * smoothstep(0.0, 0.10, e.y);
			float zt = TIME / 7.0;                                       // ab und zu eine Sternschnuppe
			float n = floor(zt), ft = fract(zt) * 9.0;
			if (ft < 1.0) {
				vec3 a = normalize(vec3(h3(vec3(n)) * 1.6 - 0.8, 0.30 + 0.25 * h3(vec3(n + 3.0)), -1.0));
				vec2 p = kugel(e, a) - vec2(0.34, -0.14) * ft;
				vec2 rt = normalize(vec2(0.34, -0.14));
				float l = dot(p, rt);
				c += vec3(1.0, 0.95, 0.8) * smoothstep(0.004, 0.0, abs(dot(p, vec2(-rt.y, rt.x)))) * smoothstep(-0.16, 0.0, l) * step(l, 0.0) * step(0.0, dot(e, a)) * sin(ft * PI);
			}
			if (night > 0.5 && art == 1) {                               // Polarlicht
				float v = textureLod(rausch, vec2(az * 1.6 + TIME * 0.004, 0.2), 0.0).g + 0.12 * sin(az * 34.0 + TIME * 0.25);
				float y = (el - 0.16 - (v - 0.5) * 0.30) / 0.34;
				c += mix(vec3(0.10, 1.0, 0.45), vec3(0.55, 0.25, 1.0), clamp(y, 0.0, 1.0)) * smoothstep(0.0, 0.06, y) * exp(-max(y, 0.0) * 3.2) * (0.35 + 0.65 * textureLod(rausch, vec2(az * 9.0 - TIME * 0.01, 0.6), 0.0).b) * 0.75;
			}
		}
		if (night > 0.5 && moon > 0.5) {
			vec3 m = normalize(vec3(-0.36, 0.25, -1.0));      // Käsemond mit Löchern
			vec2 p = kugel(e, m) / 0.095;
			if (dot(e, m) > 0.0) {
				float a = length(p);
				float holes = min(min(length(p - vec2(0.35, 0.3)) - 0.2, length(p - vec2(-0.4, 0.1)) - 0.26), min(length(p - vec2(0.1, -0.5)) - 0.17, length(p - vec2(-0.2, 0.62)) - 0.12));
				vec3 mc = mix(vec3(0.62, 0.42, 0.08), vec3(1.0, 0.82, 0.32), smoothstep(-0.02, 0.03, holes)) * (0.72 + 0.35 * dot(p, vec2(-0.5, 0.6)));
				c = mix(c, mc, smoothstep(1.0, 0.96, a));
				c += vec3(0.35, 0.28, 0.12) * exp(-max(a - 1.0, 0.0) * 1.6) * 0.5 * step(1.0, a);
			}
		} else if (art == 3) {                               // die Erde
			vec3 m = normalize(vec3(-0.34, 0.27, -1.0));
			vec2 p = kugel(e, m) / 0.125;
			float a = length(p);
			if (dot(e, m) > 0.0) {
				if (a < 1.03) {
					vec3 n = vec3(p, sqrt(max(1.0 - a * a, 0.0)));
					vec2 g = vec2(atan(n.x, n.z) * 0.13 + TIME * 0.0012, asin(clamp(n.y, -1.0, 1.0)) * 0.15);
					float land = smoothstep(0.52, 0.535, textureLod(rausch, g + 0.18, 0.0).g + (textureLod(rausch, g * 2.0, 0.0).b - 0.5) * 0.10);
					vec3 ec = mix(vec3(0.03, 0.17, 0.52), mix(vec3(0.10, 0.36, 0.08), vec3(0.62, 0.48, 0.20), smoothstep(0.4, 0.65, textureLod(rausch, g * 1.5 + 0.5, 0.0).g)), land);
					ec = mix(ec, vec3(0.92, 0.96, 1.0), max(smoothstep(0.80, 0.88, abs(n.y)), smoothstep(0.54, 0.66, textureLod(rausch, g * vec2(1.3, 2.6) + vec2(TIME * 0.0009, 0.6), 0.0).g) * 0.9));
					float li = smoothstep(-0.15, 0.75, dot(n, normalize(vec3(-0.55, 0.45, 0.62))));
					ec *= 0.05 + 1.15 * li;
					ec += vec3(0.20, 0.50, 1.0) * pow(1.0 - n.z, 3.0) * (0.15 + li) * 0.8;
					c = mix(c, ec, smoothstep(1.03, 1.0, a));
				}
				c += vec3(0.12, 0.30, 0.75) * exp(-max(a - 1.0, 0.0) * 6.0) * step(1.0, a) * 0.45;
			}
		}
		if (night < 0.5) {
			c += sun.rgb * (smoothstep(0.9975, 0.9984, s) * 1.4 + pow(s, 220.0) * 0.45 + pow(s, 14.0) * 0.20 * (art == 3 ? 0.0 : 1.0));
		}

		if (bewoelkt > 0.0) {                                // Wolkenband, zieht langsam, oben ein Hauch Schleier
			vec2 wu = vec2(az + TIME * 0.00055, 1.0 - (el - 0.055) / 0.736);
			float w0 = clamp(e.y * 3.0, 0.0, 1.0);
			float schleier = textureLod(rausch, vec2(az * 2.0 + el * 0.7 - TIME * 0.0008, el * 5.0), 0.0).g;
			c = mix(c, mix(hor.rgb, vec3(1.0), 0.5) * (1.0 - night * 0.9), smoothstep(0.50, 0.95, schleier) * 0.35 * w0 * bewoelkt);
			if (wu.y > 0.0 && wu.y < 1.0) {
				vec4 w = textureLod(wolken, wu, 0.0);
				vec3 schatt = mix(dunkel.rgb, hor.rgb, 0.45);
				vec3 wc = mix(schatt, mix(sun.rgb, vec3(1.0), 0.6) * (1.0 - night * 0.8), smoothstep(0.42, 0.98, w.r));
				if (art == 2) wc = mix(vec3(0.060, 0.026, 0.040), vec3(0.62, 0.16, 0.05), smoothstep(0.86, 0.45, w.r) * smoothstep(0.45, 0.0, el));      // Rauchwolken, von unten angeglüht
				wc = mix(wc, hor.rgb, smoothstep(0.26, 0.02, el) * 0.65);
				c = mix(c, wc, w.a * smoothstep(0.0, 0.06, wu.y) * bewoelkt);
			}
		}

		float v = (el * 1.5 + 0.045) / 0.40906;
		if (v < 1.0) {                                       // Bergketten, das Wahrzeichen steht rechts vom Weg
			vec2 u = vec2(az * 1.5 + 0.255, clamp(1.0 - v, 0.0, 0.998));
			if (art == 2) {                                  // Rauchfahne über dem Krater
				float ra = (fract(u.x) - 0.334) * PI, rh = el * 1.5 - 0.215;
				if (rh > -0.02 && rh < 0.55) {
					float stoss = floor(TIME / 23.0), st = fract(TIME / 23.0) * 23.0;      // alle 23 s hustet er
					float aus = smoothstep(12.0, 12.6, st) * smoothstep(18.0, 15.5, st);
					float q = ra - 0.9 * rh * rh;
					float b = 0.045 + rh * 0.36;
					float k = textureLod(rausch, vec2(ra * 1.7 - rh * 0.5, -rh * 1.5 + TIME * 0.012), 0.0).g;
					float f = smoothstep(b, b * 0.45, abs(q) + (k - 0.5) * b * 1.7) * smoothstep(-0.02, 0.01, rh) * smoothstep(0.52, 0.15, rh);
					vec3 rc = mix(vec3(0.050, 0.022, 0.036), vec3(0.24, 0.085, 0.07), smoothstep(0.35, 0.7, k));
					rc += vec3(1.0, 0.24, 0.03) * exp(-max(rh, 0.0) * 16.0) * (0.7 + 0.3 * sin(TIME * 2.3) + 2.0 * aus);
					c = mix(c, rc, f * 0.94);
					if (aus > 0.0) for (int i = 0; i < 12; i++) {      // Lavabrocken im Bogen
						float z = h3(vec3(float(i), stoss, 1.0)), zeit = fract(TIME * 0.42 + z * 7.0);
						vec2 b2 = vec2((z - 0.42) * 0.34 * zeit, (0.30 + 0.16 * h3(vec3(float(i), 2.0, 5.0))) * zeit - 0.36 * zeit * zeit);
						c = mix(c, mix(vec3(1.0, 0.80, 0.25), vec3(0.9, 0.16, 0.02), zeit), smoothstep(0.0075, 0.004, length(vec2(ra, rh) - b2)) * aus);
					}
				}
			}
			vec4 t = textureLod(ferne, u, 0.0);
			vec3 stein = berg.rgb;
			vec3 hell = sun.rgb * (1.0 - night * 0.86), schatt = dunkel.rgb * (1.0 - night * 0.6);
			vec3 b = mix(stein, kuppe.rgb, art == 2 ? 0.0 : t.b) * mix(schatt, hell, smoothstep(0.10, 0.85, t.r));
			if (art == 2) b = mix(b, kuppe.rgb * (1.2 + 0.25 * sin(TIME * 1.1 + u.x * 60.0)), smoothstep(0.3, 0.7, t.b));
			float nebel = clamp(t.g * 0.60 + smoothstep(0.34, 0.06, v) * 0.62, 0.0, 1.0);
			if (art == 3) nebel *= 0.75;
			b = mix(b, dunst.rgb, nebel);
			c = mix(c, b, smoothstep(0.02, 0.98, t.a) * step(0.0, v));
			if (el < 0.0) {                                  // der Talboden tief unten
				vec2 q = e.xz / max(-e.y, 0.004) * 0.21;
				float fern = length(q);
				float lod = clamp(log2(fern * 0.55), 0.0, 6.0);
				float n = textureLod(rausch, q * 0.17, lod).g, n2 = textureLod(rausch, q * 0.055 + 0.4, lod).r, n3 = textureLod(rausch, q * 0.6, lod + 1.0).b;
				vec3 tc = mix(tal1.rgb, tal2.rgb, smoothstep(0.40, 0.60, n)) * (0.75 + 0.5 * n3);
				float w = smoothstep(0.60, 0.615, n2 + (n - 0.5) * 0.25);
				tc = mix(tc, see.rgb, w);
				tc = mix(tc * (night > 0.5 ? 0.12 : 1.0), dunst.rgb, clamp(0.42 + fern * 0.07, 0.0, 0.97));
				c = mix(c, tc, smoothstep(0.075, 0.03, v));
			}
		}
		COLOR = c;
	}
}
