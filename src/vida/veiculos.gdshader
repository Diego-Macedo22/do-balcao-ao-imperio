shader_type spatial;
// A frota: uma MultiMesh por modelo. UV.x = parte (1 lataria, 2 farol, 3 lanterna, 4/5 rodas, 6 letreiro),
// UV.y e UV2 = centro da roda (x; y, z). INSTANCE_CUSTOM = (giro da roda, esterço, pintura, luzes).
// luzes (soma): 1 freio, 2 seta esquerda, 4 seta direita, 8 farol aceso.

uniform vec3 pinturas[12] : source_color;
uniform float noite = 0.0;

varying vec3 cor;
varying vec3 luz;
varying float brilho;

// no Compatibility a conta de luz já é feita em sRGB: só os outros renderizadores pedem a cor linear
vec3 linear(vec3 c) {
	return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
}

void vertex() {
	int parte = int(UV.x + 0.5);
	cor = (OUTPUT_IS_SRGB ? COLOR.rgb : linear(COLOR.rgb));
	luz = vec3(0.0);
	brilho = 0.35;
	int l = int(INSTANCE_CUSTOM.w + 0.5);
	bool aceso = (l & 8) != 0;
	if (parte == 1) {
		cor *= pinturas[int(INSTANCE_CUSTOM.z + 0.5) % 12];
		brilho = 0.75;
	} else if (parte == 2) {
		luz = cor * (aceso ? 1.6 : 0.12);
		bool pisca = sin(TIME * 9.0) > 0.0 && ((VERTEX.x < 0.0 && (l & 2) != 0) || (VERTEX.x > 0.0 && (l & 4) != 0));
		if (pisca) luz = vec3(1.6, 0.62, 0.05);
	} else if (parte == 3) {
		luz = cor * ((l & 1) != 0 ? 2.2 : (aceso ? 0.7 : 0.08));
		bool pisca = sin(TIME * 9.0) > 0.0 && ((VERTEX.x < 0.0 && (l & 2) != 0) || (VERTEX.x > 0.0 && (l & 4) != 0));
		if (pisca) luz = vec3(1.6, 0.62, 0.05);
	} else if (parte == 4 || parte == 5) {
		float s = sin(-INSTANCE_CUSTOM.x), c = cos(-INSTANCE_CUSTOM.x);
		vec2 d = VERTEX.yz - UV2;
		VERTEX.yz = UV2 + vec2(d.x * c - d.y * s, d.x * s + d.y * c);
		NORMAL.yz = vec2(NORMAL.y * c - NORMAL.z * s, NORMAL.y * s + NORMAL.z * c);
		if (parte == 4) {  // esterço: positivo = pra esquerda (o +Y do Godot)
			s = sin(INSTANCE_CUSTOM.y); c = cos(INSTANCE_CUSTOM.y);
			d = VERTEX.xz - vec2(UV.y, UV2.y);
			VERTEX.xz = vec2(UV.y, UV2.y) + vec2(d.x * c + d.y * s, -d.x * s + d.y * c);
			NORMAL.xz = vec2(NORMAL.x * c + NORMAL.z * s, -NORMAL.x * s + NORMAL.z * c);
		}
	} else if (parte == 6) {
		luz = cor * (aceso ? 1.1 : 0.15);
	} else if (COLOR.b > COLOR.r * 1.25 && COLOR.r < 0.35) {
		brilho = 0.9;  // vidro
	}
}

void fragment() {
	ALBEDO = cor;
	ROUGHNESS = 1.0 - brilho * 0.8;
	SPECULAR = 0.25 + brilho * 0.35;
	EMISSION = luz + cor * noite * 0.05;
}
