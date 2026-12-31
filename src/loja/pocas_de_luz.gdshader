shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// claro redondo de lâmpada: some macio do meio pra borda. Cor e força vêm do PocasDeLuz; o alcance do halo, da instância.

uniform vec3 cor : source_color = vec3(1.0, 0.82, 0.55);
uniform float forca = 1.0;
varying flat float peso;

void vertex() {
	peso = INSTANCE_CUSTOM.x;
	if (INSTANCE_CUSTOM.y > 0.5) {
		// halo da lâmpada: sempre de frente pra câmera
		vec3 meio = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float tam = length(MODEL_MATRIX[0].xyz);
		POSITION = PROJECTION_MATRIX * vec4(meio + vec3(VERTEX.x, VERTEX.z, 0.0) * tam + vec3(0.0, 0.0, 0.12), 1.0);
	} else {
		POSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 0.9955, 1.0);  // por cima do piso e da sombra de contato, sem piscar
	}
}

void fragment() {
	float d = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = cor * forca * peso * d * d * (3.0 - 2.0 * d);
}
