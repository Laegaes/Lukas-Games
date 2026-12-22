shader_type spatial;
// Ferne Vögel: schlagen und gleiten im Kreis. INSTANCE_CUSTOM = Phase, Bahnradius, Höhe, Tempo
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec4 farbe : source_color = vec4(0.15, 0.17, 0.25, 1.0);
void vertex() {
	float a = INSTANCE_CUSTOM.x * 6.2832 + TIME * 0.22 * INSTANCE_CUSTOM.w;
	float t = TIME * 6.0 * INSTANCE_CUSTOM.w + INSTANCE_CUSTOM.x * 30.0;
	float schlag = sin(t) * smoothstep(-0.2, 0.5, sin(t * 0.13));       // flattern, dann gleiten
	vec3 p = VERTEX;
	p.y += abs(p.x) * (0.18 + 0.75 * schlag) - 0.25 * schlag;
	float r = 10.0 + 22.0 * INSTANCE_CUSTOM.y;
	vec3 m = vec3(cos(a) * r, INSTANCE_CUSTOM.z * 9.0 + sin(a * 2.0) * 1.5, sin(a) * r * 0.8);
	vec3 vor = normalize(vec3(-sin(a), 0.0, cos(a) * 0.8));
	vec3 seit = vec3(vor.z, 0.0, -vor.x);
	p.y += p.x * 0.35;                                                  // Schräglage
	VERTEX = m + seit * p.x + vec3(0.0, p.y, 0.0) + vor * p.z;
}
void fragment() { ALBEDO = farbe.rgb; }
