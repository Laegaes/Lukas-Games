shader_type spatial;
// Comic-Look für alles: warme Licht-Stufen, farbige Schatten, Randlicht, Wind. Vertexfarbe mit Alpha < 0.9 leuchtet.
#include "res://shaders/licht.gdshaderinc"
uniform float wind = 0.0;
uniform float ground = 0.0;      // 1 = matt, ohne Glanz und Randlicht
uniform vec4 tint : source_color = vec4(1.0);
uniform float glow = 0.0;
varying float sonne;             // Wolkenschatten
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sonne = wolkenschatten(w.xz, TIME);
	if (wind > 0.0) {
		float s = sin(TIME * 1.9 + w.x * 0.35 + w.z * 0.25) + 0.4 * sin(TIME * 4.3 + w.z);
		VERTEX.x += s * wind * VERTEX.y * VERTEX.y;
	}
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(1.75)) * tint.rgb;
	vec3 up = VIEW_MATRIX[1].xyz;
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	IRRADIANCE = vec4(umgebung(NORMAL, up), 1.0);
	EMISSION = (c * 0.8 + 0.06) * rand_licht(NORMAL, VIEW, up) * (1.0 - ground) + c * (COLOR.a < 0.9 ? 1.25 : 0.0) + c * glow;
}
void light() {
	DIFFUSE_LIGHT += stufen(dot(NORMAL, LIGHT), ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sonne : 1.0)) * LIGHT_COLOR;
	if (LIGHT_IS_DIRECTIONAL) {   // breiter, weicher Glanz wie auf Knete
		float h = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
		SPECULAR_LIGHT += smoothstep(0.90, 0.985, h) * 0.05 * (1.0 - ground) * ATTENUATION * sonne * LIGHT_COLOR / PI;
	}
}
