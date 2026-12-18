shader_type sky;
// Céu contínuo (pedido do Diego): uma manta só, sem cúpula, borda ou costura. Degradê do horizonte pro
// alto, brilho em volta do sol e nuvens fofas pintadas (ruído projetado num plano alto: não belisca no zênite).
// O Ceu (ceu.gd) muda as cores com a hora do dia.

uniform vec3 cor_topo : source_color = vec3(0.39, 0.67, 0.89);
uniform vec3 cor_horizonte : source_color = vec3(0.86, 0.92, 0.95);
uniform vec3 cor_baixo : source_color = vec3(0.78, 0.82, 0.70);
uniform vec3 cor_nuvem : source_color = vec3(1.0, 0.98, 0.96);
uniform vec3 sombra_nuvem : source_color = vec3(0.80, 0.80, 0.92);
uniform vec3 brilho_sol : source_color = vec3(1.0, 0.86, 0.62);
uniform vec3 dir_sol = vec3(0.3, 0.8, 0.4);
uniform float cobertura : hint_range(0.0, 1.0) = 0.5;
uniform float vento = 0.006;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * ruido(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 c = mix(cor_horizonte, cor_topo, smoothstep(-0.02, 0.6, h));
	c = mix(c, cor_baixo, smoothstep(0.0, -0.25, h));
	vec3 sol = normalize(dir_sol);
	float s = max(dot(d, sol), 0.0);
	c += brilho_sol * (pow(s, 6.0) * 0.22 + pow(s, 64.0) * 0.25);
	if (h > -0.02) {
		vec2 uv = d.xz / (max(h, 0.0) + 0.18) * 2.2 + vec2(TIME * vento, TIME * vento * 0.35);
		float n = fbm(uv);
		float nuvem = smoothstep(cobertura, cobertura + 0.16, n);
		float volume = smoothstep(cobertura, cobertura + 0.40, fbm(uv + sol.xz * 0.05));
		vec3 cor = mix(cor_nuvem, sombra_nuvem, volume * 0.55);
		cor += brilho_sol * pow(s, 4.0) * 0.18;
		nuvem *= smoothstep(-0.02, 0.18, h);  // somem macio no horizonte
		c = mix(c, cor, nuvem * 0.9);
	}
	COLOR = c;
}
