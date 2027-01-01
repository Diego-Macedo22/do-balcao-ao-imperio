shader_type spatial;
render_mode cull_disabled;
// Rua, calçada e grama da cidade (fora da praia, que é areia.gdshader). Ver chao.gdshaderinc.
#include "res://src/loja/chao.gdshaderinc"

uniform sampler2D detalhe : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float quanto = 1.0;
varying vec2 p;
varying vec4 que;

void vertex() {
	p = VERTEX.xz;
	que = que_chao(COLOR.rgb);
	if (!OUTPUT_IS_SRGB) COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92), lessThan(COLOR.rgb, vec3(0.04045)));
}

void fragment() {
	float rug = 0.85;
	ALBEDO = chao_da_rua(COLOR.rgb, que, p, detalhe, quanto, -VERTEX.z, rug);
	ROUGHNESS = rug;
	SPECULAR = 0.3;
}
