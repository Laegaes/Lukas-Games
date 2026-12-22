shader_type spatial;
#include "res://shaders/licht.gdshaderinc"
// Laibe auf den Bändern. Jeder Platz rückt mit ph um eine Lücke weiter und springt dann unsichtbar zurück:
// INSTANCE_CUSTOM = (Platznummer, Lücke in m, Gruppe, Aussehen: 0 Quark, 1 Laib, 2 Kiste). dens = Anteil besetzter Plätze.
uniform float ph[8];
uniform float dens[8];
varying flat vec4 vk;
varying vec3 vp;
float h1(float n) { return fract(sin(n * 12.9898 + 4.1) * 43758.5453); }
void vertex() {
	int g = int(INSTANCE_CUSTOM.z + 0.5);
	float id = mod(INSTANCE_CUSTOM.x - floor(ph[g]), 1024.0);
	float grow = smoothstep(0.0, 0.012, dens[g] - h1(id) * 0.93);
	vk = vec4(h1(id + 77.0), INSTANCE_CUSTOM.w, UV.x, 0.0);
	vp = VERTEX;
	VERTEX *= grow;
	VERTEX.z -= fract(ph[g]) * INSTANCE_CUSTOM.y;
}
void fragment() {
	vec3 c = COLOR.rgb;
	float h = vk.x;
	if (vk.y < 0.5) c = vec3(0.97, 0.95, 0.88) * (0.9 + 0.1 * h);
	else if (vk.y < 1.5) {
		vec3 rind = h < 0.45 ? vec3(1.0, 0.6, 0.12) : h < 0.65 ? vec3(0.85, 0.18, 0.12) : h < 0.85 ? vec3(1.0, 0.78, 0.2) : vec3(0.35, 0.62, 0.25);
		vec3 face = vec3(1.0, 0.84, 0.3);
		c = rind;
		float r = length(vp.xz);
		if (vp.y > 0.205) {
			c = r < 0.5 ? face : rind;
			vec2 q = vp.xz;
			if (length(q - vec2(0.2, 0.12)) < 0.11 || length(q - vec2(-0.22, 0.05)) < 0.08 || length(q - vec2(0.02, -0.25)) < 0.1 || length(q - vec2(-0.12, 0.3)) < 0.06) c = vec3(0.85, 0.55, 0.12);
		}
	} else {
		vec3 bow = h < 0.33 ? vec3(0.9, 0.2, 0.25) : h < 0.66 ? vec3(0.2, 0.5, 0.95) : vec3(0.25, 0.7, 0.35);
		c = min(abs(vp.x), abs(vp.z)) < 0.09 ? bow : vec3(0.86, 0.66, 0.4);
	}
	c = pow(c, vec3(1.75));
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	IRRADIANCE = vec4(umgebung(NORMAL, VIEW_MATRIX[1].xyz), 1.0);
	EMISSION = c * 0.15;
}
void light() { DIFFUSE_LIGHT += stufen(dot(NORMAL, LIGHT), ATTENUATION) * LIGHT_COLOR; }
