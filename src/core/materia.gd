class_name Materia
## A biblioteca de materiais: diz de que é feita cada parte de um modelo e entrega o material que sabe desenhar isso.
## As cores lisas de todos os modelos continuam dividindo UM material (um desenho por peça); o que muda de parte pra parte
## (matéria, sentido do veio, brilho e metal) vai escrito no UV do vértice, que as cores lisas não usavam:
##   UV.x = matéria + 0,05 + aspereza × 0,9      UV.y = sentido do veio (0 x, 1 y, 2 z) + metal × 0,9
## UV zerado = tinta fosca (aspereza 0,72), como era antes. O desenho fica em materia.gdshaderinc.

enum {TINTA, MADEIRA, METAL, TECIDO, PEDRA, FOLHA, LISA, PALHA, DESENHADA}

const DETALHE := "res://assets/texturas/materiais/detalhe.png"
const PALETA := """
shader_type spatial;
#define NIVEL %d
#include "res://src/core/materia.gdshaderinc"
varying flat vec4 parte;  // matéria, eixo, aspereza, metal
varying vec3 onde;
varying vec3 face;

void vertex() {
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92), lessThan(COLOR.rgb, vec3(0.04045)));
	}
	float r = fract(UV.x);
	parte = vec4(floor(UV.x), floor(UV.y), r < 0.01 ? 0.72 : (r - 0.05) / 0.9, fract(UV.y) / 0.9);
	onde = VERTEX + vec3(0.377, 0.0, 0.619) * float(INSTANCE_ID);  // módulos repetidos não repetem a mancha
	face = NORMAL;
}

void fragment() {
	vec3 cor = COLOR.rgb;
	float rug = parte.z;
	float metal = parte.w;
	float h = materia(int(parte.x), onde, face, int(parte.y), 0.0, abs(dot(NORMAL, VIEW)), cor, rug, metal);
#if NIVEL >= 2
	float perto = 1.0 - smoothstep(3.5, 9.0, -VERTEX.z);
	if (perto > 0.0) NORMAL = com_relevo(NORMAL, VERTEX, h * perto);
#endif
	ALBEDO = cor;
	ROUGHNESS = rug;
	METALLIC = metal * 0.7;  // por dentro da loja só há o céu pra refletir: metal puro ficava preto
	SPECULAR = 0.5;
}
"""

## Pedaços de nome (material ou nó do .glb) -> matéria. O primeiro que bater vale.
const NOMES := [
	[PALHA, ["palha", "sape", "sapê", "vime", "corda", "rattan", "cesto"]],
	[MADEIRA, ["madeira", "tabua", "tábua", "carvalho", "nogueira", "pinus", "mdf", "tronco", "ripa", "deck", "caibro", "wood", "caixote"]],
	[METAL, ["metal", "inox", "crom", "latao", "latão", "ferro", "aço", "aco_", "alumin", "prata", "dourad", "ouro", "zinco", "cobre", "torneira", "ralo", "cuba", "grade", "arame", "parafuso"]],
	[TECIDO, ["tecido", "pano", "lona", "toalha", "tapete", "estof", "almofad", "cortina", "feltro", "veludo", "couro", "toldo", "assento", "encosto", "colch"]],
	[FOLHA, ["folha", "planta", "grama", "copa", "arbusto", "moita", "palmeira", "cacto"]],
	[PEDRA, ["pedra", "concreto", "cimento", "ceram", "cerâm", "tijolo", "gesso", "azulejo", "terra", "barro", "telha", "porcelana", "vaso", "rocha", "granito", "marmore", "mármore", "calcada", "reboco"]],
	[LISA, ["papel", "tela", "visor", "led", "luz", "lampada", "lâmpada", "pele", "letra", "etiqueta", "rotulo", "olho", "pao", "pão", "carne", "queijo", "doce", "massa", "farol", "neon"]],
]
## Pastas em que nada é madeira nem pedra (comida, gente, bicho): só metal e vasilha aparecem.
const SO_LISAS := ["/produtos/", "/pizzaria/", "/padaria/", "/personagens/", "/personagem", "/bar/", "/mundo/"]

## Modelo que já diz de que é cada parte: material chamado `<id>_mt<matéria>`. Vale em qualquer pasta e nunca vai pela cor.
const DITAS := {"mttinta": TINTA, "mtmadeira": MADEIRA, "mtverniz": MADEIRA, "mtmetal": METAL, "mtesmaltado": TINTA, "mttecido": TECIDO,
	"mtpedra": PEDRA, "mtpalha": PALHA, "mtcouro": TINTA, "mtborracha": LISA, "mttela": LISA, "mtpapelao": LISA}

static var _mat: ShaderMaterial
static var _shaders := {}  # nível -> Shader
static var _nivel := -1


static func nivel() -> int:
	return int(Graficos.perfil().get("materia", 1))


## O material das cores lisas de tudo que é modelo.
static func paleta() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.resource_name = "paleta"
		_mat.set_shader_parameter("detalhe", load(DETALHE))
		_vestir(nivel())
	return _mat


## O perfil gráfico mudou.
static func ajustar() -> void:
	var n := nivel()
	if _mat != null and n != _nivel:
		_vestir(n)
	MalhaLeve.ajustar(n)
	Casca.ajustar(n)


static func _vestir(n: int) -> void:
	_nivel = n
	if not _shaders.has(n):
		var sh := Shader.new()
		sh.code = PALETA % n
		_shaders[n] = sh
	_mat.shader = _shaders[n]


static func e_paleta(m: Material) -> bool:
	return m != null and m == _mat


## De que é feito: pelo nome do material, pelo caminho do modelo e, na falta de nome que diga, pela cor e pelo metal dele.
static func de(nome: String, caminho: String, cor: Color, aspereza: float, metal: float) -> int:
	var n := nome.to_lower()
	var dita := n.find("_mt")
	if dita >= 0:
		var m: int = DITAS.get(n.substr(dita + 1).get_slice(" ", 0), -1)
		if m >= 0:
			return m
	var comida := SO_LISAS.any(func(p: String) -> bool: return caminho.contains(p))
	if metal >= 0.25:  # pintura metálica de carro e moto é tinta: escovado é só o metal nu (cinza) e o latão
		return TINTA if cor.s > 0.35 and not (cor.h > 0.06 and cor.h < 0.17) else METAL
	if comida:
		return METAL if NOMES[2][1].any(func(t: String) -> bool: return n.contains(t)) else LISA
	for par: Array in NOMES:
		for t: String in par[1]:
			if n.contains(t):
				return par[0]
	return pela_cor(cor, caminho) if aspereza >= 0.35 else TINTA


## Marrom de móvel é madeira, verde de planta é folha.
static func pela_cor(cor: Color, caminho: String) -> int:
	if cor.h > 0.035 and cor.h < 0.125 and cor.s > 0.30 and cor.s < 0.80 and cor.v > 0.20 and cor.v < 0.86:
		return MADEIRA
	if cor.h > 0.2 and cor.h < 0.42 and cor.s > 0.35 and (caminho.contains("arvore") or caminho.contains("planta") or caminho.contains("vaso") or caminho.contains("jardim") or caminho.contains("floreira")):
		return FOLHA
	return TINTA


## O par que vai no UV de cada vértice da parte.
static func marca(materia: int, eixo: int, aspereza: float, metal: float) -> Vector2:
	return Vector2(materia + 0.05 + clampf(aspereza, 0.0, 1.0) * 0.9, eixo + clampf(metal, 0.0, 1.0) * 0.9)


## O lado mais comprido da peça: pra onde o veio corre.
static func eixo_de(verts: PackedVector3Array) -> int:
	if verts.is_empty():
		return 0
	var a := verts[0]
	var b := verts[0]
	for i in range(0, verts.size(), maxi(1, verts.size() / 200)):
		a = a.min(verts[i])
		b = b.max(verts[i])
	return (b - a).max_axis_index()


# --- Vidro -----------------------------------------------------------------------------------

const VIDRO := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_schlick_ggx;
uniform vec4 cor : source_color = vec4(0.75, 0.91, 0.96, 1.0);
varying vec3 onde;

void vertex() {
	onde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float borda = 1.0 - abs(dot(NORMAL, VIEW));
	borda = borda * borda * borda;
	// duas faixas de reflexo na diagonal, que escorregam quando se anda: é o que faz o olho ler "vidro"
	vec3 olho = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float d = (onde.x + onde.z) * 0.8 + onde.y * 0.55 - (olho.x + olho.z) * 0.35;
	float faixa = fract(d * 0.42);
	float brilho = smoothstep(0.50, 0.54, faixa) * (1.0 - smoothstep(0.66, 0.70, faixa)) + 0.6 * smoothstep(0.74, 0.76, faixa) * (1.0 - smoothstep(0.79, 0.81, faixa));
	ALBEDO = mix(cor.rgb, vec3(1.0), 0.25 + borda * 0.5);
	ROUGHNESS = 0.06;
	SPECULAR = 0.8;
	ALPHA = clamp(0.16 + borda * 0.5 + brilho * 0.10, 0.0, 0.8);
}
"""

static var _sh_vidro: Shader


static func vidro(cor: Color) -> ShaderMaterial:
	if _sh_vidro == null:
		_sh_vidro = Shader.new()
		_sh_vidro.code = VIDRO
	var m := ShaderMaterial.new()
	m.shader = _sh_vidro
	m.set_shader_parameter("cor", Color(cor, 1.0))
	return m
