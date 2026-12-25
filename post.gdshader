shader_type canvas_item;
uniform float seed = 0.0;
uniform float bright = 1.0;
uniform float danger = 0.0;
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void fragment() {
	vec2 d = UV - 0.5;
	vec3 c = texture(TEXTURE, UV).rgb;
	float off = dot(d, d) * (0.006 + 0.06 * danger);
	c.r = texture(TEXTURE, UV + d * off).r;
	c.b = texture(TEXTURE, UV - d * off).b;
	c = pow(max(c, vec3(0.0)), vec3(1.0 / mix(0.85, 1.25, clamp((bright - 0.6) / 1.6, 0.0, 1.0))));
	float g = h(floor(FRAGCOORD.xy / 2.0) + seed * 97.0) - 0.5;
	c += g * 0.055;
	c *= 1.0 - smoothstep(0.12, 0.62, dot(d, d) * 1.7) * 0.9;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(l) * vec3(1.12, 0.94, 0.9), danger * 0.45);
	float beat = 0.6 + 0.4 * sin(TIME * (5.0 + 6.0 * danger));
	c = mix(c, vec3(0.20, 0.0, 0.0), smoothstep(0.16, 0.6, dot(d, d) * 1.7) * danger * 0.55 * beat);
	COLOR = vec4(c, 1.0);
}
