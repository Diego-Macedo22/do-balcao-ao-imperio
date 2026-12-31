shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// retângulo de canto redondo que some macio na borda; tamanho e força vêm de cada instância

uniform vec3 cor : source_color;
uniform float puxa = 0.0035;  // chega um tico pra câmera (não muda nada na tela): sem piscar com o piso, que às vezes está na mesma altura
varying flat vec4 dado;
varying vec2 lugar;

void vertex() {
	dado = INSTANCE_CUSTOM;
	lugar = VERTEX.xz * dado.xy;  // em metros, a partir do meio
	POSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * (1.0 - puxa), 1.0);
}

void fragment() {
	vec2 metade = dado.xy * 0.5;
	vec2 miolo = max(metade - dado.z * 1.5, vec2(0.0));  // escuro cheio até aqui; daí some até a ponta
	float f = 1.0 - clamp(length(max(abs(lugar) - miolo, 0.0) / (metade - miolo)), 0.0, 1.0);
	ALBEDO = cor;
	ALPHA = dado.w * f * f * (3.0 - 2.0 * f);
}
