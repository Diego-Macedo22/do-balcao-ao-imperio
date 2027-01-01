shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
// A água da bacia: transparente no raso, com ondinhas, espuma dos jatos e a cor do sal dissolvido.
uniform vec3 cor : source_color = vec3(0.50, 0.83, 0.88);
uniform vec3 sal : source_color = vec3(0.50, 0.83, 0.88);
uniform float dissolvido = 0.0;
uniform float agita = 0.0;
uniform float tempo = 0.0;
varying vec2 p;

void vertex() {
	p = VERTEX.xz;
	VERTEX.y += (sin(p.x * 38.0 + tempo * 5.0) + sin(p.y * 46.0 - tempo * 4.1)) * (0.0007 + 0.0026 * agita);
}

void fragment() {
	float a = sin(p.x * 30.0 + tempo * 1.7 + sin(p.y * 22.0 + tempo) * 1.6);
	float b = sin(p.y * 34.0 - tempo * 1.4 + sin(p.x * 26.0 - tempo * 0.8) * 1.8);
	float malha = smoothstep(0.72, 1.0, abs(a * b));
	float espuma = smoothstep(0.50, 0.95, sin(p.x * 61.0 + tempo * 6.0 + b * 2.0) * sin(p.y * 57.0 - tempo * 7.0 + a * 2.0) + 0.45) * agita;
	float beira = smoothstep(0.78, 1.0, UV.x);
	vec3 c = mix(cor, sal, dissolvido * 0.72);
	ALBEDO = mix(c, vec3(1.0), clamp(malha * 0.35 + espuma * 0.75 + beira * 0.25, 0.0, 1.0));
	ALPHA = clamp(0.44 + 0.16 * dissolvido + malha * 0.16 + espuma * 0.34 + beira * 0.2, 0.0, 0.92);
	EMISSION = vec3(malha * 0.10);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(a * 0.05 + espuma * 0.1, 0.0, b * 0.05, 0.0)).xyz);
}
