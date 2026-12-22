shader_type spatial;
// Wie toon.gdshader, aber alles, was leuchtet (Alpha < 0.9), pulsiert: Turbofelder, Lava, Ringe, Fontänen
#include "res://shaders/licht.gdshaderinc"
#define GLANZ 1.0
#include "res://shaders/toon_licht.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.0);
uniform float glow = 0.0;
varying float wave;
void vertex() {
	sonne = wolkenschatten((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz, TIME);
	wave = sin(TIME * 7.0 + VERTEX.z * 2.1 + VERTEX.x * VERTEX.x * 0.25 + VERTEX.y * 2.4);
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(1.75)) * tint.rgb;
	vec3 up = VIEW_MATRIX[1].xyz;
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	IRRADIANCE = vec4(umgebung(NORMAL, up), 1.0);
	EMISSION = (c * 0.8 + 0.06) * rand_licht(NORMAL, VIEW, up) + c * (COLOR.a < 0.9 ? 1.25 + 0.75 * wave : 0.0) + c * glow;
}
