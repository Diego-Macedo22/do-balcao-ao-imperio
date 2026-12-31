shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Uma girândola inteira num desenho só: cada faísca sabe pra onde vai (INSTANCE_CUSTOM) e o relógio `t` leva todas.
uniform float t = 0.0;
uniform float dura = 2.4;
uniform float raio = 30.0;
uniform float lado = 1.0;
uniform vec3 cor : source_color = vec3(1.0, 0.8, 0.4);
uniform vec3 cor2 : source_color = vec3(1.0);
uniform float desenho = 0.0; // 1 = letra ou figura: abre e fica parada, legível
varying float vida;
varying vec3 tinta;

varying float risco;

vec3 onde(vec3 d, float k) {
	float abre = 1.0 - pow(1.0 - min(k * mix(1.0, 2.2, desenho), 1.0), 4.0);
	vec3 p = d * raio * abre;
	p.y -= raio * mix(0.32, 0.04, desenho) * k * k;
	return p;
}

void vertex() {
	vec3 d = INSTANCE_CUSTOM.xyz * 2.0 - 1.0;
	float sorte = INSTANCE_CUSTOM.w;
	float k = clamp(t / dura, 0.0, 1.0);
	vida = pow(1.0 - k, mix(1.1, 0.6, desenho)) * (1.0 - step(1.0, k));
	vida *= mix(1.0, 0.45 + 0.55 * step(0.45, fract(sorte * 7.0 + t * 9.0)), smoothstep(0.35, 0.8, k)); // pisca antes de sumir
	tinta = mix(cor, cor2, step(0.62, sorte));
	mat4 mv = VIEW_MATRIX * MODEL_MATRIX;
	vec4 c = mv * vec4(onde(d, k), 1.0);
	vec4 atras = mv * vec4(onde(d, max(k - mix(0.10, 0.03, desenho) * mix(0.6, 1.3, sorte), 0.0)), 1.0); // o rastro: por onde ela passou agora há pouco
	float s = lado * mix(0.6, 1.2, sorte) * (0.5 + 0.5 * vida) * step(0.0001, vida);
	vec2 eixo = c.xy - atras.xy;
	float comp = length(eixo);
	eixo = comp > 0.01 ? eixo / comp : vec2(0.0, 1.0);
	vec2 lateral = vec2(-eixo.y, eixo.x);
	risco = comp / max(comp + s, 0.001);
	vec4 q = VERTEX.y > 0.0 ? c : atras;
	q.xy += (lateral * VERTEX.x + eixo * VERTEX.y) * s;
	POSITION = PROJECTION_MATRIX * q;
}

void fragment() {
	// UV.y = 0 na cabeça e 1 no fim do rastro
	float cabeca = (1.0 - risco) * 0.5;
	float y = UV.y < cabeca ? 1.0 - UV.y / max(cabeca, 0.001) : (UV.y - cabeca) / max(1.0 - cabeca, 0.001);
	float x = abs(UV.x - 0.5) * 2.0;
	float r = length(vec2(x, UV.y < cabeca * 2.0 ? (UV.y - cabeca) / max(cabeca, 0.001) : 0.0));
	float bola = smoothstep(1.0, 0.0, r) * step(UV.y, cabeca * 2.0 + 0.001);
	float fio = smoothstep(0.8, 0.0, x) * pow(max(1.0 - y, 0.0), 1.6) * risco;
	ALBEDO = tinta * 1.25 + vec3(1.0) * pow(bola, 5.0) * 0.6;
	ALPHA = clamp(bola * 0.9 + fio * 0.75, 0.0, 1.0) * vida;
}
