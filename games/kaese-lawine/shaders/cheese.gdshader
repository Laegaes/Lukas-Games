shader_type spatial;
#include "res://shaders/cheese.gdshaderinc"
#include "res://shaders/licht.gdshaderinc"
uniform int pat = 0;
uniform vec4 c1 : source_color; uniform vec4 c2 : source_color; uniform vec4 c3 : source_color;
uniform float shiny = 0.0;
varying vec3 lp;
varying vec2 uv;      // x = gebackener Schatten, y = 1 auf der glatten Rinde
void vertex() {
	uv = UV;
	if (UV2.x > 0.5 && (pat == 5 || pat == 9 || pat >= 12)) {      // Bild-Skins (Smiley, Dart, Donut ...): Löcher auf der Seite schließen
		VERTEX.x = sign(VERTEX.x) * 0.487;
		NORMAL = vec3(sign(VERTEX.x), 0.0, 0.0);
		uv.x = 0.0;
	}
	lp = VERTEX;
}
void fragment() {
	vec4 k = vec4(pow(COLOR.rgb, vec3(1.75)), 0.0);
	if (pat > 0) k = cheese_skin(pat, c1.rgb, c2.rgb, c3.rgb, abs(lp.x) > 0.365, length(lp.yz), atan(lp.z, lp.y) / 6.28318 + 0.5, lp.x, TIME);
	if (pat > 0) k.rgb *= 1.0 - uv.x * 0.8;
	if (shiny > 0.5) {
		float w = fract(lp.y * 0.5 + lp.z * 0.4 + lp.x * 0.5 - TIME * 0.7);
		float s = smoothstep(0.0, 0.08, w) * smoothstep(0.2, 0.1, w);
		vec2 q = floor(lp.yz * 9.0 + lp.x * 5.0);
		float st = step(0.93, ch(q)) * pow(0.5 + 0.5 * sin(TIME * 6.0 + ch(q + 2.0) * 50.0), 4.0);
		k.rgb = mix(k.rgb, hue(lp.y * 0.4 + TIME * 0.3), 0.22) + s * 0.55 + st;
		k.a += s * 0.5 + st + 0.12;
	}
	ALBEDO = k.rgb;
	ROUGHNESS = 0.55;
	vec3 up = VIEW_MATRIX[1].xyz;
	IRRADIANCE = vec4(umgebung(NORMAL, up), 1.0);
	EMISSION = k.rgb * k.a + (k.rgb * 0.8 + 0.06) * rand_licht(NORMAL, VIEW, up);
}
void light() {
	float h = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);      // Comic-Glanzfleck, auf Wachs schärfer als auf Teig
	SPECULAR_LIGHT += (smoothstep(0.955, 0.975, h) * 0.34 * min(uv.y, 1.0) + smoothstep(0.86, 0.99, h) * 0.1) * (1.0 - uv.x) * ATTENUATION * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += stufen(dot(NORMAL, LIGHT), ATTENUATION) * LIGHT_COLOR;
}
