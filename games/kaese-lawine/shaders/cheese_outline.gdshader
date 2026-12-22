shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, fog_disabled;
// Kontur des Käselaibs. UV.y = 2: feine Prägung ohne eigene Kontur
#include "res://shaders/kontur.gdshaderinc"
uniform float width = 0.025;
uniform vec4 col : source_color = vec4(0.13, 0.08, 0.06, 1.0);
void vertex() {
	if (UV.y > 1.5) VERTEX *= 0.9;
	else VERTEX += NORMAL * width * kontur(-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z, PROJECTION_MATRIX[1][1], length(MODEL_MATRIX[1].xyz));
}
void fragment() { ALBEDO = col.rgb; }
