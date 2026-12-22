// Kontur auf jede Entfernung gleich dick (width = Dicke in m bei 6 m Abstand). In der Ferne läuft sie aus, sonst würden kleine Figuren schwarz.
float kontur(float tiefe, float zoom, float skala) {
	float d = tiefe * 1.43 / zoom;      // auch bei Zoom gleich
	return clamp(d / 6.0, 0.25, 5.0) * (1.0 - smoothstep(28.0, 75.0, d)) / max(skala, 0.001);
}
