shader_type spatial;
render_mode cull_disabled;
// Árvores, palmeiras e moitas da cidade: a copa balança com o vento (o tronco não), cada uma no seu tempo, e a folha tem mancha de
// luz em vez de ser uma bola de uma cor só.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D detalhe : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float vento = 1.0;
varying vec3 p;

void vertex() {
	vec3 raiz = MODEL_MATRIX[3].xyz;
	float h = max(VERTEX.y - 1.2, 0.0);
	float t = TIME * 1.1 + raiz.x * 0.21 + raiz.z * 0.17;
	float rajada = 0.6 + 0.4 * sin(TIME * 0.23 + raiz.x * 0.03);
	float curva = min(h * 0.016, 0.11) * rajada * vento;
	VERTEX.x += (sin(t) + 0.35 * sin(t * 2.7 + VERTEX.y)) * curva;
	VERTEX.z += cos(t * 0.8 + 1.3) * curva * 0.6;
	VERTEX.y += sin(t * 2.1 + VERTEX.x * 1.7 + VERTEX.z * 1.3) * curva * 0.25;
	p = VERTEX + raiz;
}

void fragment() {
	vec3 c = texture(atlas, UV).rgb;
	float verde = smoothstep(0.02, 0.10, c.g - max(c.r, c.b));
	vec4 t = texture(detalhe, (p.xz + p.y * vec2(0.7, 0.4)) * 0.16) - 0.5;
	vec4 t2 = texture(detalhe, (p.xy + p.z * vec2(0.5, 0.8)) * 1.3) - 0.5;
	c *= 1.0 + verde * (t.b * 0.38 + t2.b * 0.20 - 0.14) + (1.0 - verde) * t2.g * 0.5;
	c.r *= 1.0 + verde * t.r * 0.5;
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
	// luz que atravessa a copa: o lado de baixo não fica preto
	BACKLIGHT = c * verde * 0.35;
}
