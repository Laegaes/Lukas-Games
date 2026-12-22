shader_type spatial;
// Gebäude und Drumherum: Licht wie toon.gdshader mit etwas Eigenlicht, dazu weicher Schatten zum Boden hin und unter Vorsprüngen.
#include "res://shaders/licht.gdshaderinc"
#define GLANZ 0.7
#include "res://shaders/toon_licht.gdshaderinc"
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sonne = wolkenschatten(wpos.xz, TIME);
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(1.75));
	vec3 up = VIEW_MATRIX[1].xyz;
	float ny = dot(NORMAL, up);
	bool lamp = COLOR.a < 0.9;
	if (!lamp) {
		float foot = 1.0 - smoothstep(-0.2, 1.7, wpos.y);
		c *= mix(vec3(1.0), vec3(0.62, 0.5, 0.52), foot * foot * (1.0 - max(ny, 0.0)) * 0.6);      // Schatten sind warm und nie schwarz
		c *= mix(vec3(1.0), vec3(0.8, 0.74, 0.82), smoothstep(0.1, 0.9, -ny));
		c *= 0.95 + 0.09 * smoothstep(0.0, 14.0, wpos.y);
	}
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	IRRADIANCE = vec4(umgebung(NORMAL, up), 1.0);
	EMISSION = (c * 0.8 + 0.06) * rand_licht(NORMAL, VIEW, up) + c * (lamp ? 1.4 : 0.26);
}
