// Post filter for the 3D stage: vignette, film grain, a little shadow crush, a few colour steps.
shader_type canvas_item;

uniform float stufen = 28.0;      // colour steps (lower = more retro)
uniform float koernung = 0.05;    // film grain
uniform float vignette = 0.75;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 d = UV - 0.5;
	float v = smoothstep(0.9, 0.2, length(d * vec2(1.0, 1.25)));
	c.rgb *= mix(1.0 - vignette, 1.0, v);
	float n = fract(sin(dot(floor(FRAGCOORD.xy / 2.0) + fract(TIME) * 91.0, vec2(12.9898, 78.233))) * 43758.5453);
	c.rgb += (n - 0.5) * koernung;
	c.rgb = floor(c.rgb * stufen + n * 0.9) / stufen;
	c.rgb = pow(max(c.rgb, vec3(0.0)), vec3(1.08, 1.0, 1.0));
	COLOR = c;
}
