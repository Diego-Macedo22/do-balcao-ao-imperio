shader_type spatial;
render_mode specular_disabled;
// Gente e bicho da cidade viva: uma MultiMesh por modelo, sem esqueleto. Quem anima é este shader.
// UV.x = membro (0 tronco, 1/2 pernas que alternam, 3 braço esq., 4 braço dir., 5 cabeça, 6 rabo), UV2 = eixo do membro (y, z).
// INSTANCE_CUSTOM = (fase do passo, força do passo 0..1 (bicho: até 2, no galope), pose + peso, cor). Frente em -Z: ângulo positivo leva o membro pra frente.
// Poses: ver PovoDaCidade.POSE (gente) e BichoDaCidade.POSE (bicho).

uniform bool bicho = false;
uniform bool longe = false;       // boneco de seis caixas: a cor é máscara e a paleta diz a roupa
uniform bool vivo = true;         // false: coisa da praia, que não respira
uniform float abanar = 9.0;       // rapidez do rabo
uniform sampler2D paleta : filter_nearest, repeat_disable;  // longe: 4 cores (pele, blusa, calça, cabelo) x modelo
uniform vec3 pelos[8] : source_color;
uniform float noite = 0.0;

varying vec3 cor;

// no Compatibility a conta de luz já é feita em sRGB: só os outros renderizadores pedem a cor linear
vec3 linear(vec3 c) {
	return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
}

void girar(inout vec3 p, inout vec3 n, vec2 eixo, float a) {
	float s = sin(a), c = cos(a);
	vec2 d = p.yz - eixo;
	p.yz = eixo + vec2(d.x * c - d.y * s, d.x * s + d.y * c);
	n.yz = vec2(n.y * c - n.z * s, n.y * s + n.z * c);
}

void girar_y(inout vec3 p, inout vec3 n, float z0, float a) {
	float s = sin(a), c = cos(a);
	vec2 d = vec2(p.x, p.z - z0);
	p.xz = vec2(d.x * c + d.y * s, z0 - d.x * s + d.y * c);
	n.xz = vec2(n.x * c + n.z * s, -n.x * s + n.z * c);
}

void vertex() {
	int m = int(UV.x + 0.5);
	float fase = INSTANCE_CUSTOM.x, forca = INSTANCE_CUSTOM.y;
	int pose = int(floor(INSTANCE_CUSTOM.z + 0.001));
	float peso = clamp((INSTANCE_CUSTOM.z - float(pose)) * 1.02, 0.0, 1.0);
	float s = sin(fase) * forca;
	float a = 0.0;
	vec3 p = VERTEX, n = NORMAL;
	float onda = TIME + fase;
	if (!bicho) {
		if (m == 1) a = s * 0.68;
		else if (m == 2) a = -s * 0.68;
		else if (m == 3) a = -s * 0.55;
		else if (m == 4) a = s * 0.55;
		else if (m == 5) a = sin(onda * 1.3) * 0.025;
		float alvo = a;
		if (pose == 1) {        // conversando: uma mão fala, a cabeça acompanha
			if (m == 4) alvo = 0.75 + sin(onda * 2.7) * 0.35 * step(0.0, sin(onda * 0.7));
			else if (m == 5) alvo = sin(onda * 2.1) * 0.07;
		} else if (pose == 2 || pose == 7) {  // sentado (7: comendo, a mão vai à boca)
			if (m == 1 || m == 2) alvo = 1.42;
			else if (m == 3) alvo = 0.55;
			else if (m == 4) alvo = pose == 7 ? 0.7 + max(sin(onda * 1.9), 0.0) * 1.2 : 0.55;
		} else if (pose == 3) { // olhando o celular / a vitrine de perto
			if (m == 3 || m == 4) alvo = 1.05;
			else if (m == 5) alvo = -0.22 + sin(onda * 0.9) * 0.03;
		} else if (pose == 4) { // acenando
			if (m == 4) alvo = 2.75 + sin(onda * 9.0) * 0.28;
		} else if (pose == 5) { // deitado (a transformação deita; aqui vão as mãos pra trás da cabeça)
			if (m == 3 || m == 4) alvo = 2.9;
			else if (m == 1) alvo = 0.16;
		} else if (pose == 6) { // braços no alto (vôlei, comemorando)
			if (m == 3 || m == 4) alvo = 2.5 + sin(onda * 7.0 + float(m)) * 0.2;
		} else if (pose == 9) { // reclinado na espreguiçadeira
			if (m == 1 || m == 2) alvo = 0.93;
			else if (m == 3) alvo = 2.9;
			else if (m == 4) alvo = 0.35;
		} else if (pose == 8) { // dançando
			if (m == 3 || m == 4) alvo = 1.9 + sin(onda * 6.0 + float(m) * 3.14) * 0.7;
			else if (m == 1 || m == 2) alvo = sin(onda * 6.0 + float(m) * 3.14) * 0.22;
		}
		a = mix(a, alvo, peso);
		if (m > 0) girar(p, n, UV2, a);
		p.y += abs(cos(fase)) * forca * 0.035;
		if (pose == 8) p.y += abs(sin(onda * 6.0)) * 0.05 * peso;
	} else {
		// forca 0..1 = passo e trote, 1..2 = galope. fase cheia = uma passada.
		float galope = clamp(forca - 1.0, 0.0, 1.0);
		forca = min(forca, 1.0);
		float quieto = 1.0 - forca;
		bool cao = abanar > 5.0;
		bool frente = UV2.y < 0.0;  // perna da frente (o eixo está do lado do focinho)
		bool perna = m == 1 || m == 2;
		float ergue = 0.0, olha = 0.0, tomba = 0.0;
		if (perna) {
			// trote: diagonais alternadas. Galope: as da frente juntas, as de trás do outro lado do compasso
			float trote = fase + (m == 2 ? PI : 0.0);
			float salto = fase + (frente ? 0.0 : 2.7) + (m == 2 ? 0.5 : 0.0);
			a = mix(sin(trote) * 0.62, sin(salto) * 0.95, galope) * forca;
			ergue = mix(max(cos(trote), 0.0), max(cos(salto), 0.0) * 1.3, galope) * forca;  // a pata sai do chão quando vai pra frente
		}
		float corpo = sin(fase + 0.6) * 0.15 * galope, desce = 0.0, alvo = a, arfa = cao ? 0.016 : 0.012;
		float rabo = cao ? mix(0.34, 0.12, galope) * forca + 0.5 * quieto : mix(0.16, 0.3, quieto);
		float rabo_alvo = rabo, corpo_alvo = corpo, olha_alvo = 0.0;
		float espia = sin(onda * 0.37) * sin(onda * 0.23 + 1.7);  // olha em volta quando não tem nada pra fazer
		if (m == 5) {
			a = sin(fase * 2.0) * forca * 0.05 + sin(onda * 1.1) * 0.03 - corpo * 0.8;  // a cabeça fica firme no galope
			olha = espia * 0.7 * quieto;
			alvo = a;
		}
		if (pose == 2 || pose == 4) {   // sentado; 4: sentado se lambendo (gato) ou dando a pata (cachorro)
			corpo_alvo = 0.62; desce = 0.075;
			if (perna && frente) alvo = -0.62 + ((pose == 4 && m == 1) ? 1.7 + sin(onda * 5.0) * 0.25 : 0.0);
			else if (perna) alvo = 0.75;
			else if (m == 5) {
				alvo = -0.52 + (pose == 4 ? sin(onda * 5.0) * 0.10 : sin(onda * 0.8) * 0.06);
				olha_alvo = pose == 4 ? (cao ? 0.0 : 0.22) : espia * 0.85;
				if (cao && pose == 2) tomba = pow(max(sin(onda * 0.31), 0.0), 10.0) * 0.34;  // a cabecinha de lado
			}
			rabo_alvo = cao ? (pose == 4 ? 0.75 : 0.4) : 0.34;
		} else if (pose == 3) {         // deitado
			desce = 0.11;
			arfa *= 1.9;
			if (perna) alvo = frente ? 1.45 : 1.25;
			else if (m == 5) {
				alvo = -0.12 + sin(onda * 0.7) * 0.05;
				olha_alvo = espia * 0.35;
			}
			rabo_alvo = cao ? 0.12 : 0.2;
		} else if (pose == 1) {         // cheirando o chão: o focinho varre de um lado pro outro
			if (m == 5) {
				alvo = -0.75 + sin(onda * 6.0) * 0.06;
				olha_alvo = sin(onda * 1.7) * 0.4;
			}
			rabo_alvo = 0.3;
		} else if (pose == 5) {         // convite pra brincar: peito no chão, traseiro no alto
			corpo_alvo = -0.38 + sin(onda * 7.0) * 0.03;
			if (perna && frente) alvo = 1.35;
			else if (perna) alvo = 0.38;
			else if (m == 5) alvo = 0.45;
			rabo_alvo = 0.85;
		} else if (m == 5) olha_alvo = olha;
		a = mix(a, alvo, peso);
		corpo = mix(corpo, corpo_alvo, peso);
		olha = mix(olha, olha_alvo, peso);
		if (m == 6) {
			// o rabo é uma onda: a ponta chega depois da base
			float longe_da_base = length(p.yz - UV2);
			float r = sin(onda * abanar - longe_da_base * (cao ? 5.0 : 9.0)) * mix(rabo, rabo_alvo, peso);
			girar_y(p, n, UV2.y, r);
		} else if (m == 5) {
			if (!cao) {  // de vez em quando uma orelha do gato dá uma tremidinha
				float lado = step(0.0, p.x * sin(floor(onda * 0.5) * 2.1));
				p.z += smoothstep(0.46, 0.55, p.y) * lado * pow(max(sin(onda * 3.14159), 0.0), 24.0) * sin(onda * 40.0) * 0.02;
			}
			float c = cos(tomba * peso), s2 = sin(tomba * peso);
			vec2 q = p.xy - vec2(0.0, UV2.x);
			p.xy = vec2(0.0, UV2.x) + vec2(q.x * c - q.y * s2, q.x * s2 + q.y * c);
			n.xy = vec2(n.x * c - n.y * s2, n.x * s2 + n.y * c);
			girar_y(p, n, UV2.y, olha);
			girar(p, n, UV2, a);
		} else if (perna) {
			float pata = clamp((UV2.x - VERTEX.y) / UV2.x, 0.0, 1.0);
			girar(p, n, UV2, a);
			ergue *= 1.0 - peso;
			p.y += ergue * pata * UV2.x * 0.32;
			p.z += ergue * pata * pata * UV2.x * 0.22;  // dobra pra trás
		} else if (vivo) {
			float sopro = sin(onda * (cao ? 3.1 : 2.1)) * arfa * (quieto + 0.3);
			p.x *= 1.0 + sopro;
			p.y += sopro * 0.5 * (p.y - 0.15);
		}
		if (vivo) {
			p.z *= 1.0 + sin(fase) * 0.06 * galope;  // estica no salto, encolhe na pisada
			float alto = smoothstep(0.0, 0.18, p.y) * forca * (1.0 - galope);
			p.x += sin(fase) * (0.007 + p.z * 0.07) * alto;  // o quadril vai com a perna
		}
		girar(p, n, vec2(0.12, corpo_alvo < 0.0 && pose == 5 ? 0.12 : 0.14 * peso), corpo);
		p.y += abs(cos(fase)) * forca * (1.0 - galope) * 0.012 + (0.5 + 0.5 * sin(fase - 0.4)) * galope * 0.05 - desce * peso;
	}
	VERTEX = p;
	NORMAL = n;
	if (longe) {
		float linha = (INSTANCE_CUSTOM.w + 0.5) / float(textureSize(paleta, 0).y);
		float col = COLOR.r > 0.5 ? 0.125 : (COLOR.g > 0.5 ? 0.375 : (COLOR.b > 0.5 ? 0.625 : 0.875));
		cor = (OUTPUT_IS_SRGB ? textureLod(paleta, vec2(col, linha), 0.0).rgb : linear(textureLod(paleta, vec2(col, linha), 0.0).rgb));
	} else {
		cor = (OUTPUT_IS_SRGB ? COLOR.rgb : linear(COLOR.rgb));
		if (bicho) cor *= mix(vec3(1.0), pelos[int(INSTANCE_CUSTOM.w + 0.5) % 8], UV.y);
	}
}

void fragment() {
	ALBEDO = cor;
	ROUGHNESS = 0.9;
	EMISSION = cor * noite * 0.05;  // de noite ninguém vira silhueta preta
}
