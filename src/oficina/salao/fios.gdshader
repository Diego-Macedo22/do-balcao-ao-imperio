shader_type spatial;
render_mode cull_disabled;
// As mechas. Uma malha só, igual pra todo cabelo (Mechas): cada vértice sabe de que mecha é e em que altura dela está, e acha o lugar
// na grade do CabeloVivo. Por isso cortar, secar ou enrolar não custa nada aqui: muda a grade e as mechas vão atrás.
// tipo 0 fitas (liso e ondas), 1 molas (cachos), 2 tufos (crespo), 3 trancinhas.
#include "res://src/oficina/salao/fios_comum.gdshaderinc"

uniform sampler2D normais : filter_linear, repeat_enable; // xyz = pra fora, a = altura / 0.4
uniform sampler2D cores : filter_linear, repeat_enable; // a = água
uniform int tipo = 0;
uniform int sentido = 0; // 1 pra trás, 2 de lado: o alto da cabeça usa as mechas deitadas
uniform int puxado = 0; // preso: esticado, sem ponta solta; 1 = e tudo corre pra nuca

varying vec3 v_cor;
varying vec3 v_fio; // direção do fio
varying vec2 v_s; // -1 a 1 na largura, 0 a 1 no comprimento
varying float v_acaso;
varying float v_agua;

vec4 pesos(float t) {
	float a = t * t;
	float b = a * t;
	return 0.5 * vec4(-b + 2.0 * a - t, 3.0 * b - 5.0 * a + 2.0, -3.0 * b + 4.0 * a + t, b - a);
}

// O ponto da superfície em (coluna, linha), com curva de verdade entre os pontos da grade: nada de canto de Lego.
vec3 ponto(float u, float v) {
	v = clamp(v, 0.0, float(LINHAS - 1));
	int c = int(floor(u));
	int j = int(floor(v));
	vec4 a = pesos(u - floor(u));
	vec4 b = pesos(v - floor(v));
	vec3 r = vec3(0.0);
	for (int y = 0; y < 4; y++) {
		int l = clamp(j + y - 1, 0, LINHAS - 1);
		vec3 s = da_grade(c - 1, l).xyz * a.x + da_grade(c, l).xyz * a.y + da_grade(c + 1, l).xyz * a.z + da_grade(c + 2, l).xyz * a.w;
		r += s * (y == 0 ? b.x : y == 1 ? b.y : y == 2 ? b.z : b.w);
	}
	return r;
}

// Quanto de fio já passou até (coluna, linha).
float andado(float u, float v) {
	v = clamp(v, 0.0, float(LINHAS - 1));
	int c = int(floor(u));
	int j = int(floor(v));
	int k = min(j + 1, LINHAS - 1);
	float a = mix(fract(da_grade(c, j).w), fract(da_grade(c + 1, j).w), fract(u));
	float b = mix(fract(da_grade(c, k).w), fract(da_grade(c + 1, k).w), fract(u));
	return mix(a, b, fract(v)) * 4.0;
}

// Mecha deitada no topo: anda em linha reta da testa à nuca (ou de um lado ao outro) e depois desce.
vec2 deitada(float x, float t) {
	float z = 1.0 - t * 2.0;
	vec2 p = sentido == 2 ? vec2(-z, x) : vec2(x, z);
	float r = length(p);
	float lim = 0.999;
	if (r > lim) {
		p *= lim / r;
		r = lim;
	}
	return vec2(atan(p.x, p.y) / TAU * float(COLUNAS), asin(r) / (PI * 0.5) * 5.0);
}

void vertex() {
	float u = UV.x * float(COLUNAS);
	float s = UV.y;
	float t = UV2.x;
	float acaso = UV2.y;
	float v0 = CUSTOM0.x;
	float ate = CUSTOM0.y; // até que parte do comprimento esta mecha vai
	float larga = CUSTOM0.z;
	float deita = CUSTOM0.w;
	float outro = fract(acaso * 17.31);
	bool some = false;
	float fim = da_coluna(u).x;
	float v = 0.0;
	float uu = u;
	float sobra = 0.0;
	if (tipo == 2) {
		v = ate * max(fim, 9.5);
	} else if (deita > 0.5) {
		some = sentido == 0;
		vec2 q = deitada(UV.x * 2.0 - 1.0, mix(v0, ate, t));
		uu = q.x;
		v = q.y;
	} else {
		if (sentido > 0) v0 = max(v0, 4.6);
		float ve = mix(v0, fim, ate);
		sobra = max(t - 0.88, 0.0) / 0.12;
		v = mix(v0, ve, min(t / 0.88, 1.0));
		if (puxado == 1) { // o que está preso corre pra trás
			uu = mix(u, 32.0, smoothstep(0.25, 1.0, t) * 0.45 * smoothstep(3.0, 7.0, v));
		}
	}
	// de que textura é o cabelo aqui
	float onde_olha = tipo == 2 ? v : mix(v0, max(fim, v0), deita > 0.5 ? 0.1 : ate * 0.6);
	int qual = int(da_grade(int(floor(uu + 0.5)), int(clamp(floor(onde_olha + 0.5), 1.0, 20.0))).w);
	if (tipo == 0 ? qual > 1 : qual != tipo + 1) some = true;
	vec2 onde = vec2((uu + 0.5) / float(COLUNAS), (clamp(v, 0.0, 20.0) + 0.5) / float(LINHAS));
	vec4 nv = texture(normais, onde);
	vec3 n = normalize(nv.xyz * 2.0 - 1.0);
	float vol = nv.a * 0.4;
	float e = smoothstep(0.014, 0.05, vol);
	if (e <= 0.02) some = true;
	vec3 p = ponto(uu, v);
	vec3 fio;
	if (deita > 0.5) {
		vec2 q2 = deitada(UV.x * 2.0 - 1.0, mix(v0, ate, t) + 0.03);
		fio = ponto(q2.x, q2.y) - p;
	} else {
		float antes = min(v, max(fim - 0.6, v0));
		fio = ponto(uu, antes + 0.6) - ponto(uu, antes);
	}
	fio = length(fio) > 0.0001 ? normalize(fio) : vec3(0.0, -1.0, 0.0);
	n = normalize(n - fio * dot(n, fio));
	vec3 lado = normalize(cross(fio, n));
	float longe = andado(uu, v);
	float agua = texture(cores, onde).a;
	float seca = (1.0 - 0.75 * agua) * (puxado > 0 ? 0.25 : 1.0);
	if (puxado > 0) sobra = 0.0;
	float cresce = smoothstep(0.0, 0.22, t);
	vec3 normal = n;
	if (tipo == 0) {
		float baixo = smoothstep(0.010, 0.060, vol); // rente à pele a mecha é fina e deitada
		float w = larga * mix(0.22, 1.0, baixo) * (0.55 + 0.45 * cresce) * (1.0 - smoothstep(0.55, 1.0, t) * (0.62 + 0.36 * outro)) * mix(0.35, 1.0, e) * mix(1.0, 0.72, agua);
		float ergue = 0.004 * e + (0.004 + 0.018 * outro) * e * sin(PI * clamp(t * 0.92 + 0.06, 0.0, 1.0)) * seca;
		if (qual == 1) {
			float fase = longe * 21.0 + sin(UV.x * TAU * 3.0) * 1.4 + (acaso - 0.5) * 1.3;
			float forca = smoothstep(0.12, 0.45, t) * e * seca;
			p += lado * sin(fase) * 0.020 * forca + n * cos(fase) * 0.012 * forca;
		} else {
			p += lado * sin(longe * 5.0 + acaso * 40.0) * 0.007 * t * seca;
		}
		p += fio * sobra * mix(0.004, 0.050, outro * outro) * e;
		p -= n * sobra * 0.012 * seca;
		float alto = (1.0 - s * s) * w * mix(0.25, 0.62, baixo);
		ergue *= mix(0.3, 1.0, baixo);
		p += lado * s * w + n * (ergue + alto);
		normal = normalize(n + lado * s * 0.95 - fio * 0.0);
	} else if (tipo == 1) { // mola
		float giro = longe * mix(58.0, 74.0, outro) + acaso * TAU;
		float solta = smoothstep(0.0, 0.22, t) * mix(0.45, 1.0, e) * mix(1.0, 0.55, agua) * (0.55 + 0.45 * smoothstep(0.0, 0.25, vol * 2.0));
		float raio = (0.024 + 0.016 * outro) * solta * mix(0.18, 1.0, smoothstep(0.8, 4.2, v)); // no cocuruto, rente
		vec3 fora = lado * cos(giro) + n * sin(giro);
		p += fio * sobra * 0.03 + fora * raio + n * (0.006 + 0.016 * outro) * e;
		float w = larga * mix(0.5, 1.0, cresce) * (1.0 - 0.55 * smoothstep(0.8, 1.0, t)) * mix(0.5, 1.0, e);
		p += fio * s * w;
		p += fora * (1.0 - s * s) * w * 0.30;
		normal = normalize(fora * 1.1 + n * 0.5 + fio * s * 0.5);
	} else if (tipo == 2) { // tufo: um domo, (s, t) é o lugar nele
		float a = s * PI;
		float r = larga * mix(0.35, 1.0, smoothstep(0.02, 0.10, vol)) * mix(1.0, 0.75, agua);
		vec3 em = lado * cos(a) + fio * sin(a);
		float cima = sqrt(max(1.0 - t * t, 0.0));
		p += em * t * r + n * (cima * r * 0.95 - r * 0.20);
		normal = normalize(em * t * 0.55 + n * (cima * 0.6 + 0.55));
	} else { // trancinha: gomos que se alternam
		float passo = longe * 62.0 + acaso * 40.0;
		float gomo = abs(sin(passo));
		float w = larga * mix(0.55, 1.0, e) * mix(0.35, 1.0, smoothstep(0.0, 4.0, v)) * (0.72 + 0.40 * gomo) * (1.0 - 0.5 * smoothstep(0.93, 1.0, t));
		p += lado * (s * w + sin(passo) * 0.0035) + n * ((1.0 - s * s) * w * 0.9 + 0.004);
		p += fio * sobra * 0.02;
		normal = normalize(n + lado * s * 1.1 + fio * cos(passo) * sign(sin(passo)) * 0.45);
	}
	vec3 cor = linear(texture(cores, onde).rgb);
	float fundo = mix(0.66, 1.0, smoothstep(0.0, 0.30, t)) * mix(0.90, 1.0, e);
	v_cor = cor * fundo * (0.80 + 0.36 * acaso);
	if (tipo == 3) v_cor *= 0.72 + 0.34 * abs(sin(longe * 62.0 + acaso * 40.0));
	if (tipo == 2) v_cor = cor * (0.62 + 0.46 * (1.0 - t)) * (0.84 + 0.26 * acaso);
	p = balancar(p, da_coluna(uu).y, acaso * 5.0);
	VERTEX = some ? vec3(0.0, 0.3, 0.0) : p;
	NORMAL = normal;
	v_fio = (MODELVIEW_MATRIX * vec4(fio, 0.0)).xyz;
	v_s = vec2(s, t);
	v_acaso = acaso;
	v_agua = agua;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 cor = v_cor;
	float liso = 0.0;
	if (tipo == 0) { // os fios dentro da mecha
		float x = v_s.x * 5.5 + v_acaso * 50.0;
		float risco = 0.5 + 0.5 * sin(x * 3.1 + sin(v_s.y * 7.0 + v_acaso * 20.0) * 0.8);
		risco = risco * 0.6 + 0.4 * (0.5 + 0.5 * sin(x * 7.7 + 1.3));
		cor *= 0.84 + 0.24 * risco;
		cor *= 1.0 - 0.30 * smoothstep(0.72, 1.0, abs(v_s.x));
		liso = 1.0;
	} else if (tipo == 1) {
		cor *= (0.94 + 0.08 * sin(v_s.x * 7.0)) * (1.0 - 0.35 * smoothstep(0.55, 1.0, abs(v_s.x)));
		liso = 0.55;
	} else if (tipo == 2) { // cada tufo é um caracolzinho
		float volta = v_s.x * PI + v_s.y * 9.0 + v_acaso * TAU;
		cor *= 0.80 + 0.30 * smoothstep(-0.5, 0.9, sin(volta));
	} else if (tipo == 3) {
		cor *= 1.0 - 0.35 * smoothstep(0.6, 1.0, abs(v_s.x));
		liso = 0.25;
	}
	ALBEDO = cor;
	ROUGHNESS = mix(tipo == 2 ? 0.95 : 0.62, 0.25, v_agua);
	SPECULAR = 0.25;
	// o brilho que corre atravessado nos fios
	vec3 h = normalize(VIEW + vec3(0.15, 0.95, 0.35));
	float a = dot(normalize(v_fio), h);
	float brilho = pow(max(1.0 - a * a, 0.0), 60.0) * max(dot(n, h), 0.0);
	EMISSION = (cor * 0.55 + vec3(0.05)) * brilho * liso * (0.55 + 0.9 * v_agua);
}
