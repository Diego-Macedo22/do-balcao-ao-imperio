shader_type spatial;
render_mode cull_back;
// A roupa e a pele dos personagens. A malha é a do Roupa.malha: arredondada e com a posição de descanso guardada em cada vértice.
// Com ela o pano fica colado na peça (não escorrega quando o corpo anda) e o shader sabe onde o corpo dobrou: compara o tamanho que o
// pano tinha com o que tem agora, e onde sobrou pano aparece ruga.
// CUSTOM0: descanso (xyz) e matéria. CUSTOM1: distância até a beirada da peça, quanto é solto, sorteio da peça, se tem volume.
#define NIVEL 2
uniform sampler2D paleta : source_color, filter_nearest, hint_default_white;
uniform sampler2D detalhe : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float tamanho = 1.0; // escala do boneco no mundo
instance uniform float andar = 0.0; // 0 parado, 1 correndo

const int PELE = 0;
const int ALGODAO = 1;
const int JEANS = 2;
const int LA = 3; // blazer, casaco
const int MALHA = 4; // moletom e tricô
const int COURO = 5; // sapato, bolsa
const int BORRACHA = 6; // sola
const int METAL = 7; // fivela, botão, distintivo

varying vec3 onde; // descanso
varying vec3 corpo; // onde está agora, no espaço do boneco
varying vec3 face;
varying flat int materia;
varying vec4 peca;
varying vec3 tinta; // cor do vértice (avental); branco no corpo

void vertex() {
	onde = CUSTOM0.xyz;
	materia = int(CUSTOM0.w + 0.5);
	peca = CUSTOM1;
	face = NORMAL;
	float solto = CUSTOM1.y;
	tinta = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) tinta = mix(tinta / 12.92, pow((tinta + 0.055) / 1.055, vec3(2.4)), step(0.04045, tinta));
	// andando, o que é solto fica um pouco pra trás e bate no ritmo do passo
	float passo = TIME * 10.0 + onde.x * 8.0 * step(0.9, CUSTOM1.w); // no avental tudo anda junto: a bainha fica em cima do pano
	VERTEX.z -= solto * andar * (0.012 + 0.008 * sin(passo));
	VERTEX += NORMAL * step(0.9, CUSTOM1.w) * solto * andar * 0.009 * (0.5 + 0.5 * sin(passo * 1.5 + onde.z * 7.0));
	corpo = VERTEX;
}

// Altura das dobras do pano neste ponto (-1 a 1), só onde o pano faz dobra: cava, cintura, cotovelo, virilha e barra da calça.
// `n` é uma mancha do detalhe: entorta as dobras e apaga pedaços, senão viram listra de zebra.
float dobras(vec3 p, vec2 n, float sobra, out float forca, out float funda) {
	float lado = abs(p.x);
	float manga = smoothstep(0.17, 0.25, lado) * step(0.24, p.y);
	float perna = 1.0 - smoothstep(0.17, 0.21, p.y);
	float tronco = (1.0 - manga) * (1.0 - perna);
	float s = peca.z * 40.0 + n.x * 9.0;
	// manga: anéis em volta do braço, mais juntos perto do punho
	float h = manga * sin(lado * 48.0 + p.y * 26.0 + p.z * 8.0 + s);
	float f = manga * (0.30 + 0.70 * smoothstep(0.44, 0.30, lado) + 0.6 * smoothstep(0.48, 0.58, lado));
	// calça: o pano empilha em cima do sapato
	h += perna * sin(p.y * 78.0 + p.z * 9.0 + p.x * 6.0 + s);
	f += perna * (0.40 + 0.60 * smoothstep(0.16, 0.09, p.y));
	// tronco: saem da cava pra baixo, e juntam na cintura
	float cava = length(vec2(lado - 0.20, (p.y - 0.47) * 1.2));
	h += tronco * mix(sin(atan(p.y - 0.50, 0.24 - lado) * 7.0 + s), sin(p.y * 64.0 + lado * 14.0 + s), smoothstep(0.34, 0.24, p.y));
	f += tronco * (0.9 * smoothstep(0.17, 0.05, cava) + 0.55 * smoothstep(0.32, 0.22, p.y));
	f *= smoothstep(-0.12, 0.14, n.y + sobra * 0.15);
	funda = clamp(f * 0.85, 0.0, 1.3); // o relevo não leva a sobra: ela é medida de 2 em 2 pontos da tela e faria chuvisco
	forca = clamp(f * 0.85 + sobra * 1.3, 0.0, 1.3);
	return h;
}

vec2 plano(vec3 p, vec3 n) {
	vec3 a = abs(n);
	return a.x >= a.y && a.x >= a.z ? p.zy : (a.y >= a.z ? p.xz : p.xy);
}

vec3 com_relevo(vec3 n, vec3 v, float h) {
	vec3 dx = dFdx(v);
	vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, n);
	vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * n - g);
}

void fragment() {
	vec3 cor = texture(paleta, UV).rgb * tinta;
	vec3 n = NORMAL;
	float borda = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	float rug = 0.85;
	float brilho = 0.3;
	float h = 0.0;
	float longe = -VERTEX.z;
	float ponto_tela = max(length(dFdx(onde)), length(dFdy(onde))); // quanto pano cabe num ponto da tela
	float fino = 1.0 - smoothstep(0.0012, 0.0045, ponto_tela); // a trama some antes de virar chuvisco
	float perto = 1.0 - smoothstep(0.002, 0.007, ponto_tela);
	float d = peca.x;
	// sombra de canto: embaixo do queixo e entre as pernas
	float canto = mix(1.0, 0.72, smoothstep(0.555, 0.625, onde.y) * (1.0 - smoothstep(0.14, 0.26, abs(onde.x))));
	canto *= mix(1.0, 0.78, smoothstep(0.035, 0.0, abs(onde.x)) * (1.0 - smoothstep(0.17, 0.20, onde.y)));
	vec2 uv = plano(onde, face);
	float antes = length(dFdx(onde)) + length(dFdy(onde));
	float agora = length(dFdx(corpo)) + length(dFdy(corpo));
	if (materia == PELE) {
		rug = 0.70;
		brilho = 0.4;
		cor *= 1.0 + borda * borda * vec3(0.10, 0.02, 0.0); // a pele aquece onde vira
	} else if (materia == METAL) {
		// metal escovado: clareia e escurece em faixas conforme o lado pra onde está virado
		float faixa = 0.5 + 0.5 * sin(n.y * 5.0 + n.x * 2.4 + onde.y * 52.0 + onde.x * 14.0);
		float risco = texture(detalhe, vec2(uv.x * 1.5, uv.y * 16.0)).g - 0.5;
		cor = mix(vec3(dot(cor, vec3(0.3, 0.6, 0.1))), cor, 0.65);
		cor *= 0.42 + 0.62 * faixa * faixa + risco * 0.30 * fino;
		cor += smoothstep(0.007, 0.0, d) * 0.10; // quina polida
		rug = 0.24;
		brilho = 0.9;
	} else if (materia == BORRACHA) {
		rug = 0.78;
		brilho = 0.2;
		float friso = smoothstep(0.35, 0.5, abs(fract(atan(onde.x - sign(onde.x) * 0.14, onde.z) * 8.0) - 0.5));
		cor *= 1.0 - 0.12 * friso * perto;
		h = -friso * 0.0015;
	} else if (materia == COURO) {
		vec4 t = texture(detalhe, uv * 5.0) - vec4(0.5);
		vec4 g = texture(detalhe, uv * 1.3 + peca.zz) - vec4(0.5);
		rug = 0.42 + t.r * 0.25;
		brilho = 0.5;
		cor *= 1.0 + t.r * 0.20 * fino + g.b * 0.20;
		h = t.r * 0.0009 * fino;
		float beira = smoothstep(0.009, 0.001, d);
		cor = mix(cor, cor * 0.68, beira); // corte do couro, mais escuro
		h -= beira * 0.0022;
		float pesponto = smoothstep(0.0034, 0.0016, abs(d - 0.0145)) * step(0.36, fract((onde.x - onde.z * 1.1 + onde.y * 0.9) * 42.0));
		cor = mix(cor, mix(cor, vec3(0.86, 0.74, 0.54), 0.6), pesponto * 0.8 * perto);
	} else if (materia <= MALHA) {
		// quanto pano sobra: o tamanho de descanso contra o de agora
		float sobra = clamp((antes / max(agora, 0.00001) - 1.02) * 2.2, 0.0, 1.0) * peca.w;
		float forca;
		float funda;
		vec4 g = texture(detalhe, onde.xy * 0.9 + onde.zz * 0.5 + peca.zz) - vec4(0.5); // mancha grande
		vec4 g2 = texture(detalhe, onde.xy * 1.6 + onde.zz * 0.7 - peca.zz) - vec4(0.5);
		float f = dobras(onde, vec2(g.b, g2.b), sobra, forca, funda);
		float duro = materia == JEANS ? 1.15 : materia == LA ? 0.60 : materia == MALHA ? 0.80 : 1.0;
		duro *= smoothstep(0.004, 0.030, d) * mix(0.25, 1.0, peca.w);
		forca *= duro;
		float vale = f * forca;
		cor *= 1.0 + vale * 0.10;
		h += f * funda * duro * 0.0055;
		vec4 t = texture(detalhe, uv * 7.0) - vec4(0.5);
		if (materia == JEANS) {
			float sarja = sin((uv.x + uv.y) * 900.0) * fino;
			cor *= 1.0 + sarja * 0.07 + t.a * 0.26 * fino + g.b * 0.34;
			cor = mix(cor, cor * 1.28 + 0.03, clamp(vale * 0.35, 0.0, 0.35)); // gasto na crista da dobra
			rug = 0.86;
		} else if (materia == LA) {
			cor *= 1.0 + (t.a * 0.24 + t.r * 0.30) * fino + g.b * 0.14;
			rug = 0.96;
		} else if (materia == MALHA) {
			float punho = smoothstep(0.045, 0.030, d) * peca.w; // ribana
			float canela = sin((uv.x * 0.8 + uv.y * 0.15) * 330.0);
			cor *= 1.0 + t.a * 0.28 * fino + g.b * 0.14 + canela * punho * 0.13 * fino;
			h += canela * punho * 0.0006 * fino;
			rug = 0.95;
		} else {
			cor *= 1.0 + t.a * 0.30 * fino + g.b * 0.15;
			rug = 0.90;
		}
		// barra virada: uma beirada mais grossa e o pesponto logo acima
		h += smoothstep(0.024, 0.016, d) * 0.0026;
		cor *= 1.0 - 0.22 * smoothstep(0.0055, 0.0, abs(d - 0.021)) * (0.4 + 0.6 * perto);
		float ponto = smoothstep(0.0030, 0.0012, abs(d - 0.0125)) * step(0.38, fract((uv.x * 1.07 + uv.y * 0.93) * 44.0));
		vec3 linha = materia == JEANS ? vec3(0.62, 0.30, 0.08) : cor * (dot(cor, vec3(0.33)) > 0.30 ? 0.62 : 1.9) + 0.02;
		cor = mix(cor, linha, ponto * 0.7 * perto);
		// fiapo: o pano pega luz na beirada
		cor += cor * borda * borda * borda * (materia == LA || materia == MALHA ? 0.75 : 0.40);
		canto *= mix(0.80, 1.0, smoothstep(0.0, 0.012, d));
		brilho = 0.15;
	}
	NORMAL = com_relevo(n, VERTEX, h * tamanho * perto);
	ALBEDO = cor * canto;
	ROUGHNESS = clamp(rug, 0.2, 1.0);
	SPECULAR = brilho;
}
