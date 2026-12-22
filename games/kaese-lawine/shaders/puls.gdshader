shader_type spatial;
// Wie toon.gdshader, aber alles, was leuchtet (Alpha < 0.9), pulsiert: Turbofelder, Lava, Ringe, Fontänen
uniform vec4 tint : source_color = vec4(1.0);
uniform float glow = 0.0;
varying float wave;
void vertex() {
	wave = sin(TIME * 7.0 + VERTEX.z * 2.1 + VERTEX.x * VERTEX.x * 0.25 + VERTEX.y * 2.4);
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(1.75)) * tint.rgb;
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * rim * 0.35 + (COLOR.a < 0.9 ? c * (1.35 + 0.75 * wave) : vec3(0.0)) + c * glow;
}
void light() {
	float l = dot(NORMAL, LIGHT);
	float band = smoothstep(-0.05, 0.22, l) * 0.72 + smoothstep(0.45, 0.6, l) * 0.28;
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
}
