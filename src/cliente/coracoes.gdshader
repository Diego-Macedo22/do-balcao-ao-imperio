shader_type spatial;
// Anel de corações da paciência do cliente (src/cliente/anel_coracoes.gd).
// Um quadrado virado pra câmera; os corações são desenhados aqui, sem textura.
// O coração 0 fica no topo e os outros seguem no sentido do relógio. Esvaziam do último pro primeiro,
// e o que está acabando some num giro de ponteiro de relógio.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform int total = 5;
uniform float cheios = 5.0;          // corações que restam (3.4 = 3 cheios e o 4º com 40%)
uniform float perdendo = 0.0;        // 1 = paciência acabou: contorno vermelho e coração partido no meio
uniform float nota = 1.0;            // nota de espera que resta (0..1), no coração partido
uniform float pulso = 0.0;           // 0..1, pisca o coração partido
uniform vec4 cor_cheio : source_color = vec4(1.0, 0.33, 0.45, 1.0);
uniform vec4 cor_vazio : source_color = vec4(1.0, 0.97, 0.94, 0.85);
uniform vec4 cor_contorno : source_color = vec4(0.14, 0.10, 0.24, 1.0);
uniform vec4 cor_alerta : source_color = vec4(0.95, 0.18, 0.2, 1.0);

const float RAIO_ANEL = 0.31;
const float TAM = 0.19;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

float dot2(vec2 v) { return dot(v, v); }

// distância até um coração de ~1 de altura com a ponta pra baixo (Inigo Quilez)
float sd_coracao(vec2 p) {
	p.y += 0.5;
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) {
		return sqrt(dot2(p - vec2(0.25, 0.75))) - sqrt(2.0) / 4.0;
	}
	return sqrt(min(dot2(p - vec2(0.0, 1.0)), dot2(p - 0.5 * max(p.x + p.y, 0.0)))) * sign(p.x - p.y);
}

// 1 se o ângulo do ponto (a partir das 12h, no sentido do relógio) ainda está na parte cheia
float fatia(vec2 p, float frac) {
	float a = atan(p.x, p.y);          // 0 no topo, cresce pro lado direito
	a = mod(a + TAU, TAU) / TAU;
	return step(a, frac);
}

// pinta um coração em `c` com `frac` de recheio; devolve cor com alfa
vec4 coracao(vec2 uv, vec2 c, float tam, float frac, vec4 contorno, float aa) {
	vec2 p = (uv - c) / tam;
	float d = sd_coracao(p) * tam;
	float borda = 0.026;
	float dentro = 1.0 - smoothstep(-aa, aa, d + borda);
	float fora = 1.0 - smoothstep(-aa, aa, d);
	vec4 recheio = mix(cor_vazio, cor_cheio, fatia(uv - c, frac));
	vec4 cor = mix(contorno, recheio, dentro);
	cor.a *= fora;
	return cor;
}

void fragment() {
	vec2 uv = vec2(UV.x - 0.5, 0.5 - UV.y);   // centro no meio, y pra cima
	float aa = fwidth(uv.x) * 1.2;
	vec4 cor = vec4(0.0);
	vec4 contorno = mix(cor_contorno, cor_alerta, perdendo);
	for (int i = 0; i < total; i++) {
		float ang = float(i) / float(total) * TAU;
		vec2 c = vec2(sin(ang), cos(ang)) * RAIO_ANEL;
		float frac = clamp(cheios - float(i), 0.0, 1.0);
		vec4 h = coracao(uv, c, TAM, frac, contorno, aa);
		cor = mix(cor, vec4(h.rgb, 1.0), h.a);
		cor.a = max(cor.a, h.a);
	}
	if (perdendo > 0.5) {
		// coração partido no meio, batendo; o recheio é a nota de espera que ainda resta
		float tam = 0.2 * (1.0 + 0.12 * pulso);
		vec4 h = coracao(uv, vec2(0.0), tam, nota, cor_alerta, aa);
		// rachadura em zigue-zague no meio
		float tri = abs(fract(uv.y / tam * 2.5) - 0.5) * 4.0 - 1.0;  // onda triangular: zigue-zague
		float zig = abs(uv.x - 0.022 * tri) - 0.011;
		float racha = (1.0 - smoothstep(-aa, aa, zig)) * step(sd_coracao(uv / tam) , -0.02);
		h.rgb = mix(h.rgb, cor_contorno.rgb, racha);
		cor = mix(cor, vec4(h.rgb, 1.0), h.a);
		cor.a = max(cor.a, h.a);
	}
	ALBEDO = cor.rgb;
	ALPHA = cor.a;
}
