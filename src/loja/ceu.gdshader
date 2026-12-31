shader_type sky;
// Céu contínuo: degradê de três alturas, disco do sol, lua, estrelas e duas camadas de nuvem que andam.
// Todas as cores vêm do Ceu (ceu.gd), que segue a tabela de horas. Nuvem e estrela saem de uma textura
// que se repete (fontes_blender/ceu_nuvens.py): bem mais leve no celular que calcular ruído por pixel.

uniform vec3 cor_topo : source_color = vec3(0.24, 0.52, 0.82);
uniform vec3 cor_meio : source_color = vec3(0.52, 0.76, 0.92);
uniform vec3 cor_horizonte : source_color = vec3(0.86, 0.92, 0.95);
uniform vec3 cor_baixo : source_color = vec3(0.70, 0.76, 0.62);
uniform vec3 cor_nuvem : source_color = vec3(1.0, 0.98, 0.95);
uniform vec3 sombra_nuvem : source_color = vec3(0.66, 0.74, 0.86);
uniform vec3 brilho_sol : source_color = vec3(1.0, 0.86, 0.62);
uniform vec3 dir_sol = vec3(0.3, 0.8, 0.4);
uniform vec3 dir_lua = vec3(-0.3, 0.6, 0.5);
uniform float noite : hint_range(0.0, 1.0) = 0.0;
uniform float cobertura : hint_range(0.0, 1.0) = 0.5;
global uniform float tempo_ceu;  // relógio das nuvens (o Ceu manda). Global de propósito: um parâmetro do material mexido a cada quadro fazia o motor redesenhar o cubo de reflexo sem parar
uniform vec3 reflexo_alto : source_color = vec3(1.0, 0.96, 0.88);
uniform vec3 reflexo_meio : source_color = vec3(0.62, 0.56, 0.48);
uniform vec3 reflexo_chao : source_color = vec3(0.36, 0.25, 0.16);
uniform sampler2D nuvens : repeat_enable, filter_linear_mipmap;

// Sem glow a tela do celular só guarda até 1,0: a nuvem acesa passava disso e virava um cinza chapado.
uniform float sem_brilho = 0.0;

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	if (AT_CUBEMAP_PASS) {
		// o que o inox reflete: um "estúdio" de lanchonete (forro claro, parede creme, piso de madeira),
		// e não o céu azul, que lá de dentro não existe
		vec3 r = mix(reflexo_meio, reflexo_alto, smoothstep(0.05, 0.65, h));
		r = mix(r, reflexo_chao, smoothstep(0.02, -0.30, h));
		r += reflexo_alto * 0.55 * smoothstep(0.10, 0.0, abs(h - 0.30)) * step(0.0, d.z);
		COLOR = r;
	} else {
		vec3 c = mix(cor_horizonte, cor_meio, smoothstep(0.0, 0.22, h));
		c = mix(c, cor_topo, smoothstep(0.12, 0.75, h));
		c = mix(c, cor_baixo, smoothstep(0.0, -0.20, h));
		vec3 sol = normalize(dir_sol);
		vec3 lua = normalize(dir_lua);
		float s = max(dot(d, sol), 0.0);
		float l = max(dot(d, lua), 0.0);
		// halo largo do sol, mais espalhado perto do horizonte
		float baixo = 1.0 - smoothstep(0.0, 0.5, abs(sol.y));
		c += brilho_sol * (pow(s, 5.0) * (0.10 + 0.22 * baixo) + pow(s, 48.0) * 0.22) * (1.0 - noite * 0.7);
		float acima = smoothstep(-0.02, 0.02, h);
		vec2 plano = d.xz / (max(h, 0.0) + 0.16);
		if (noite > 0.01) {
			float e = texture(nuvens, plano * 0.42).b;
			c += vec3(0.95, 0.93, 1.0) * smoothstep(0.12, 0.7, e) * noite * smoothstep(0.03, 0.35, h);
			c += vec3(0.55, 0.62, 0.85) * pow(l, 60.0) * 0.18 * noite;
		}
		// discos: sol com borda macia e lua cheia com uma mordida de sombra
		float disco = smoothstep(0.99935, 0.99965, s) * acima * (1.0 - noite);
		c = mix(c, brilho_sol * 1.6 + 0.25, disco);
		float dl = smoothstep(0.99945, 0.99965, l) * noite;
		// crescente: outro disco igual, deslocado, "apaga" um lado
		float mordida = smoothstep(0.99935, 0.99972, dot(d, normalize(lua + vec3(-0.018, 0.012, 0.0))));
		c = mix(c, mix(vec3(1.0, 0.97, 0.88), cor_topo * 1.5, mordida * 0.92), dl);
		if (h > -0.01) {
			vec2 uv = plano * 0.17;
			vec2 v = vec2(tempo_ceu * 0.0011, tempo_ceu * 0.0004);
			float a = texture(nuvens, uv + v).r;
			float f = texture(nuvens, uv * 2.7 + v * 2.1).g;
			float n = a * 0.80 + f * 0.20;
			float nuvem = smoothstep(cobertura, cobertura + 0.13, n);
			// volume: a mesma nuvem lida um passo na direção do sol; onde há mais nuvem ali, este lado está na sombra
			float la = texture(nuvens, uv + v + normalize(sol.xz + 0.001) * 0.013).r * 0.80 + f * 0.20;
			float sombra = clamp((la - n) * 5.0 + smoothstep(cobertura + 0.08, cobertura + 0.45, n) * 0.75, 0.0, 1.0);
			vec3 cor = mix(cor_nuvem, sombra_nuvem, sombra);
			cor += brilho_sol * pow(s, 6.0) * 0.30 * (1.0 - noite);  // contorno dourado perto do sol
			nuvem *= smoothstep(0.0, 0.16, h);
			c = mix(c, cor, nuvem * 0.92);
			// véu alto e fino, quase parado
			float veu = texture(nuvens, uv * vec2(0.45, 1.3) + v * 0.4 + 0.37).g;
			c = mix(c, cor_nuvem, smoothstep(0.62, 0.95, veu) * 0.22 * smoothstep(0.1, 0.4, h));
		}
		vec3 joelho = 0.74 + 0.26 * (1.0 - exp(-max(c - 0.74, 0.0) / 0.40));
		COLOR = mix(c, mix(c, joelho, step(vec3(0.74), c)), sem_brilho);
	}
}
