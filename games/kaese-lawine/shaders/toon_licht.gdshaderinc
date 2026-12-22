// Lichtstufen und weicher Glanz für toon und puls. Der Vertexteil setzt sonne = wolkenschatten(...)
varying float sonne;             // Wolkenschatten
void light() {
	DIFFUSE_LIGHT += stufen(dot(NORMAL, LIGHT), ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sonne : 1.0)) * LIGHT_COLOR;
	if (LIGHT_IS_DIRECTIONAL) {   // breiter, weicher Glanz wie auf Knete
		float h = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
		SPECULAR_LIGHT += smoothstep(0.90, 0.985, h) * 0.05 * GLANZ * ATTENUATION * sonne * LIGHT_COLOR / PI;
	}
}
