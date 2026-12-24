shader_type canvas_item;
// bolinha de acabamento: textura × cor, com volume de esfera e brilho conforme a rugosidade e o metal

uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 cor : source_color = vec4(1.0);
uniform float metal = 0.0;
uniform float rug = 0.5;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float s = fwidth(r);
	float z = sqrt(max(0.0, 1.0 - min(r, 1.0) * min(r, 1.0)));
	vec3 n = vec3(p.x, -p.y, z);
	vec3 c = cor.rgb * texture(tex, p / (0.7 + z) * 0.42 + 0.5).rgb;
	float luz = clamp(dot(n, normalize(vec3(-0.5, 0.7, 0.75))), 0.0, 1.0);
	c *= 0.55 + 0.6 * luz;
	// metal: faixas de reflexo; o resto: um ponto de luz que fica menor e mais forte quanto mais liso
	float faixa = smoothstep(0.05, 0.35, n.y) * (1.0 - smoothstep(0.45, 0.8, n.y)) - 0.5 * smoothstep(-0.35, -0.05, n.y) * (1.0 - smoothstep(-0.05, 0.1, n.y));
	c += c * faixa * metal * 1.5;
	c += vec3(1.0, 0.97, 0.9) * pow(luz, mix(60.0, 6.0, rug)) * (1.0 - rug) * 0.55;
	COLOR = vec4(mix(c, cor.rgb * 0.35, smoothstep(0.93 - s, 0.93, r)), 1.0 - smoothstep(1.0 - s * 1.5, 1.0, r));
}
