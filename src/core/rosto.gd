class_name Rosto
extends MeshInstance3D
## Rosto trocável dos personagens chibi: um plano preso ao osso da cabeça, com a expressão da Marin
## (assets/ui/expressoes/<nome>.png) por cima de um fundo na cor da pele, que cobre o rosto pintado no modelo.
## A cor da pele e o lugar do rosto saem do próprio modelo (calculados uma vez por personagem).
## Expressões: neutro, falando, feliz, bravo, estrela.

const PASTA := "res://assets/ui/expressoes/%s.png"
## Medidas do rosto da cabeça base dos chibis (Kenney), no espaço da malha: todos compartilham.
const ALTURA_ROSTO := 0.81
const LADO_ROSTO := 0.44

const SHADER := """
shader_type spatial;
render_mode cull_back, depth_draw_opaque;
uniform sampler2D expressao : source_color, filter_linear_mipmap;
uniform vec3 pele : source_color;
void fragment() {
	vec4 t = texture(expressao, UV);
	vec2 d = abs(UV - 0.5) * 2.0;
	float fundo = 1.0 - smoothstep(0.8, 1.0, max(d.x, d.y));  // borda some na pele do modelo
	ALBEDO = mix(pele, t.rgb, t.a);
	ALPHA = max(t.a, fundo);
	ROUGHNESS = 0.9;
}
"""

static var _shader: Shader
static var _texturas: Dictionary = {}
static var _medidas: Dictionary = {}  # caminho da malha -> {centro, lado, pele}

var expressao_atual := ""
var _voltar_para := ""
var _tempo := 0.0


## Põe um rosto no personagem (devolve null se o modelo não tem cabeça/esqueleto, ex.: placeholder).
static func colocar(modelo: Node3D) -> Rosto:
	var esqueletos := modelo.find_children("*", "Skeleton3D", true, false)
	if esqueletos.is_empty():
		return null
	var sk := esqueletos[0] as Skeleton3D
	var osso := sk.find_bone("head")
	var cabeca: MeshInstance3D = null
	for m in modelo.find_children("*", "MeshInstance3D", true, false):
		if str(m.name).begins_with("head"):
			cabeca = m
	if osso == -1 or cabeca == null or texturas_ok() == false:
		return null
	var med := _medir(cabeca)
	if med.is_empty():
		return null
	var preso := BoneAttachment3D.new()
	preso.bone_name = "head"
	sk.add_child(preso)
	var r := Rosto.new()
	r.name = "Rosto"
	var q := QuadMesh.new()
	q.size = Vector2.ONE * float(med["lado"])
	r.mesh = q
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	mat.shader = _shader
	mat.set_shader_parameter("pele", med["pele"])
	r.material_override = mat
	preso.add_child(r)
	# a malha está no espaço de "bind": o bind do osso da cabeça leva o ponto da malha pro espaço do osso
	var bind := Transform3D()
	if cabeca.skin != null:
		for i in cabeca.skin.get_bind_count():
			if cabeca.skin.get_bind_name(i) == "head" or cabeca.skin.get_bind_bone(i) == osso:
				bind = cabeca.skin.get_bind_pose(i)
	r.transform = bind * Transform3D(Basis(), med["centro"])
	r.mostrar("neutro")
	return r


static func texturas_ok() -> bool:
	return ResourceLoader.exists(PASTA % "neutro")


## Troca a expressão. Com `segundos`, volta pra `depois` quando o tempo acaba.
func mostrar(nome: String, segundos := 0.0, depois := "neutro") -> void:
	var tex := _textura(nome)
	if tex == null:
		return
	expressao_atual = nome
	(material_override as ShaderMaterial).set_shader_parameter("expressao", tex)
	_tempo = segundos
	_voltar_para = depois if segundos > 0.0 else ""


func _process(delta: float) -> void:
	if _tempo > 0.0:
		_tempo -= delta
		if _tempo <= 0.0 and _voltar_para != "":
			mostrar(_voltar_para)


static func _textura(nome: String) -> Texture2D:
	if not _texturas.has(nome):
		var c := PASTA % nome
		_texturas[nome] = load(c) if ResourceLoader.exists(c) else null
	return _texturas[nome]


## Onde fica a frente do rosto e de que cor é a pele, olhando os vértices da cabeça.
## O rosto é a parte da frente (maior Z) na altura da boca/olhos, abaixo do cabelo.
static func _medir(cabeca: MeshInstance3D) -> Dictionary:
	var chave := cabeca.mesh.resource_path + str(cabeca.mesh.get_rid())
	if _medidas.has(chave):
		return _medidas[chave]
	var arr := cabeca.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var aabb := cabeca.mesh.get_aabb()
	var y0 := ALTURA_ROSTO - 0.21  # queixo
	var largura := aabb.size.x
	# frente do rosto: o mais à frente no meio da cara, entre o queixo e a testa
	# frente do rosto: o mais à frente na faixa dos olhos e da boca, no meio da cara
	# (óculos escuros ficam acima da faixa; a aba do boné, mais acima ainda)
	var z_frente := -INF
	for i in v.size():
		var p := v[i]
		if absf(p.x) < 0.1 and p.y > ALTURA_ROSTO - 0.07 and p.y < ALTURA_ROSTO + 0.05:
			z_frente = maxf(z_frente, p.z)
	if z_frente == -INF:
		return {}
	# cor da pele: o UV mais usado nas orelhas (as pontas da cabeça dos lados); se der uma cor que não é
	# de pele (orelha coberta por chapéu), tenta o pescoço (a base da cabeça). No rosto não dá: franja e barba.
	var x_max := maxf(absf(aabb.position.x), absf(aabb.end.x))
	var textura: Image = null
	var mat := cabeca.get_active_material(0)
	if mat is BaseMaterial3D and (mat as BaseMaterial3D).albedo_texture != null:
		textura = (mat as BaseMaterial3D).albedo_texture.get_image()
		if textura != null and textura.is_compressed():
			textura.decompress()
	var pele := Color("#F2B48C")
	var regioes := [
		func(p: Vector3) -> bool: return absf(p.x) > x_max * 0.9 and p.y > y0 + 0.05 and p.y < y0 + 0.4,
		func(p: Vector3) -> bool: return p.y < y0 + 0.03 and absf(p.x) < largura * 0.25,
	]
	var uv_pele := Vector2(-1, -1)
	for regiao in regioes:
		var r: Array = _cor_mais_usada(v, uv, regiao, textura)
		if r[0].a > 0.0 and _parece_pele(r[0]):
			pele = r[0]
			uv_pele = r[1]
			break
	var centro := Vector3(0, ALTURA_ROSTO, z_frente + 0.003)
	var lado := LADO_ROSTO
	var med := {"centro": centro, "lado": lado, "pele": pele}
	_medidas[chave] = med
	return med


## [cor, uv] mais usados pelos vértices da região.
static func _cor_mais_usada(v: PackedVector3Array, uv: PackedVector2Array, regiao: Callable, textura: Image) -> Array:
	if textura == null:
		return [Color(0, 0, 0, 0), Vector2(-1, -1)]
	var usos := {}
	for i in v.size():
		if regiao.call(v[i]):
			var k := Vector2(snappedf(uv[i].x, 0.002), snappedf(uv[i].y, 0.002))
			usos[k] = int(usos.get(k, 0)) + 1
	if usos.is_empty():
		return [Color(0, 0, 0, 0), Vector2(-1, -1)]
	var melhor: Vector2 = usos.keys()[0]
	for k in usos:
		if usos[k] > usos[melhor]:
			melhor = k
	return [textura.get_pixel(clampi(int(melhor.x * textura.get_width()), 0, textura.get_width() - 1),
		clampi(int(melhor.y * textura.get_height()), 0, textura.get_height() - 1)), melhor]


## A paleta do Kenney é em colunas com degradê de cima a baixo: a mesma cor muda o V, não o U.
static func _mesma_coluna(a: Vector2, b: Vector2) -> bool:
	return absf(a.x - b.x) < 0.01 and absf(a.y - b.y) < 0.12


## Tons de pele: do bege claro ao marrom escuro (matiz entre vermelho e amarelo, nem cinza nem neon).
static func _parece_pele(c: Color) -> bool:
	return (c.h < 0.14 or c.h > 0.97) and c.s > 0.15 and c.s < 0.85 and c.v > 0.2
