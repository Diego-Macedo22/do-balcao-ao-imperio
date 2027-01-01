shader_type spatial;
// Piso e parede da loja: o desenho de sempre, com matéria (veio, rejunte, brilho gasto) e a sombra que se junta nos cantos, na
// quina do forro e no rodapé. A sombra sai da planta da loja (uniforme global `sala`), não da tela: custa umas contas por pixel,
// não treme e existe até no perfil mais leve.
#include "res://src/core/materia.gdshaderinc"

global uniform vec4 sala;  // x0, z0, x1, z1 do lote
uniform sampler2D desenho : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 tinta : source_color = vec3(1.0);
uniform float aspereza = 0.7;
uniform int feito_de = 0;
uniform float metros = 0.0;  // > 0: a estampa segue o mundo, uma repetição a cada tantos metros
uniform float sombra = 1.0;
varying vec3 onde;
varying vec3 face;

void vertex() {
	onde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = metros > 0.0 ? onde.xz / metros : UV;
	vec3 d = texture(desenho, uv).rgb;
	vec3 cor = d * tinta;
	float rug = aspereza;
	float metal = 0.0;
	float h = materia(feito_de, onde, face, 2, dot(d, vec3(0.333)), abs(dot(NORMAL, VIEW)), cor, rug, metal);
#if NIVEL >= 1
	if (abs(face.y) > 0.5) {
		float anda = texture(detalhe, onde.xz * 0.13).b - 0.5;  // onde se pisa mais o piso é mais claro e liso
		cor *= 1.0 + anda * 0.15;
		rug = clamp(rug - anda * 0.25, 0.12, 1.0);
	}
#endif
#if NIVEL >= 2
	float perto = 1.0 - smoothstep(3.0, 8.0, -VERTEX.z);
	if (perto > 0.0) NORMAL = com_relevo(NORMAL, VERTEX, h * perto);
#endif
	vec2 a = onde.xz - sala.xy;
	vec2 b = sala.zw - onde.xz;
	if (min(min(a.x, a.y), min(b.x, b.y)) > -0.35) {
		float o;
		if (abs(face.y) > 0.5) {
			vec2 m = max(min(a, b), 0.0);
			o = 0.34 * (exp(-m.x * 4.5) + exp(-m.y * 4.5)) + 0.10 * (exp(-m.x * 0.9) + exp(-m.y * 0.9));
		} else {
			float y = mod(max(onde.y, 0.0), 3.18);
			vec2 m = max(min(a, b), 0.0);
			float lado = abs(face.x) > 0.5 ? m.y : m.x;
			o = 0.30 * exp(-y * 6.0) + 0.30 * exp(-max(2.95 - y, 0.0) * 3.2) + 0.28 * exp(-lado * 3.0);
		}
		o = clamp(o * sombra, 0.0, 0.62);
		cor *= vec3(1.0 - o, 1.0 - o * 1.06, 1.0 - o * 1.10);  // sombra de casa é quente
	}
	ALBEDO = cor;
	ROUGHNESS = rug;
}
