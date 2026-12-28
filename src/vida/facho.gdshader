shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// O claro do farol no asfalto: dois fachos que abrem e somem com a distância.
uniform vec3 cor : source_color = vec3(1.0, 0.92, 0.72);
uniform float noite = 0.0;

void fragment() {
	float longe = 1.0 - UV.y;            // 0 no para-choque, 1 lá na frente
	float abre = mix(0.16, 0.34, longe);
	float lado = min(abs(UV.x - 0.32), abs(UV.x - 0.68));
	float f = smoothstep(abre, 0.0, lado) * smoothstep(1.0, 0.25, longe) * smoothstep(0.0, 0.08, longe);
	ALBEDO = cor * f * 0.42 * noite;
}
