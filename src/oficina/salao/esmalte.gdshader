shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back;
// O esmalte, a francesinha e o gel: uma camada só por cima da unha, que aparece onde o pincel passou. A beirada da tinta é gordinha
// e a janela de luz fica sempre no mesmo canto, como nas figuras do Duet.
uniform sampler2D tinta : source_color, filter_linear, repeat_disable;
uniform sampler2D mapa : filter_linear, repeat_disable;
uniform vec3 ponta : source_color = vec3(1.0);
uniform float comprimento = 1.0;
uniform float curado = 0.0;
uniform float clarao = 0.0;
uniform float cura = 1.0;  // luz de menos: o gel fica mole e marcado
uniform float passou = 0.0;  // luz demais: amarela e perde o brilho
uniform float relevo = 0.0;

float cobre(vec2 uv) {
	return smoothstep(0.30, 0.52, texture(tinta, uv).a);
}

float janela(vec2 p, vec2 meio, vec2 lado, float r) {
	vec2 q = abs(p - meio) - lado + r;
	return 1.0 - smoothstep(-0.012, 0.022, length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r);
}

void fragment() {
	vec4 t = texture(tinta, UV);
	vec4 m = texture(mapa, UV);
	float u = UV.x * 2.0 - 1.0;
	float a = cobre(UV);
	float linha = 0.72 - 0.05 * u * u;
	float f = smoothstep(0.30, 0.50, m.r) * smoothstep(-0.010, 0.010, UV.y - linha);
	float gel = smoothstep(0.28, 0.52, m.g);
	vec2 e = vec2(1.0 / 32.0, 1.0 / 40.0);
	vec2 inclina = vec2(cobre(UV + vec2(e.x, 0.0)) - cobre(UV - vec2(e.x, 0.0)), cobre(UV + vec2(0.0, e.y)) - cobre(UV - vec2(0.0, e.y)));
	inclina += 0.6 * vec2(texture(mapa, UV + vec2(e.x, 0.0)).r - texture(mapa, UV - vec2(e.x, 0.0)).r, 0.0) * step(linha, UV.y);
	NORMAL = normalize(NORMAL - 0.55 * (inclina.x * TANGENT + inclina.y * BINORMAL));
	// o que ficou por baixo aparece por cima: gel mole com marca de dedo, onda que ninguém lixou
	float z = UV.y * comprimento;
	float mole = gel * step(0.01, cura) * (1.0 - smoothstep(0.90, 0.95, cura)) * (1.0 - curado);
	float risco = sin((UV.x * 2.1 + z) * 34.0 + sin(z * 11.0) * 2.4) * smoothstep(0.34, 0.10, length(vec2(u * 0.5 - 0.06, z - comprimento * 0.62)));
	float ondas = sin(UV.x * 21.0 + sin(z * 9.0) * 2.0) * sin(z * 17.0 + UV.x * 5.0) * relevo * smoothstep(0.30, 0.55, z);
	NORMAL = normalize(NORMAL + TANGENT * (risco * mole * 0.55 + ondas * 0.34) + BINORMAL * (risco * mole * 0.45 + ondas * 0.26));
	vec3 cor = mix(t.rgb, ponta, f);
	cor *= 1.0 + 0.16 * (risco * mole + ondas);
	float rachado = smoothstep(0.90, 1.0, abs(sin(UV.x * 9.0 + sin(z * 7.0) * 3.0))) * passou;
	cor = mix(cor, cor * vec3(0.86, 0.72, 0.42) + vec3(0.10, 0.07, 0.0), passou * 0.62) * (1.0 - 0.18 * rachado);
	float tudo = max(a, f);
	// a janela de luz: comprida no lado esquerdo, com um pinguinho embaixo
	vec2 p = vec2(u * 0.5, UV.y * comprimento);
	float luz = janela(p, vec2(-0.215, comprimento * 0.56), vec2(0.046, comprimento * 0.17), 0.040);
	luz = max(luz, janela(p, vec2(-0.215, comprimento * 0.56 - comprimento * 0.17 - 0.075), vec2(0.034, 0.030), 0.030));
	float molhado = gel * (1.0 - curado);
	luz *= (1.0 - 0.72 * passou) * (1.0 - 0.60 * mole);
	luz *= mix(0.72, 0.92, gel) * mix(1.0, 0.6, molhado);
	luz = max(luz, 0.30 * gel * smoothstep(0.55, 0.95, abs(u)) * smoothstep(0.1, 0.3, UV.y) * smoothstep(1.0, 0.8, UV.y));
	float onde = max(tudo, gel);
	// gel sem cor por baixo é um vidro rosado
	vec3 vidro = mix(vec3(1.0, 0.90, 0.89), vec3(0.93, 0.78, 0.45), passou);
	ALBEDO = mix(vidro, cor, tudo > 0.0 ? tudo / max(onde, 0.001) : 0.0);
	EMISSION = vec3(luz * onde) + vec3(0.62, 0.50, 1.0) * clarao * onde + cor * 0.05 * tudo;
	ALPHA = clamp(max(tudo, gel * (0.16 + luz + 0.25 * passou)), 0.0, 1.0);
	ROUGHNESS = mix(mix(0.16, 0.07, gel), 0.45, max(passou, mole * 0.5));
	SPECULAR = 0.55;
	CLEARCOAT = 0.6;
	CLEARCOAT_ROUGHNESS = 0.05;
}
