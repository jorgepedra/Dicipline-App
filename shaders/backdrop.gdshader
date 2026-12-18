shader_type canvas_item;
// Fundo animado: gradiente profundo, auroras neon e grade técnica.

uniform vec4 color_top : source_color = vec4(0.012, 0.020, 0.055, 1.0);
uniform vec4 color_bottom : source_color = vec4(0.030, 0.024, 0.090, 1.0);
uniform vec4 accent : source_color = vec4(0.0, 0.898, 1.0, 1.0);
uniform vec4 accent2 : source_color = vec4(0.659, 0.333, 0.969, 1.0);
uniform float intensity = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec2 p = vec2(uv.x * 1.7778, uv.y);

	vec3 col = mix(color_top.rgb, color_bottom.rgb, smoothstep(0.0, 1.0, uv.y));

	// Auroras que se movem devagar.
	float t = TIME * 0.11;
	vec2 g1 = vec2(0.28 + sin(t) * 0.06, 0.18 + cos(t * 0.8) * 0.05);
	vec2 g2 = vec2(1.22 + cos(t * 0.7) * 0.08, 0.72 + sin(t * 0.9) * 0.06);
	vec2 g3 = vec2(0.72 + sin(t * 0.5) * 0.10, 1.08 + cos(t * 0.6) * 0.05);
	float a1 = smoothstep(0.95, 0.0, distance(p, g1));
	float a2 = smoothstep(1.05, 0.0, distance(p, g2));
	float a3 = smoothstep(0.80, 0.0, distance(p, g3));
	col += accent.rgb * pow(a1, 1.8) * 0.20 * intensity;
	col += accent2.rgb * pow(a2, 2.0) * 0.20 * intensity;
	col += vec3(1.0, 0.12, 0.55) * pow(a3, 2.4) * 0.075 * intensity;

	// Grade técnica com perspectiva leve na metade inferior.
	vec2 guv = vec2(uv.x * 26.0, uv.y * 17.0 + uv.x * 2.0);
	vec2 grid = abs(fract(guv) - 0.5);
	float line = smoothstep(0.49, 0.47, max(grid.x, grid.y));
	float fade = smoothstep(0.05, 0.65, uv.y) * 0.055;
	col += accent.rgb * (1.0 - line) * fade;

	// Brilho diagonal bem sutil.
	float diag = smoothstep(0.012, 0.0, abs(fract((uv.x + uv.y * 0.6) * 3.0 + TIME * 0.01) - 0.5));
	col += accent.rgb * diag * 0.018;

	// Vinheta.
	float vig = smoothstep(0.35, 1.15, distance(uv, vec2(0.5)));
	col *= 1.0 - vig * 0.55;

	// Ruído mínimo para evitar banding.
	col += (hash(floor(uv * 900.0)) - 0.5) * 0.012;

	COLOR = vec4(col, 1.0);
}
