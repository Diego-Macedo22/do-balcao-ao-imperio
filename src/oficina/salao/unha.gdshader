shader_type spatial;
// A unha natural (textura do Duet), com a sujeira em cima e um brilho de leve.
uniform sampler2D natural : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D mapa : filter_linear, repeat_disable;
uniform vec4 tom : source_color = vec4(1.0);
uniform float relevo = 0.0;  // emenda do tip ou ondas do material
uniform float emenda = 0.0;
uniform vec4 material : source_color = vec4(1.0, 1.0, 1.0, 0.0);  // cor do alongamento; a = tem
uniform float comprimento = 1.0;
uniform vec3 terra : source_color = vec3(0.42, 0.33, 0.24);

void fragment() {
	vec3 c = texture(natural, UV).rgb * tom.rgb;
	float s = texture(mapa, UV).b;
	// o que foi alongado: da metade pra ponta é outro material
	float z = UV.y * comprimento;
	float novo = smoothstep(0.56, 0.80, z) * material.a;
	c = mix(c, material.rgb, novo * 0.72);
	float degrau = smoothstep(0.030, 0.0, abs(z - 0.60 - 0.06 * (UV.x * 2.0 - 1.0) * (UV.x * 2.0 - 1.0))) * emenda * relevo;
	c = mix(c, vec3(0.74, 0.50, 0.50), degrau * 0.75);
	float ondas = (sin(UV.x * 21.0 + sin(z * 9.0) * 2.0) * sin(z * 17.0 + UV.x * 5.0)) * relevo * material.a * smoothstep(0.30, 0.55, z);
	c *= 1.0 + ondas * 0.13;
	NORMAL = normalize(NORMAL + TANGENT * ondas * 0.30 + BINORMAL * (ondas * 0.22 + degrau * 0.5));
	float suja = smoothstep(0.10, 0.75, s) * 0.66;
	ALBEDO = mix(c, terra, suja);
	float u = UV.x * 2.0 - 1.0;
	float faixa = smoothstep(0.10, 0.03, abs(u + 0.40)) * smoothstep(0.16, 0.30, UV.y) * smoothstep(0.80, 0.60, UV.y);
	EMISSION = vec3(0.16) * faixa * (1.0 - suja);
	ROUGHNESS = mix(0.38, 0.9, suja);
	SPECULAR = 0.45;
}
