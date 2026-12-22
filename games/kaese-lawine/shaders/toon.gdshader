shader_type spatial;
// Comic-Look für alles: weiche Licht-Stufe, Randlicht, Wind. Vertexfarbe mit Alpha < 0.9 leuchtet.
uniform float wind = 0.0;
uniform float ground = 0.0;      // 1 = Boden mit Struktur
uniform vec4 tint : source_color = vec4(1.0);
uniform float glow = 0.0;
varying vec3 wpos;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (wind > 0.0) {
		float s = sin(TIME * 1.9 + wpos.x * 0.35 + wpos.z * 0.25) + 0.4 * sin(TIME * 4.3 + wpos.z);
		VERTEX.x += s * wind * VERTEX.y * VERTEX.y;
	}
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(1.75)) * tint.rgb;
	if (ground > 0.5) {
		float n = vn(wpos.xz * 0.9) * 0.55 + vn(wpos.xz * 3.7) * 0.3 + vn(wpos.xz * 0.12) * 0.6;
		c *= 0.72 + 0.4 * n;
	}
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * (1.0 - ground);
	EMISSION = c * rim * 0.35 + (COLOR.a < 0.9 ? c * 1.6 : vec3(0.0)) + c * glow;
}
void light() {
	float l = dot(NORMAL, LIGHT);
	float band = smoothstep(-0.05, 0.22, l) * 0.72 + smoothstep(0.45, 0.6, l) * 0.28;
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
}
