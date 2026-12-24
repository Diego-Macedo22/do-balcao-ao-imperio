shader_type spatial;
render_mode cull_back, shadows_disabled;
// Sujeira que se enxerga (VisualSujeira). Um shader só pra lixo, poça, mancha do chão, mofo e teia.
// UV.x < 0 = pedaço "sólido", sem textura: usa a cor de vértice. Com OPACO definido (lixo do chão) nem
// existe alpha, e a peça vai pra fila opaca, a barata.

#ifndef OPACO
uniform sampler2D textura : source_color, hint_default_white, filter_linear_mipmap, repeat_disable;
uniform float opacidade : hint_range(0.0, 1.0) = 1.0;
#endif
uniform float minimo : hint_range(0.0, 1.0) = 0.12;  // luz própria: legível com a loja apagada
uniform float aspereza : hint_range(0.0, 1.0) = 0.85;
uniform float puxa = 0.003;  // chega um tico pra câmera (não muda nada na tela): sem piscar com piso/parede
uniform float destaque = 0.0;
uniform vec3 cor_destaque : source_color = vec3(0.949, 0.702, 0.239);  // mostarda = atenção

varying flat float pulso;

void vertex() {
	// mesma conta do StandardMaterial3D (vertex_color_is_srgb)
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92,
				lessThan(COLOR.rgb, vec3(0.04045)));
	}
	pulso = destaque * (0.55 - 0.45 * cos(TIME * 3.6));
	POSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * (1.0 - puxa), 1.0);
}

void fragment() {
	vec4 c = COLOR;
#ifndef OPACO
	c *= mix(texture(textura, max(UV, vec2(0.0))), vec4(1.0), step(UV.x, -0.5));
	ALPHA = c.a * opacidade;
#endif
	// o pulso acende só o que já é claro (fio, auréola, papel): o escuro continua escuro e o contraste cresce
	float claro = smoothstep(0.06, 0.55, dot(c.rgb, vec3(0.299, 0.587, 0.114)));
	ALBEDO = c.rgb;
	ROUGHNESS = aspereza;
	SPECULAR = 0.55 * (1.0 - aspereza);  // mofo e teia são foscos: reflexo rasante lavava o preto do mofo
	EMISSION = c.rgb * minimo + cor_destaque * pulso * (0.04 + 0.8 * claro);
}
