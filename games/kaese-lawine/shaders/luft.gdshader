shader_type spatial;
// Pollen, Schnee, Funken, Sternstaub: ein MultiMesh, das rund um die Kamera umläuft. Die Grafikkarte rechnet alles, die CPU nichts. INSTANCE_CUSTOM = Zufall
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords;
uniform int art = 0;
uniform vec4 farbe1 : source_color = vec4(1.0);
uniform vec4 farbe2 : source_color = vec4(1.0);
uniform vec3 zug = vec3(0.4, -0.3, 0.1);       // m/s
uniform float klein = 0.03;
varying float sicht;
varying flat vec3 k;
void vertex() {
	vec3 z = INSTANCE_CUSTOM.xyz;
	float q = INSTANCE_CUSTOM.w;
	vec3 kasten = vec3(40.0, 20.0, 40.0);
	vec3 mitte = CAMERA_POSITION_WORLD - INV_VIEW_MATRIX[2].xyz * 16.0;
	vec3 p = z * kasten + zug * TIME * (0.6 + 0.8 * q);
	p.x += sin(TIME * (0.5 + q) + q * 40.0) * 0.7;
	p.z += cos(TIME * (0.4 + z.x) + q * 70.0) * 0.7;
	p = mitte + mod(p - mitte + kasten * 0.5, kasten) - kasten * 0.5;
	float d = distance(p, CAMERA_POSITION_WORLD);
	vec3 r = abs(p - mitte) / (kasten * 0.5);
	sicht = smoothstep(1.2, 3.5, d) * smoothstep(1.0, 0.75, max(r.x, max(r.y, r.z)));
	if (art != 1) sicht *= 0.35 + 0.65 * pow(0.5 + 0.5 * sin(TIME * (1.0 + 3.0 * z.y) + q * 90.0), 2.0);
	k = mix(farbe1.rgb, farbe2.rgb, step(0.6, fract(q * 7.3)));
	float g = klein * (0.5 + 1.0 * fract(q * 13.7)) * (1.0 + d * 0.035);
	VERTEX = p + (INV_VIEW_MATRIX[0].xyz * (UV.x - 0.5) + INV_VIEW_MATRIX[1].xyz * (UV.y - 0.5)) * g * 2.0;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = k;
	ALPHA = sicht * (art == 1 ? smoothstep(1.0, 0.55, r) : smoothstep(1.0, 0.0, r) + smoothstep(0.45, 0.25, r) * 0.6) * 0.95;
}
