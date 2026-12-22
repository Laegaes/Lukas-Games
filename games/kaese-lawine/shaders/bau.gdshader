shader_type spatial;
// Gebäude und Drumherum: wie toon.gdshader mit etwas Eigenlicht, dazu weicher Schatten zum Boden hin, unter Vorsprüngen und ein Hauch Farbverlauf.
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(1.75));
	vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	bool lamp = COLOR.a < 0.9;
	if (!lamp) {
		float wall = 1.0 - max(n.y, 0.0);
		float foot = 1.0 - smoothstep(-0.2, 1.7, wpos.y);
		vec3 warm = vec3(0.62, 0.5, 0.52);                                   // Schatten sind warm und nie schwarz
		c *= mix(vec3(1.0), warm, foot * foot * wall * 0.6);
		c *= mix(vec3(1.0), vec3(0.8, 0.74, 0.82), smoothstep(0.1, 0.9, -n.y));
		c *= 0.95 + 0.09 * smoothstep(0.0, 14.0, wpos.y);
	}
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * (rim * 0.35 + (lamp ? 1.6 : 0.0) + 0.58);
}
void light() {
	float l = dot(NORMAL, LIGHT);
	float band = smoothstep(-0.05, 0.22, l) * 0.72 + smoothstep(0.45, 0.6, l) * 0.28;
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
}
