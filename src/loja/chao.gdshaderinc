// O chão da rua pela cor do vértice: asfalto com remendo, mancha de óleo e brita; calçada de placas com junta; grama com touceira.
// A malha da cidade só tem cor lisa; a sombra de contato usa o mesmo chão com a cor escurecida, e sai igual aqui (o escuro é
// passado pra frente como fração). `quanto` 0 = só as cores novas (perfil leve).
const vec3 C_ASFALTO = vec3(0.200, 0.212, 0.250);
const vec3 C_CALCADA = vec3(0.640, 0.570, 0.460);
const vec3 C_GRAMA = vec3(0.305, 0.405, 0.175);

// Pesos asfalto, calçada, grama e o quanto a cor original está escurecida. `s` é a cor em sRGB, como foi pintada.
vec4 que_chao(vec3 s) {
	vec4 r = vec4(0.0, 0.0, 0.0, 1.0);
	float m = max(s.r, max(s.g, s.b));
	if (m < 0.02) return r;
	float br = s.b / max(s.r, 0.001);
	if (s.g > s.r * 1.08) { r.z = 1.0; r.w = s.g / 0.83; }
	else if (br > 1.08) { r.x = 1.0; r.w = s.b / 0.639; }
	else if (br > 0.74 && br < 0.85) { r.y = 1.0; r.w = s.r / 0.918; }
	r.w = clamp(r.w, 0.0, 1.12);
	r.w *= r.w;
	return r;
}

vec3 chao_da_rua(vec3 cor, vec4 q, vec2 p, sampler2D tx, float quanto, float longe, inout float rug) {
	float soma = q.x + q.y + q.z;
	if (soma < 0.01) return cor;
	vec3 nova = C_ASFALTO * q.x + C_CALCADA * q.y + C_GRAMA * q.z;
	if (quanto > 0.5) {
		vec4 a = texture(tx, p * 0.045) - 0.5;
		vec4 b = texture(tx, p * (q.z > 0.5 ? 0.42 : 0.9)) - 0.5;
		if (q.x > 0.5) {
			nova *= 1.0 + a.b * 0.34 + b.r * 0.42;
			nova *= 1.0 - 0.16 * smoothstep(0.16, 0.24, a.r + a.b * 0.5);  // remendo
			rug = 0.86 - a.b * 0.3;
		} else if (q.y > 0.5) {
			vec2 g = p / 1.5;
			vec2 f = abs(fract(g) - 0.5);
			float larg = fwidth(g.x) + fwidth(g.y);
			float junta = smoothstep(0.486 - larg, 0.494, max(f.x, f.y)) * clamp(0.05 / max(larg, 0.02), 0.0, 1.0);
			vec2 c = floor(g);
			float placa = fract(sin(dot(c, vec2(12.9898, 78.233))) * 437.585);
			nova *= (0.95 + 0.10 * placa * (1.0 - smoothstep(30.0, 70.0, longe))) * (1.0 + a.b * 0.34 + b.r * 0.30);
			nova *= 1.0 - 0.34 * junta;
			rug = 0.9;
		} else {
			nova *= 1.0 + a.b * 0.50 + b.b * 0.28 + b.g * 0.30;
			nova.r *= 1.0 + a.r * 0.55;
			rug = 0.95;
		}
	}
	return mix(cor, nova * q.w, soma);
}
