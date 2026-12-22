shader_type spatial;
// Kontur, auf jede Entfernung gleich dick (width = Dicke in m bei 6 m Abstand). In der Ferne läuft sie aus, sonst würden kleine Figuren schwarz.
render_mode cull_front, unshaded, shadows_disabled, fog_disabled;
uniform float width = 0.02;
uniform vec4 col : source_color = vec4(0.13, 0.08, 0.06, 1.0);
void vertex() {
	float d = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z * 1.43 / PROJECTION_MATRIX[1][1];      // auch bei Zoom gleich
	float s = length(MODEL_MATRIX[1].xyz);
	VERTEX += NORMAL * width * clamp(d / 6.0, 0.25, 5.0) * (1.0 - smoothstep(28.0, 75.0, d)) / max(s, 0.001);
}
void fragment() { ALBEDO = col.rgb; }
