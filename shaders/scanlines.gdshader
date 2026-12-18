shader_type canvas_item;
// Scanlines sutis, varredura luminosa e vinheta por cima de toda a tela.

uniform float line_alpha = 0.055;
uniform float line_spacing = 3.0;
uniform vec4 tint : source_color = vec4(0.0, 0.898, 1.0, 1.0);
uniform float sweep_strength = 0.035;

void fragment() {
	vec2 uv = UV;
	float y = FRAGCOORD.y;
	float line = step(0.5, fract(y / line_spacing));
	float scan = line * line_alpha;

	// Faixa de varredura que desce devagar.
	float sweep_pos = fract(TIME * 0.045);
	float sweep = smoothstep(0.055, 0.0, abs(uv.y - sweep_pos));
	scan += sweep * sweep_strength;

	// Vinheta suave.
	float vig = smoothstep(0.42, 1.0, distance(uv, vec2(0.5, 0.5)));
	float alpha = scan + vig * 0.32;
	vec3 col = mix(vec3(0.0, 0.0, 0.02), tint.rgb, sweep * 1.6 + 0.1);
	COLOR = vec4(col, clamp(alpha, 0.0, 1.0));
}
