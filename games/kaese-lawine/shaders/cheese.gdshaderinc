// Käse-Skins. side: Seitenfläche, r: Abstand von der Mitte (0..1), a: Winkel (0..1), x: Breite, t: Zeit. Alpha = Leuchten
float ch(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float cn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(ch(i), ch(i + vec2(1, 0)), f.x), mix(ch(i + vec2(0, 1)), ch(i + vec2(1, 1)), f.x), f.y);
}
vec3 hue(float h) { return clamp(abs(mod(h * 6.0 + vec3(0, 4, 2), 6.0) - 3.0) - 1.0, 0.0, 1.0); }
float spots(vec2 p, float size) {    // unregelmäßige Punkte
	vec2 i = floor(p), f = fract(p) - 0.5;
	vec2 o = vec2(ch(i), ch(i + 7.0)) * 0.5 - 0.25;
	return 1.0 - step(size, length(f - o));
}
vec4 cheese_skin(int pat, vec3 c1, vec3 c2, vec3 c3, bool side, float r, float a, float x, float t) {
	vec2 q = vec2(cos(a * 6.28318), sin(a * 6.28318)) * r;
	vec2 tread = vec2(a * 18.0, x * 3.0);
	vec2 p = side ? q * 3.2 + 20.0 : tread;
	vec3 c = side ? c1 : c2;
	float g = 0.0;
	if (pat == 1) c = fract(a * 8.0) < 0.5 ? c1 : c2;                                 // Sektoren
	else if (pat == 2) c = mix(side ? c1 : c2, c3, spots(p * 1.2, 0.24));             // Punkte
	else if (pat == 3) c = mod(floor(p.x * 1.2) + floor(p.y * 1.2), 2.0) < 0.5 ? c1 : c2; // Karo
	else if (pat == 4) {                                                             // Melone
		c = side ? (r > 0.9 ? c2 : (r > 0.8 ? vec3(0.9, 1.0, 0.8) : c1)) : mix(c2, c2 * 0.4, step(0.5, fract(a * 9.0 + sin(x * 9.0) * 0.08)));
		if (side && r < 0.72 && r > 0.3) c = mix(c, c3, spots(p * 1.6, 0.13));
	} else if (pat == 5) {                                                           // Fußball
		float d = 9.0;
		for (int i = 0; i < 6; i++) {
			vec2 e = i == 0 ? vec2(0.0) : vec2(cos(float(i) * 1.2566), sin(float(i) * 1.2566)) * 0.78;
			d = min(d, length(q - e) - 0.2);
		}
		c = side ? (d < 0.0 ? c2 : c1) : (fract(a * 6.0) < 0.35 ? c2 : c1);
	} else if (pat == 6) {                                                           // Pizza
		c = side ? (r > 0.86 ? c2 : mix(c1, c1 * 0.86, cn(p * 5.0))) : c2;
		if (side && r < 0.82) { c = mix(c, c3, spots(p * 1.1, 0.27)); c = mix(c, vec3(0.2, 0.5, 0.15), spots(p * 1.7 + 3.0, 0.1)); }
	} else if (pat == 7) {                                                           // Lava
		float n = cn(p * 1.6 + t * 0.35) * 0.6 + cn(p * 3.4 - t * 0.5) * 0.4;
		float k = smoothstep(0.42, 0.56, n);
		c = mix(c2, mix(c1, c3, smoothstep(0.55, 0.75, n)), k); g = k;
	} else if (pat == 8) {                                                           // Galaxie
		float n = cn(p * 1.1 + t * 0.12) * 0.7 + cn(p * 2.7) * 0.3;
		c = mix(c2, c1, smoothstep(0.3, 0.8, n)); c = mix(c, c3, smoothstep(0.62, 0.85, cn(p * 1.4 + 9.0)) * 0.6);
		float st = step(0.965, ch(floor(p * 9.0))) * (0.5 + 0.5 * sin(t * 4.0 + ch(floor(p * 9.0)) * 90.0));
		c += st; g = 0.25 + st;
	} else if (pat == 9) {                                                           // Discokugel
		vec2 i = floor(p * 3.0), f = fract(p * 3.0);
		float s = pow(0.5 + 0.5 * sin(t * 5.0 + ch(i) * 40.0), 6.0);
		c = mix(c1 * (0.45 + 0.55 * ch(i + 3.0)), hue(ch(i) + t * 0.1), 0.35) + s; g = s * 0.8;
		if (min(f.x, f.y) < 0.1) { c = c2; g = 0.0; }
	} else if (pat == 10) { c = hue(a * (side ? 1.0 : 2.0) + r * 0.4 - t * 0.25) * 0.85 + 0.12; g = 0.45; }  // Regenbogen
	else if (pat == 11) {                                                            // Edelmetall
		float s = pow(0.5 + 0.5 * sin(a * 25.0 + r * 7.0 - t * 3.0), 10.0);
		c = mix(c1, c2, 0.5 + 0.5 * sin(a * 12.6 + r * 4.0)) + s * 0.6; g = 0.15 + s * 0.6;
	} else if (pat == 12) {                                                          // Donut
		c = side && r < 0.88 + 0.06 * sin(a * 50.0) ? c1 : c2;
		if (side && r < 0.28) c = c2 * 0.35;
		else if (side && r < 0.82) c = mix(c, hue(ch(floor(p * 2.4))), spots(p * 2.4, 0.13));
	} else if (pat == 13) {                                                          // Reifen
		c = side ? (r > 0.6 ? c2 : (r < 0.16 || fract(a * 5.0) < 0.4 ? c1 : c2 * 0.5)) : (fract(a * 26.0 + abs(x) * 3.0) < 0.3 ? c2 * 0.3 : c2);
	} else if (pat == 14) {                                                          // Dart
		bool e = fract(a * 10.0) < 0.5;
		c = r < 0.12 ? c3 : (r < 0.2 ? vec3(0.1, 0.5, 0.2) : ((r > 0.52 && r < 0.6) || (r > 0.86) ? (e ? c3 : vec3(0.1, 0.5, 0.2)) : (e ? c1 : c2)));
	} else if (pat == 15) {                                                          // Gesicht
		vec2 e = vec2(abs(q.y) - 0.3, q.x - 0.25);
		if (side) {
			if (length(e * vec2(1.3, 1.0)) < 0.14) c = c3;
			if (abs(r - 0.6) < 0.06 && q.x < -0.1) c = c3;
		}
	} else if (pat == 16) {                                                          // Schwarzes Loch
		float s = sin(a * 12.566 + r * 14.0 - t * 5.0);
		float k = side ? smoothstep(0.3, 0.42, r) : 1.0;
		c = mix(vec3(0.0), mix(c2, mix(c1, c3, r), smoothstep(-0.2, 0.9, s)), k); g = k * smoothstep(0.0, 1.0, s) * 1.3;
	}
	return vec4(c, g);
}
