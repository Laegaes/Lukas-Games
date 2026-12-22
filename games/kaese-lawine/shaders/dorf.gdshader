shader_type spatial;
// Unterkäsingen: wie toon.gdshader, dazu Farben je Haus, Grauschleier der noch schlafenden Häuser, Schnee, wehende Tücher, hüpfende Leute, Uhren und Riesenrad.
// scripts/dorf.gd schreibt je Bauteil: UV.x = Wand (24 Bit), UV.y = Dach (15 Bit) + Grau vorher, UV2.x = Läden (15 Bit) + Grau, UV2.y = Art + Phase (siehe Dorf.Art)
#include "res://shaders/licht.gdshaderinc"
#define GLANZ 1.0
#include "res://shaders/toon_licht.gdshaderinc"
uniform float schnee = 0.0;
uniform float jubel = 0.0;         // 0 steht herum, 1 alle hüpfen
uniform float welle = 900.0;       // bis zu dieser Strecke ist die neue Farbe schon angekommen
uniform float uhr = -5.0;          // Minuten nach zwölf
uniform float rad = 0.0;
uniform vec3 dreh[3];              // Mitte von Kirchenuhr, Rathausuhr und Riesenrad
uniform vec3 nebel : source_color = vec3(0.8);
uniform float dicht = 0.0;         // nur ein Teil des Nebels, sonst verschwindet das Dorf von oben im Dunst
varying float blink;

vec3 f24(float v) { return vec3(floor(v / 65536.0), mod(floor(v / 256.0), 256.0), mod(v, 256.0)) / 255.0; }
vec3 f15(float v) { v = mod(v, 32768.0); return vec3(floor(v / 1024.0), mod(floor(v / 32.0), 32.0), mod(v, 32.0)) / 31.0; }
vec2 um(vec2 p, float a) { float s = sin(a), c = cos(a); return vec2(c * p.x + s * p.y, c * p.y - s * p.x); }      // im Uhrzeigersinn
void vertex() {
	vec3 c = COLOR.rgb;
	float art = floor(UV2.y), ph = fract(UV2.y) * 1.02;
	if (abs(c.r - c.b) < 0.06 && c.g < c.r * 0.2) c = (INSTANCE_CUSTOM.a > 0.5 ? INSTANCE_CUSTOM.rgb : f24(UV.x)) * c.r;
	else if (abs(c.g - c.b) < 0.06 && c.r < c.g * 0.2) c = f15(UV.y) * c.g;
	else if (c.r < c.g * 0.2 && c.b < c.g * 0.2) c = f15(UV2.x) * c.g;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float grau = floor((-w.z < welle ? UV2.x : UV.y) / 32768.0) / 100.0;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.90, 0.93, 1.0), grau);
	if (COLOR.a > 0.9 && art < 1.0) c = mix(c, vec3(0.95, 0.975, 1.0), schnee * smoothstep(0.38, 0.55, NORMAL.y));
	COLOR.rgb = c;
	blink = 0.0;
	if (art == 1.0) VERTEX.z += sin(TIME * 2.6 + w.x * 0.9 + w.y * 1.3) * 0.12;
	else if (art == 2.0 || art == 11.0 || art == 12.0) {
		float an = clamp(jubel * 2.0 - ph, 0.0, 1.0);
		VERTEX.y += abs(sin(TIME * (5.5 + ph * 2.0) + ph * 40.0)) * 0.55 * an;
		VERTEX.x += sin(TIME * (1.6 + ph) + ph * 30.0) * 0.05;
		if (art == 11.0 && an > 0.25 || art == 12.0 && an <= 0.25) VERTEX = vec3(0.0, -999.0, 0.0);
	} else if (art == 10.0) VERTEX.y += abs(sin(TIME * 4.2 + ph * 6.0)) * 0.10;      // Musik wippt im Takt
	else if (art >= 3.0 && art <= 6.0) {
		vec3 m = dreh[art < 5.0 ? 0 : 1];
		VERTEX.xy = m.xy + um(VERTEX.xy - m.xy, uhr * TAU / (mod(art, 2.0) == 1.0 ? 60.0 : 720.0));
	} else if (art == 7.0) VERTEX.xy = dreh[2].xy + um(VERTEX.xy - dreh[2].xy, rad);
	else if (art == 8.0) { float a = rad + ph / 1.02 * TAU; VERTEX.xy += 8.6 * vec2(sin(a), cos(a)); }
	else if (art == 13.0) blink = 0.8 * sin(TIME * 3.0 + ph * 40.0);
	sonne = wolkenschatten((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz, TIME);
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(1.75));
	vec3 up = VIEW_MATRIX[1].xyz;
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	IRRADIANCE = vec4(umgebung(NORMAL, up) * 1.9 + l_rand * 0.10, 1.0);      // helle Hauswände werfen sich gegenseitig Licht zu
	EMISSION = (c * 0.8 + 0.06) * rand_licht(NORMAL, VIEW, up) + c * (COLOR.a < 0.9 ? 1.25 + blink : 0.0) + c * 0.32 * smoothstep(90.0, 260.0, length(VERTEX));      // von weit oben leuchtet das Dorf aus dem Tal
	FOG = vec4(nebel, 1.0 - exp(-length(VERTEX) * dicht));
}
