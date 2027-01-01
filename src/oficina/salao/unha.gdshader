shader_type spatial;
// A unha natural (textura do Duet), com a sujeira em cima e um brilho de leve.
uniform sampler2D natural : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D mapa : filter_linear, repeat_disable;
uniform vec4 tom : source_color = vec4(1.0);
uniform vec3 terra : source_color = vec3(0.42, 0.33, 0.24);

void fragment() {
	vec3 c = texture(natural, UV).rgb * tom.rgb;
	float s = texture(mapa, UV).b;
	float suja = smoothstep(0.10, 0.75, s) * 0.66;
	ALBEDO = mix(c, terra, suja);
	float u = UV.x * 2.0 - 1.0;
	float faixa = smoothstep(0.10, 0.03, abs(u + 0.40)) * smoothstep(0.16, 0.30, UV.y) * smoothstep(0.80, 0.60, UV.y);
	EMISSION = vec3(0.16) * faixa * (1.0 - suja);
	ROUGHNESS = mix(0.38, 0.9, suja);
	SPECULAR = 0.45;
}
