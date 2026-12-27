class_name Rival
extends Node3D
## A lanchonete rival do outro lado da rua (Bigode Lanches): o prédio de restaurante rival do Duet,
## de frente pra nossa porta, com a placa da jogada do dia ("PROMOÇÃO 2 POR 1!", "FECHADO PRA REFORMA"...).
## As regras ficam no DiaEspecial; aqui é só o que se vê.
## Dá pra entrar: a porta leva (com a tela escurecendo) pro InteriorRival, que só existe com o jogador por perto.

const MODELO := "res://assets/modelos/cidade/pecas/rival_restaurante.glb"
const LETREIRO := "res://assets/modelos/cidade/pecas/letreiro_rival.glb"  # do Duet, mesmo espaço do prédio
const LUGAR := Vector3(-2.0, -0.05, 41.5)  # do outro lado da rua, com as mesas na calçada (antes ficavam no asfalto)
const ESCALA := 1.6  # filial grande: o prédio do Duet 60% maior
const FRENTE := 3.69 * ESCALA  # a parede da porta
const MONTA := 25.0  # metros: mais perto que isso o interior existe
const SOLTA := 45.0
const ALTURA_INTERIOR := 150.0  # o interior fica no céu, onde ninguém vê

var _placa: Label3D
var _nome: Label3D
var interior: InteriorRival  # null longe daqui
var visitante: Jogador  # quem está lá dentro
var _de_onde := Transform3D()  # de onde ele entrou: a volta é pro mesmo lugar
var _passando := false
var _folhas: Array[Node3D] = []


func montar() -> void:
	name = "Rival"
	var predio: Node3D
	if ResourceLoader.exists(MODELO):
		predio = Visuais._instanciar(MODELO)
	if predio == null:
		predio = Visuais.placeholder(Vector3(10, 5, 9), {"cor": Color("#7A4FA0")})
	add_child(predio)
	# filial grande (pedido do Diego): o Bigode já é o chefão da cidade, a loja dele intimida
	predio.scale = Vector3.ONE * ESCALA
	# do outro lado da rua da MATRIZ: na filial a cidade gira em volta da loja, e o prédio dele vai junto
	var loja := get_parent() as Loja
	var m: Dictionary = loja.cidade.marcadores.get("loja", {}) if loja != null and loja.cidade != null else {}
	var rua := Transform3D(Basis(Vector3.UP, float(m.get("giro", 0.0))), m.get("pos", Cidade.PORTA))
	transform = rua * Transform3D(Basis(Vector3.UP, PI), LUGAR - Cidade.PORTA)  # a frente (+Z) olha pra nossa loja
	for g in predio.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var caixa := Vitrine.caixa_de(predio)
	caixa = AABB(caixa.position * ESCALA, caixa.size * ESCALA) if caixa.size.y < 20.0 else caixa
	var topo := caixa.end.y if predio.name != "Placeholder" else 5.0 * ESCALA
	_nome = _letreiro(Dados.t("rival_nome").to_upper(), 150, Color("#FFD34D"), Color("#5A2A6E"))
	_nome.position = Vector3(0, topo + 2.2, 3.0)
	_placa = _letreiro("", 90, Color.WHITE, Color("#C0392B"))
	_placa.position = Vector3(0, topo + 0.6, 3.2)
	if ResourceLoader.exists(LETREIRO):
		# letreiro do Duet por cima da placa antiga: o nome e a placa do dia vão nos painéis dele
		var letreiro: Node3D = (load(LETREIRO) as PackedScene).instantiate()
		predio.add_child(letreiro)  # mesmo espaço (e escala) do prédio
		_encaixar(_nome, letreiro.find_child("texto_nome", true, false), Color("#5A2A6E"), Color("#FFE9A8"))
		_encaixar(_placa, letreiro.find_child("texto_placa", true, false), Color("#C0392B"), Color.WHITE)
	# o Seu Bigode, dono do rival, de braços pra trás na porta dele
	var bigode := Visuais.modelo("personagem", "seu_bigode", "", Vector3(0.6, 1.6, 0.6), {"forma": "capsula", "cor": Color("#6E3F8F")})
	if bigode.name != "Placeholder":
		bigode.rotation.y = 0.0  # de frente pra rua (pra nossa loja)
		bigode.position = Vector3(2.2 * ESCALA, 0.0, FRENTE + 1.3 if predio.name != "Placeholder" else 4.5 * ESCALA + 1.0)
		add_child(bigode)
	else:
		bigode.free()
	var corpo := StaticBody3D.new()  # sólido: dá pra andar até a porta dele, não atravessar
	if Cidade.medidas("rival_restaurante").is_empty() or predio.name == "Placeholder":
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = caixa.size
		cs.shape = b
		cs.position = caixa.get_center()
		corpo.add_child(cs)
	else:  # as formas justas da cidade: dá pra passar entre as mesas e debaixo do toldo
		Cidade._solidos(corpo, Transform3D(Basis().scaled(Vector3.ONE * ESCALA), Vector3.ZERO), "rival_restaurante")
	add_child(corpo)
	_montar_porta()
	atualizar()
	Eventos.imperio_mudou.connect(atualizar)  # a sociedade também se assina pelo computador


## Texto no painel do letreiro (Empty com extras largura/altura): letra escura, sem flutuar.
func _encaixar(l: Label3D, painel: Node, cor: Color, contorno: Color) -> void:
	if not painel is Node3D:
		return
	var p := painel as Node3D
	var xf := Transform3D()
	var no: Node = p
	while no != null and no != self:  # posição do Empty no espaço do Rival (pode não estar na árvore ainda)
		if no is Node3D:
			xf = (no as Node3D).transform * xf
		no = no.get_parent()
	l.position = xf.origin + Vector3(0, 0, 0.03)
	l.modulate = cor
	l.outline_modulate = contorno
	l.outline_size = 6
	var extras: Dictionary = p.get_meta("extras", {}) if p.has_meta("extras") else {}
	l.set_meta("largura", float(extras.get("largura", 4.0)) * ESCALA)
	l.set_meta("altura", float(extras.get("altura", 0.6)) * ESCALA)
	_ajustar_tamanho(l)


## Cabe no painel: a letra encolhe se o texto for comprido.
func _ajustar_tamanho(l: Label3D) -> void:
	if not l.has_meta("largura") or l.text == "":
		return
	var alt := float(l.get_meta("altura")) * 0.8 / float(l.font_size)
	var larg := float(l.get_meta("largura")) * 0.92 / (float(l.font_size) * 0.62 * l.text.length())
	l.pixel_size = minf(alt, larg)


func _letreiro(texto: String, fonte: int, cor: Color, contorno: Color) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font_size = fonte
	l.pixel_size = 0.01
	l.outline_size = 24
	l.modulate = cor
	l.outline_modulate = contorno
	l.double_sided = true
	add_child(l)
	return l


# --- Entrar e sair ---------------------------------------------------------------------------

## Vão claro com batente dourado e duas folhas abertas; no dia de "reforma", fechadas.
func _montar_porta() -> void:
	var m := [PackedVector3Array(), PackedVector3Array(), PackedColorArray()]
	MobiliarioCidade._caixa(m, Vector3(0, 1.35, 0.03), Vector3(2.3, 2.7, 0.08), Color("#FFC733"))
	# o "lá dentro" pintado no vão: parede roxa, faixa dourada e o xadrez fugindo pro fundo
	MobiliarioCidade._caixa(m, Vector3(0, 1.27, 0.05), Vector3(1.96, 2.5, 0.08), Color("#8E5BBA"))
	MobiliarioCidade._caixa(m, Vector3(0, 1.0, 0.055), Vector3(1.96, 0.08, 0.08), Color("#FFC733"))
	var y := 0.03
	for fila in 5:
		var alto := 0.24 - fila * 0.035
		for i in 6:
			MobiliarioCidade._caixa(m, Vector3(-0.816 + i * 0.3266, y + alto / 2.0, 0.055), Vector3(0.3266, alto, 0.08),
				Color("#FFD975") if (i + fila) % 2 == 0 else Color("#5A2F7E"))
		y += alto
	MobiliarioCidade._caixa(m, Vector3(0, 0.02, 0.45), Vector3(2.2, 0.04, 0.9), Color("#C0392B"))
	_peca_da_porta(m, Vector3(0, 0, FRENTE + 0.3))  # na frente do rodapé do prédio
	for s: float in [-1.0, 1.0]:
		var f := [PackedVector3Array(), PackedVector3Array(), PackedColorArray()]
		MobiliarioCidade._caixa(f, Vector3(-s * 0.49, 1.25, 0), Vector3(0.96, 2.46, 0.06), Color("#6B3A93"))
		MobiliarioCidade._caixa(f, Vector3(-s * 0.49, 1.65, 0), Vector3(0.66, 1.2, 0.08), Color("#BFE3F2"))
		MobiliarioCidade._bola(f, Vector3(-s * 0.86, 0.95, 0), 0.09, Color("#FFC733"))
		var folha := _peca_da_porta(f, Vector3(s * 0.98, 0, FRENTE + 0.42))
		folha.set_meta("lado", s)
		_folhas.append(folha)
	PontoToque.criar(self, Vector3(2.3, 2.5, 0.8), Vector3(0, 1.25, FRENTE + 0.35), _texto_entrar, entrar)


func _peca_da_porta(m: Array, onde: Vector3) -> Node3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = m[0]
	a[Mesh.ARRAY_NORMAL] = m[1]
	a[Mesh.ARRAY_COLOR] = m[2]
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = onde
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 90.0
	add_child(mi)
	return mi


func _texto_entrar() -> String:
	if DiaEspecial.jogada_rival() == "fechado":
		return "!" + Dados.t("rival_porta_fechada")
	return Dados.t("acao_rival_entrar")


func _process(_delta: float) -> void:
	var loja := get_parent() as Loja
	if loja == null or not is_instance_valid(loja.jogador) or _passando:
		return
	var p := loja.jogador.global_position
	if visitante != null:
		if interior == null or p.distance_to(interior.global_position) > 40.0:
			_saiu()  # o jogo levou o jogador pra outro canto (fim do dia, outra unidade)
		return
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	if interior == null and d < MONTA:
		_montar_interior()
	elif interior != null and d > SOLTA:
		interior.queue_free()
		interior = null


func _montar_interior() -> void:
	if interior != null:
		return
	interior = InteriorRival.new()
	add_child(interior)
	interior.global_transform = Transform3D(Basis(), global_position + Vector3.UP * ALTURA_INTERIOR)
	interior.montar(self)


func entrar(j: Jogador) -> void:
	if _passando or visitante != null or DiaEspecial.jogada_rival() == "fechado":
		return
	_passando = true
	_montar_interior()
	_de_onde = Transform3D(Basis(Vector3.UP, j.rotation.y + PI), j.global_position)  # sai olhando pra rua
	await _piscar(func() -> void:
		visitante = j
		_mostrar_cidade(false)
		_levar(j, interior.global_transform * InteriorRival.ENTRADA, 0.0))
	_passando = false
	if is_instance_valid(interior):
		interior.dizer(Dados.t("rival_fala_entrada"))


func sair(j: Jogador) -> void:
	if _passando or visitante == null:
		return
	_passando = true
	await _piscar(func() -> void:
		_levar(j, _de_onde.origin, _de_onde.basis.get_euler().y)
		_saiu())
	_passando = false


func _saiu() -> void:
	visitante = null
	_mostrar_cidade(true)


func _levar(j: Jogador, onde: Vector3, giro: float) -> void:
	j.velocity = Vector3.ZERO
	j.global_position = onde
	j.rotation.y = giro


## Lá dentro não se vê a rua: a cidade não é desenhada (a colisão continua).
func _mostrar_cidade(sim: bool) -> void:
	var loja := get_parent() as Loja
	if loja != null and is_instance_valid(loja.cidade):
		loja.cidade.visible = sim


## Escurece, faz `no_escuro` e clareia, com o jogador parado.
func _piscar(no_escuro: Callable) -> void:
	var loja := get_parent() as Loja
	loja.jogador.bloqueado = true
	var camada := CanvasLayer.new()
	camada.layer = 90
	var preto := ColorRect.new()
	preto.color = Color(0.1, 0.04, 0.14, 0.0)
	preto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camada.add_child(preto)
	add_child(camada)
	Visuais.tocar("porta_enrolar", -8.0)
	var t := create_tween()
	t.tween_property(preto, "color:a", 1.0, 0.22)
	await t.finished
	no_escuro.call()
	await get_tree().physics_frame
	t = create_tween()
	t.tween_property(preto, "color:a", 0.0, 0.3)
	await t.finished
	camada.queue_free()
	loja.jogador.bloqueado = false


func _exit_tree() -> void:
	if visitante != null:
		_saiu()


func atualizar() -> void:
	_nome.text = Dados.t("rival_nome").to_upper()
	_ajustar_tamanho(_nome)
	var j := DiaEspecial.jogada_rival()
	_placa.text = Dados.t("rival_placa_socio" if Projetos.socio_do_bigode() else "rival_placa_" + j) if j != "" else ""
	var copia := Bigode.copias()
	if not copia.is_empty() and j != "fechado" and not Projetos.socio_do_bigode():
		_placa.text = Dados.t("big_placa", {"receita": Dados.nome_receita(str(copia[0]["receita"])).to_upper()})
	_ajustar_tamanho(_placa)
	var fechado := j == "fechado"
	for f in _folhas:
		f.rotation.y = 0.0 if fechado else float(f.get_meta("lado")) * 1.9
