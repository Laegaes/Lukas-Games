shader_type sky;
// Himmel aller Berge: Verlauf, Sonne, nachts Sterne und ein Mond aus Käse.
uniform vec4 top : source_color = vec4(0.18, 0.52, 0.86, 1.0);
uniform vec4 hor : source_color = vec4(0.81, 0.92, 0.97, 1.0);
uniform vec4 sun : source_color = vec4(1.0, 0.94, 0.82, 1.0);
uniform float night = 0.0;
uniform float moon = 1.0;       // auf dem Mond selbst scheint keiner
float h3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
void sky() {
	float h = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 c = mix(hor.rgb, top.rgb, 1.0 - pow(1.0 - h, 5.0));
	if (night > 0.5) {
		vec3 q = EYEDIR * 60.0;
		vec3 id = floor(q);
		float r = h3(id);
		float d = length(fract(q) - 0.5);
		c += vec3(1.0, 0.95, 0.8) * step(0.955, r) * smoothstep(0.36, 0.08, d) * (0.35 + 0.65 * h3(id + 7.0)) * smoothstep(0.0, 0.12, EYEDIR.y);
		vec3 m = normalize(vec3(-0.46, 0.30, -1.0));      // Käsemond mit Löchern
		vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), m));
		vec2 p = vec2(dot(EYEDIR, x), dot(EYEDIR, cross(m, x))) / 0.095;
		if (moon > 0.5 && dot(EYEDIR, m) > 0.0) {
			float a = length(p);
			float holes = min(min(length(p - vec2(0.35, 0.3)) - 0.2, length(p - vec2(-0.4, 0.1)) - 0.26), min(length(p - vec2(0.1, -0.5)) - 0.17, length(p - vec2(-0.2, 0.62)) - 0.12));
			vec3 mc = mix(vec3(0.62, 0.42, 0.08), vec3(1.0, 0.82, 0.32), smoothstep(-0.02, 0.03, holes));
			c = mix(c, mc, smoothstep(1.0, 0.96, a));
			c += vec3(0.35, 0.28, 0.12) * exp(-max(a - 1.0, 0.0) * 1.6) * 0.5 * step(1.0, a);
		}
	} else {
		float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		c += sun.rgb * (smoothstep(0.9975, 0.9982, s) + pow(s, 90.0) * 0.35);
	}
	COLOR = c;
}
