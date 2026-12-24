shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, fog_disabled;
// disco creme + anel de progresso + ícone, sempre virado pra câmera

uniform sampler2D icone : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 cor : source_color = vec4(1.0);
uniform float frac = 0.0;
uniform float pulsa = 0.0;

void vertex() {
	float k = 1.0 + pulsa * 0.09 * sin(TIME * 9.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * k, INV_VIEW_MATRIX[1] * k, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float s = fwidth(r) + 0.001;
	vec3 creme = vec3(1.0, 0.92, 0.79);
	vec3 c = creme;
	float ang = atan(p.x, -p.y) / TAU;  // começa em cima, sentido horário
	ang = ang < 0.0 ? ang + 1.0 : ang;
	float anel = smoothstep(0.66 - s, 0.66, r) * (1.0 - smoothstep(0.90 - s, 0.90, r));
	c = mix(c, ang <= frac ? cor.rgb : vec3(0.62, 0.50, 0.40), anel);
	vec4 ic = texture(icone, p / 1.24 + 0.5);
	float dentro = step(abs(p.x), 0.62) * step(abs(p.y), 0.62);
	c = mix(c, ic.rgb, ic.a * dentro);
	c = mix(c, vec3(0.10, 0.05, 0.03), smoothstep(0.92 - s, 0.92, r));  // contorno café
	ALBEDO = c;
	ALPHA = 1.0 - smoothstep(0.98 - s, 0.98, r);
}
