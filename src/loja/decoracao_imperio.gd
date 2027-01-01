class_name DecoracaoImperio
extends ObjetoLoja
## Decoração dos níveis altos, desenhada em código: a fonte de salão (nível 11), com a água correndo, e a estátua de
## ouro de quem joga (nível 15), com o corpo do próprio personagem.

const OURO := Color("#F2C04A")
const MARMORE := Color("#F4EDE2")
const PEDRA := Color("#CFC4B4")
const AGUA := Color("#7CC7E0")

static var _ouro_shader: Shader
var _jatos: Array = []  # [MeshInstance3D, fase]
var _tempo := 0.0


static func eh_daqui(id: String) -> bool:
	return id in ["fonte_salao", "estatua_ouro"]


func montar(p_loja: Node, _categoria: String, id: String, p_tamanho: Vector3, _opcoes: Dictionary = {}, _interagivel: bool = true) -> ObjetoLoja:
	loja = p_loja
	tamanho = p_tamanho
	name = id.capitalize().replace(" ", "")
	collision_layer = 1
	collision_mask = 0
	var forma := CollisionShape3D.new()
	if id == "fonte_salao":
		var c := CylinderShape3D.new()
		c.radius = p_tamanho.x / 2.0
		c.height = p_tamanho.y
		forma.shape = c
	else:
		var b := BoxShape3D.new()
		b.size = p_tamanho
		forma.shape = b
	forma.position.y = p_tamanho.y / 2.0
	add_child(forma)
	var sombra := SombraContato.da_peca(p_tamanho, {})
	if sombra != null:
		add_child(sombra)
	visual = desenho(id)
	add_child(visual)
	for g in visual.find_children("Gota*", "MeshInstance3D", true, false):
		_jatos.append([g, float(_jatos.size()) * 0.7])
	set_process(not _jatos.is_empty())
	return self


func _process(delta: float) -> void:
	_tempo += delta
	if Acesso.calma or not visual.is_visible_in_tree():
		return
	for j in _jatos:  # as gotas caem do prato de cima pro de baixo
		var t := fposmod(_tempo * 0.9 + float(j[1]), 1.0)
		var g := j[0] as MeshInstance3D
		var a: float = g.get_meta("angulo")
		g.position = Vector3(cos(a), 0, sin(a)) * lerpf(0.24, 0.42, t) + Vector3.UP * (1.02 + 0.1 * t - 0.72 * t * t)


## Só o desenho (a loja e a foto do computador usam o mesmo).
static func desenho(id: String) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Visual"
	if id == "fonte_salao":
		_fonte(raiz)
	else:
		_estatua(raiz)
	return raiz


static func _mat(cor: Color, brilho := 0.75) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = brilho
	return m


static func _disco(pai: Node3D, baixo: float, cima: float, alto: float, y: float, mat: Material, lados := 20) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = baixo
	c.top_radius = cima
	c.height = alto
	c.radial_segments = lados
	c.rings = 1
	return _malha(pai, c, Vector3(0, y + alto / 2.0, 0), mat)


static func _malha(pai: Node3D, malha: Mesh, onde: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = onde
	pai.add_child(mi)
	return mi


static func _fonte(raiz: Node3D) -> void:
	var pedra := _mat(MARMORE)
	var ouro := _mat(OURO, 0.35)
	var agua := _mat(AGUA, 0.15)
	_disco(raiz, 0.68, 0.7, 0.12, 0.0, _mat(PEDRA))
	_disco(raiz, 0.6, 0.66, 0.3, 0.12, pedra)
	_disco(raiz, 0.67, 0.67, 0.04, 0.4, ouro)
	_disco(raiz, 0.6, 0.6, 0.02, 0.43, agua)
	_disco(raiz, 0.13, 0.09, 0.5, 0.42, pedra, 12)
	_disco(raiz, 0.1, 0.32, 0.14, 0.88, pedra)
	_disco(raiz, 0.28, 0.28, 0.02, 1.015, agua)
	_disco(raiz, 0.05, 0.035, 0.16, 1.02, ouro, 10)
	var bola := SphereMesh.new()
	bola.radius = 0.08
	bola.height = 0.16
	bola.radial_segments = 12
	bola.rings = 6
	_malha(raiz, bola, Vector3(0, 1.24, 0), ouro)
	var gota := SphereMesh.new()
	gota.radius = 0.028
	gota.height = 0.075
	gota.radial_segments = 6
	gota.rings = 3
	for i in 16:
		var a := TAU * i / 16.0
		var g := _malha(raiz, gota, Vector3(cos(a) * 0.34, 0.86, sin(a) * 0.34), agua)
		g.name = "Gota%d" % i
		g.set_meta("angulo", a)


## O material do boneco banhado a ouro: o claro e o escuro da pintura dele viram claro e escuro do ouro (rosto, avental
## e cabelo continuam dando pra ler). Metal de verdade, sem reflexo, ficaria preto no celular.
static func _dourado(m: Material) -> ShaderMaterial:
	var d := ShaderMaterial.new()
	d.shader = _shader()
	var base := m as BaseMaterial3D
	if base != null:
		d.set_shader_parameter("tinta", base.albedo_color)
		if base.albedo_texture != null:
			d.set_shader_parameter("pintura", base.albedo_texture)
	return d


static func _shader() -> Shader:
	if _ouro_shader == null:
		_ouro_shader = Shader.new()
		_ouro_shader.code = """shader_type spatial;
uniform sampler2D pintura : source_color, hint_default_white;
uniform vec4 tinta : source_color = vec4(1.0);
void fragment() {
	float l = dot(texture(pintura, UV).rgb * tinta.rgb, vec3(0.3, 0.59, 0.11));
	vec3 escuro = vec3(0.24, 0.1, 0.012);
	vec3 claro = vec3(0.92, 0.55, 0.09);
	ALBEDO = mix(escuro, claro, smoothstep(0.05, 1.05, sqrt(l)));
	ROUGHNESS = 0.3;
	SPECULAR = 0.75;
	RIM = 0.35;
	RIM_TINT = 0.8;
}
"""
	return _ouro_shader


static func _estatua(raiz: Node3D) -> void:
	var ouro := _mat(OURO, 0.35)
	var caixa := BoxMesh.new()
	for d: Array in [[Vector3(0.86, 0.12, 0.86), 0.06, _mat(PEDRA)], [Vector3(0.7, 0.5, 0.7), 0.37, _mat(MARMORE)], [Vector3(0.8, 0.08, 0.8), 0.66, ouro]]:
		var b := caixa.duplicate() as BoxMesh
		b.size = d[0]
		_malha(raiz, b, Vector3(0, d[1], 0), d[2])
	var sexo := "m" if Jogo.personagem == "masculino" else "f"
	var corpo := Visuais.modelo("personagem", Jogo.modelo_funcionario("cozinheiro", sexo), "", Vector3(0.6, 1.6, 0.6), {"forma": "capsula", "cor": OURO})
	if Negocio.atual().eh_varejo():  # fora da cozinha, sem o chapéu de cozinheiro que vem no corpo
		Acessorios.por_chapeu(corpo, "")
	corpo.rotation.y = 0.0  # de frente pro salão
	corpo.position.y = 0.7
	raiz.add_child(corpo)
	for g in corpo.find_children("*", "GeometryInstance3D", true, false):
		if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
			for s in (g as MeshInstance3D).mesh.get_surface_count():
				(g as MeshInstance3D).set_surface_override_material(s, _dourado((g as MeshInstance3D).get_active_material(s)))
	Visuais.animar(corpo, "feliz", "parado")
	var l := Label3D.new()
	l.text = Dados.t("estatua_placa")
	l.font = Tema.fonte(true)
	l.font_size = 64
	l.pixel_size = 0.0014
	l.outline_size = 0
	l.modulate = Color("#6B4320")
	l.width = 440
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = Vector3(0, 0.37, 0.356)
	raiz.add_child(l)
