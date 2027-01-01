shader_type spatial;
render_mode cull_disabled;
// O forro do cabelo: fecha o volume por baixo das mechas (fios.gdshader). Nos lugares raspados é ele que aparece.
#include "res://src/oficina/salao/fios_comum.gdshaderinc"

uniform sampler2D desenho : filter_linear_mipmap, repeat_enable;
uniform float aspero = 0.5;
uniform float recuo = 0.0; // quanto entra pra baixo das mechas
uniform vec3 tinta = vec3(1.0);
uniform float fundo = 1.0; // e escurece

void vertex() {
	float u = UV.x / 3.0 * float(COLUNAS);
	VERTEX = balancar(VERTEX - NORMAL * recuo, UV2.x > 0.5 ? 0.0 : da_coluna(u).y, u * 0.1);
	COLOR.rgb = linear(COLOR.rgb * tinta);
}

void fragment() {
	ALBEDO = COLOR.rgb * texture(desenho, UV).rgb * fundo;
	ROUGHNESS = aspero;
	SPECULAR = 0.3;
}
