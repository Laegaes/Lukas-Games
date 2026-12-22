shader_type canvas_item;
#include "res://shaders/cheese.gdshaderinc"
uniform int pat = 1;
uniform vec4 c1 : source_color; uniform vec4 c2 : source_color; uniform vec4 c3 : source_color;
uniform float dim = 0.0;
void fragment() {
	vec2 q = (vec2(0.5) - UV) * 2.12;      // oben = +y
	float r = length(q);
	vec4 k = cheese_skin(pat, c1.rgb, c2.rgb, c3.rgb, r < 0.93, r, atan(q.x, q.y) / 6.28318 + 0.5, 0.0, TIME);
	vec3 c = k.rgb * (0.85 + 0.3 * q.y) + k.rgb * k.a * 0.3;
	if (r > 0.96) c = vec3(0.1, 0.06, 0.05);
	c = mix(c, vec3(0.1), dim);
	COLOR = vec4(c, 1.0 - smoothstep(1.02, 1.05, r));
}
