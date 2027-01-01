shader_type spatial;
render_mode cull_disabled;
// O chão da praia. As partes de cor lisa da cidade vêm juntas numa malha só (cor no vértice): aqui só o que é da cor da areia
// ganha manchas, ondinhas do vento, grão, pegadas e a beira molhada, onde a onda vai e volta. O resto sai como sempre saiu.
// `riqueza`: 1 média, 2 alta, 3 máxima. Tudo sai de uma textura com mipmap: de longe ela some sozinha, sem formigar.
#include "res://src/loja/chao.gdshaderinc"
uniform sampler2D detalhe : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D ruido : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float riqueza = 2.0;
uniform bool so_areia = false; // a malha inteira é areia (o quiosque)
uniform mat4 pra_cidade = mat4(1.0);
uniform vec3 areia : source_color = vec3(0.953, 0.851, 0.643);
uniform float beira = -95.4; // z (na cidade) onde o mar encosta na areia
varying vec2 p;
varying float eh;
varying vec4 que;

void vertex() {
	p = (pra_cidade * vec4(VERTEX, 1.0)).xz;
	eh = so_areia ? 1.0 : 1.0 - step(0.05, distance(COLOR.rgb, vec3(0.953, 0.851, 0.643)));
	que = eh > 0.5 ? vec4(0.0) : que_chao(COLOR.rgb);
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92), lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

float sorte(vec2 c) {
	vec3 q = fract(vec3(c.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec3 c = COLOR.rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.5;
	if (eh > 0.5) {
		c = areia;
		SPECULAR = 0.15; // o sol raso estourava na beira molhada
		float longe = -VERTEX.z;
		vec4 g = texture(ruido, p * 0.31);
		vec4 m = texture(ruido, p * 0.037 + vec2(0.31, 0.17));
		c *= mix(vec3(0.88, 0.86, 0.84), vec3(1.06, 1.05, 1.02), m.b); // manchas largas: mais fofa, mais pisada
		c *= 0.93 + 0.14 * g.r; // grão
		float seco = smoothstep(beira + 3.0, beira + 8.0, p.y + (m.b - 0.5) * 3.0);
		if (riqueza > 1.5) {
			float g2 = texture(ruido, p * 0.31 + vec2(0.012, 0.016)).g; // a luz raspa a ondinha
			c *= 1.0 + (g.g - g2) * 0.42 * seco * smoothstep(0.42, 0.68, m.b);
			// pegadas: poucas, em pares, só de perto
			if (longe < 26.0) {
				vec2 q = p * 0.8;
				vec2 casa = floor(q);
				float s = sorte(casa);
				if (s < 0.15) {
					vec2 l = fract(q) - 0.5;
					float a = sorte(casa + 7.3) * 6.283;
					l = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * l;
					float lado = l.x > 0.0 ? 1.0 : -1.0;
					vec2 e = (l - vec2(0.10 * lado, 0.13 * lado)) / vec2(0.055, 0.125);
					float r = length(e);
					float f = 1.0 - smoothstep(12.0, 26.0, longe);
					c *= 1.0 - 0.24 * f * (1.0 - smoothstep(0.7, 1.05, r));
					c *= 1.0 + 0.10 * f * smoothstep(0.85, 1.1, r) * (1.0 - smoothstep(1.1, 1.45, r));
				}
			}
		}
		// a beira: areia escura de molhada e a língua d'água que vai e volta
		float d = p.y - beira;
		if (d < 12.0) {
			c *= mix(vec3(0.60, 0.56, 0.52), vec3(1.0), seco);
			ROUGHNESS = mix(0.5, 0.85, seco);
			float vem = 2.1 + 1.35 * sin(TIME * 0.52 + p.x * 0.045 + m.b * 3.0) + 0.55 * sin(p.x * 0.19 + TIME * 0.21);
			float agua = 1.0 - smoothstep(vem - 0.25, vem, d);
			c = mix(c, mix(vec3(0.13, 0.52, 0.52), c, clamp(d / 6.0, 0.25, 0.8)), agua);
			ROUGHNESS = mix(ROUGHNESS, 0.12, agua);
			float renda = texture(ruido, p * vec2(0.22, 0.30) + vec2(0.0, TIME * 0.02)).a;
			float borda = smoothstep(vem - 0.85, vem - 0.12, d) * agua;
			c = mix(c, vec3(0.92, 0.96, 0.95), clamp(borda * (0.45 + renda), 0.0, 0.95) + agua * renda * 0.28);
		}
	} else {
		SPECULAR = 0.3;
		float rug = 0.85;
		c = chao_da_rua(c, que, p, detalhe, 1.0, -VERTEX.z, rug);
		ROUGHNESS = rug;
	}
	ALBEDO = c;
}
