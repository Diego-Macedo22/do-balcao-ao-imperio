shader_type spatial;
render_mode cull_disabled;
// O mar: raso claro onde dá pra ver a areia, fundo azul lá longe, ondas que andam pra praia e quebram em espuma, e o céu
// refletido de raspão. `riqueza`: 0 baixa (só a cor e a espuma, sem textura), 1 média, 2 alta, 3 máxima (malha que sobe e desce).
uniform sampler2D ruido : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float riqueza = 2.0;
uniform float beira = -95.4;
uniform vec3 ceu : source_color = vec3(0.75, 0.87, 0.93); // a cor do céu perto do horizonte agora (Praia.hora)
uniform float dia = 1.0;
varying vec2 p;
varying float alto;

void vertex() {
	p = VERTEX.xz;
	alto = 0.0;
	if (riqueza > 1.5) {
		float d = beira - p.y;
		float a = smoothstep(3.0, 40.0, d);
		alto = (sin(p.y * 0.20 - TIME * 0.9 + p.x * 0.02) * 0.6 + sin(p.y * 0.11 - TIME * 0.6 - p.x * 0.035) * 0.4) * a;
		VERTEX.y += alto * 0.22;
	}
}

void fragment() {
	float d = beira - p.y;
	vec3 c = mix(vec3(0.17, 0.62, 0.56), vec3(0.045, 0.37, 0.50), smoothstep(1.0, 24.0, d));
	c = mix(c, vec3(0.018, 0.155, 0.36), smoothstep(18.0, 110.0, d));
	float longe = -VERTEX.z;
	float n = 0.5;
	float renda = 0.5;
	vec3 normal = vec3(0.0, 1.0, 0.0);
	if (riqueza > 0.5) {
		vec4 a = texture(ruido, p * vec2(0.021, 0.034) + TIME * vec2(0.004, 0.011));
		vec4 b = texture(ruido, p * vec2(0.075, 0.105) + TIME * vec2(-0.012, 0.017));
		n = a.b;
		renda = b.a;
		c *= 0.86 + 0.28 * a.b;
		c *= 0.94 + 0.13 * b.g; // as marolas
		float forca = (riqueza > 1.5 ? 0.34 : 0.2) / (1.0 + longe * 0.02);
		normal = normalize(vec3((b.b - 0.5) * forca, 1.0, (b.g - 0.5) * forca + (a.g - 0.5) * forca));
		if (riqueza > 2.5) { // a luz dançando no fundo do raso
			float k = texture(ruido, p * 0.13 + vec2(TIME * 0.018, -TIME * 0.013)).a * texture(ruido, p * 0.17 - vec2(TIME * 0.014, TIME * 0.01)).a;
			c += vec3(0.30, 0.42, 0.34) * k * (1.0 - smoothstep(2.0, 20.0, d));
		}
	}
	c *= 1.0 + alto * 0.10;
	c = mix(vec3(0.50, 0.42, 0.25), c, smoothstep(-2.0, 5.5, d)); // no rasinho aparece a areia
	// cristas andando pra areia: de longe um brilho, perto da beira quebram
	float fase = d * 0.34 + TIME * 0.62 + (n - 0.5) * 5.0 + sin(p.x * 0.03) * 1.2;
	float crista = smoothstep(0.80, 0.99, sin(fase));
	float quebra = crista * (1.0 - smoothstep(10.0, 46.0, d)) * smoothstep(0.0, 2.5, d);
	c = mix(c, vec3(0.90, 0.95, 0.95), clamp(quebra * (0.35 + renda * 0.9), 0.0, 0.92));
	float fino = (1.0 - smoothstep(0.0, 3.2, d)) * (0.35 + renda * 0.5);
	c = mix(c, vec3(0.90, 0.95, 0.95), clamp(fino, 0.0, 0.8));
	float raspao = pow(1.0 - clamp(dot(VIEW, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), 0.0, 1.0), 4.0);
	c *= mix(0.42, 1.0, dia); // de noite a água escurece mais que a areia
	c = mix(c, ceu * mix(0.55, 1.0, dia), raspao * 0.55);
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = mix(0.16, 0.6, clamp(quebra + fino, 0.0, 1.0));
	SPECULAR = 0.6;
}
