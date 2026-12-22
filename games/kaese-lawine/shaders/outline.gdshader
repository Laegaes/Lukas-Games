shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, fog_disabled;
#include "res://shaders/kontur.gdshaderinc"
uniform float width = 0.02;
uniform vec4 col : source_color = vec4(0.13, 0.08, 0.06, 1.0);
void vertex() {
	VERTEX += NORMAL * width * kontur(-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z, PROJECTION_MATRIX[1][1], length(MODEL_MATRIX[1].xyz));
}
void fragment() { ALBEDO = col.rgb; }
