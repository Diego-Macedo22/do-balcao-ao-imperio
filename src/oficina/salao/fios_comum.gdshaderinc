// O que o couro (cabelo_base) e as mechas (fios) têm em comum: a grade do CabeloVivo em textura e o balanço.
uniform sampler2D grade : filter_nearest, repeat_disable; // xyz = ponto, a = textura; na última linha, por coluna: fim, vento
uniform vec3 balanco = vec3(0.0); // pra onde o que está solto foi jogado (a cadeira girou)
uniform float vivo = 0.0; // 1 = respira e balança sozinho

const int COLUNAS = 64;
const int LINHAS = 21;

vec4 da_grade(int c, int j) {
	return texelFetch(grade, ivec2((c + COLUNAS * 2) % COLUNAS, j), 0);
}

vec4 da_coluna(float u) {
	float f = floor(u);
	return mix(da_grade(int(f), LINHAS), da_grade(int(f) + 1, LINHAS), u - f);
}

vec3 balancar(vec3 p, float vento, float fase) {
	float solto = clamp((0.34 - p.y) / 0.62, 0.0, 1.0);
	float k = solto * sqrt(solto);
	p += balanco * k;
	p.x += vivo * sin(TIME * 1.7 + fase * 0.6 + p.y * 3.0) * 0.006 * k;
	p.z += vivo * cos(TIME * 1.3 + fase) * 0.005 * k;
	if (vento > 0.0) {
		vec2 lado = normalize(vec2(p.z, -p.x) + vec2(0.0001));
		float q = vento * (0.006 + 0.055 * solto);
		p.xz += lado * q * sin(TIME * 21.0 + fase * 2.0 - p.y * 14.0) + normalize(p.xz + vec2(0.0001)) * q * 0.9;
	}
	return p;
}

vec3 linear(vec3 c) {
	// no gl_compatibility a conta já é feita em sRGB
	if (OUTPUT_IS_SRGB) return c;
	return mix(pow((c + vec3(0.055)) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}
