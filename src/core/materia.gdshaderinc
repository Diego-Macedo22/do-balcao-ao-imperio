// A biblioteca de matéria do jogo: o que faz uma cor lisa parecer madeira, metal, tecido, pedra ou folha.
// Uma textura só (fontes_dados/materia.py), lida UMA vez por pixel. Nenhuma cor é trocada: a matéria só varia em volta da que o
// modelo já tem, e de longe some sozinha (o mipmap da textura é cinza médio).
// NIVEL (Graficos, "materia"): 0 = só cor, brilho e metal; 1 = mais veio, grão e uso; 2 = mais relevo e o aveludado do tecido.
#ifndef NIVEL
#define NIVEL 2
#endif

const int M_TINTA = 0;    // tinta, plástico, laca: quase lisa
const int M_MADEIRA = 1;
const int M_METAL = 2;    // escovado
const int M_TECIDO = 3;
const int M_PEDRA = 4;    // concreto, reboco, cerâmica, barro
const int M_FOLHA = 5;
const int M_LISA = 6;     // comida, pele, papel, tela: não mexe
const int M_PALHA = 7;    // sapê, vime, corda
// Madeira que já tem desenho na textura: aproveita o desenho pro relevo e pro brilho.
const int M_DESENHADA = 8;

uniform sampler2D detalhe : filter_linear_mipmap, repeat_enable, hint_default_white;

// O plano da face, com V correndo no sentido do veio (eixo 0 = x, 1 = y, 2 = z).
vec2 plano_da_face(vec3 p, vec3 n, int eixo) {
	vec3 a = abs(n);
	if (a.x >= a.y && a.x >= a.z) return eixo == 2 ? p.yz : p.zy;
	if (a.y >= a.z) return eixo == 2 ? p.xz : p.zx;
	return eixo == 1 ? p.xy : p.yx;
}

// Inclina a normal conforme a altura muda de um pixel pro vizinho: relevo sem textura de normal nem tangente.
vec3 com_relevo(vec3 n, vec3 v, float h) {
	vec3 dx = dFdx(v);
	vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, n);
	vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * n - g);
}

// Devolve a altura do relevo em metros (0 = plano).
float materia(int m, vec3 p, vec3 n, int eixo, float luz_do_desenho, float de_frente, inout vec3 cor, inout float rug, inout float metal) {
#if NIVEL == 0
	return 0.0;
#else
	if (m == M_LISA) return 0.0;
	vec2 uv = plano_da_face(p, n, eixo);
	vec2 escala = vec2(1.0);
	if (m == M_MADEIRA) escala = vec2(2.6, 0.85);
	else if (m == M_METAL) escala = vec2(15.0, 0.55);  // risco fino: largo, o inox parecia tábua cinza
	else if (m == M_TECIDO) escala = vec2(2.6);
	else if (m == M_PEDRA) escala = vec2(1.15);
	else if (m == M_PALHA) escala = vec2(2.3, 1.1);
	vec4 t = texture(detalhe, uv * escala) - vec4(0.5);
	float h = 0.0;
	if (m == M_MADEIRA || m == M_PALHA) {
		// madeira pintada de claro mostra menos veio que a envernizada
		float maior = max(cor.r, max(cor.g, cor.b));
		float viva = clamp((maior - min(cor.r, min(cor.g, cor.b))) / max(maior, 0.001) * 1.5, 0.22, 1.0);
		float forca = m == M_PALHA ? 1.1 : 0.60 * viva;
		cor *= 1.0 + t.g * forca + t.b * 0.26 * viva;
		cor.r *= 1.0 + t.b * 0.07;  // a mancha puxa pro quente, como verniz
		rug = clamp(rug - 0.10 - t.g * 0.30 + t.b * 0.12 + (m == M_PALHA ? 0.3 : 0.0), 0.2, 1.0);
		h = t.g * (m == M_PALHA ? 0.006 : 0.0022);
	} else if (m == M_METAL) {
		cor *= 1.0 + t.g * 0.07;
		rug = clamp(rug - 0.08 + t.g * 0.14, 0.16, 1.0);
		h = t.g * 0.00015;
	} else if (m == M_TECIDO) {
		cor *= 1.0 + t.a * 0.34 + t.b * 0.14;
		rug = 0.94;
		h = t.a * 0.0022;
	#if NIVEL >= 2
		float borda = 1.0 - de_frente;
		cor += cor * borda * borda * borda * 0.9;  // o fiapo do pano pega luz na beirada
	#endif
	} else if (m == M_PEDRA) {
		cor *= 1.0 + t.r * 0.30 + t.b * 0.24;
		rug = clamp(rug + t.r * 0.3 + t.b * 0.14, 0.12, 1.0);
		h = (t.r + t.b * 0.6) * 0.0020;
	} else if (m == M_FOLHA) {
		cor *= 1.0 + t.b * 0.55 + t.g * 0.22;
		cor.g *= 1.0 - t.b * 0.10;  // folha velha amarela, folha nova mais verde
		rug = clamp(rug - 0.06 + t.r * 0.2, 0.3, 1.0);
	} else if (m == M_DESENHADA) {
		cor *= 1.0 + t.b * 0.16;
		rug = clamp(rug - 0.06 + (0.75 - luz_do_desenho) * 0.55 + t.b * 0.16, 0.2, 1.0);  // o veio escuro é fundo e fosco
		h = luz_do_desenho * 0.0030;
	} else {
		cor *= 1.0 + t.b * 0.10 + t.r * 0.07;
		rug = clamp(rug + t.b * 0.24 + t.r * 0.10, 0.14, 1.0);  // marca de dedo: o brilho não é igual na peça toda
		h = t.r * 0.0005;
	}
	return h;
#endif
}
