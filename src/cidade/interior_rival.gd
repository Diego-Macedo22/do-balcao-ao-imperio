class_name InteriorRival
extends Node3D
## Por dentro da Bigode Lanches: roxo, amarelo e nenhum bom gosto. Retrato do dono, trono VIP, balcão com
## "PROIBIDO COPIAR", cardápio com preço de assalto e troféus que ele mesmo se deu.
## Paredes, balcão, trono, retrato e troféus são uma malha só (cor no vértice, 1 draw call); mesas e cadeiras são
## os móveis do jogo pintados. Fica guardado bem acima da cidade: quem monta, leva e traz o jogador é o Rival.

const LADO := Vector2(12.0, 10.0)  # x, z
const ALTO := 3.6
const ENTRADA := Vector3(0, 0.05, 3.7)
const ROXO := Color("#6B3A93")
const ROXO_ESCURO := Color("#43215F")
const OURO := Color("#FFC733")
const CREME := Color("#FFF1CF")
const VERMELHO := Color("#C0392B")
const FALAS := 7

static var _pintados: Dictionary = {}  # material de origem + cor -> material pintado

var rival: Rival
var _m := [PackedVector3Array(), PackedVector3Array(), PackedColorArray()]
var _fala := 0
var _bigode: Node3D
var _balao: Label3D
var _proibido: Label3D  # a placa do balcão: muda quando vira sócio
var _conversou := false  # já ouviu o preço da sociedade
var _corpo := StaticBody3D.new()


func montar(p_rival: Rival) -> InteriorRival:
	rival = p_rival
	name = "InteriorRival"
	add_child(_corpo)
	_casca()
	_balcao()
	_trono(Vector3(-4.6, 0, -2.2))
	_retrato(Vector3(-4.6, 2.1, -4.93))
	_trofeus()
	_porta()
	_copia()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _m[0]
	a[Mesh.ARRAY_NORMAL] = _m[1]
	a[Mesh.ARRAY_COLOR] = _m[2]
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.7
	var mi := MeshInstance3D.new()
	mi.name = "Casca"
	mi.mesh = malha
	mi.material_override = mat
	add_child(mi)
	_moveis()
	_gente()
	for x: float in [-3.0, 3.0]:
		var luz := OmniLight3D.new()
		luz.position = Vector3(x, 2.9, -0.5)
		luz.omni_range = 7.0
		luz.light_energy = 0.7
		luz.light_color = Color("#FFE2A0")
		add_child(luz)
	return self


# --- A malha -------------------------------------------------------------------------------------

func _bloco(centro: Vector3, tam: Vector3, cor: Color, solido := false) -> void:
	MobiliarioCidade._caixa(_m, centro, tam, cor)
	if solido:
		_solido(centro, tam)


func _solido(centro: Vector3, tam: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	cs.shape = b
	cs.position = centro
	_corpo.add_child(cs)


func _casca() -> void:
	var x := LADO.x / 2.0
	var z := LADO.y / 2.0
	_solido(Vector3(0, -0.25, 0), Vector3(LADO.x + 1, 0.5, LADO.y + 1))
	for i in int(LADO.x):  # xadrez
		for k in int(LADO.y):
			var c := Vector3(i - x, 0, k - z)
			var cor := OURO.lerp(CREME, 0.35) if (i + k) % 2 == 0 else ROXO
			MobiliarioCidade._tri(_m, c, c + Vector3(1, 0, 0), c + Vector3(1, 0, 1), cor)
			MobiliarioCidade._tri(_m, c, c + Vector3(1, 0, 1), c + Vector3(0, 0, 1), cor)
	# forro só visto por baixo: na câmera de cima ele não tapa nada
	MobiliarioCidade._tri(_m, Vector3(-x, ALTO, -z), Vector3(x, ALTO, z), Vector3(x, ALTO, -z), ROXO_ESCURO)
	MobiliarioCidade._tri(_m, Vector3(-x, ALTO, -z), Vector3(-x, ALTO, z), Vector3(x, ALTO, z), ROXO_ESCURO)
	for p: Array in [[Vector3(0, 0, -z), Vector3(LADO.x, 0, 0.2)], [Vector3(0, 0, z), Vector3(LADO.x, 0, 0.2)],
			[Vector3(-x, 0, 0), Vector3(0.2, 0, LADO.y)], [Vector3(x, 0, 0), Vector3(0.2, 0, LADO.y)]]:
		var fora: Vector3 = (p[0] as Vector3).normalized() * 0.1
		var t: Vector3 = p[1]
		_bloco(p[0] + fora + Vector3(0, ALTO / 2.0, 0), Vector3(t.x, ALTO, t.z), ROXO.lightened(0.12), true)
		var fino := Vector3(0.06 if t.x < 1.0 else 0.0, 0, 0.06 if t.z < 1.0 else 0.0)
		for faixa: Array in [[0.12, 0.24, OURO], [1.05, 0.1, OURO], [ALTO - 0.1, 0.2, OURO]]:
			_bloco(p[0] + Vector3(0, faixa[0], 0), Vector3(t.x, faixa[1], t.z) + fino, faixa[2])
		# listras de circo na metade de baixo
		var comprida := maxf(t.x, t.z)
		for n in range(0, int(comprida), 2):
			var ao_longo := n + 0.5 - comprida / 2.0
			var onde: Vector3 = p[0] + (Vector3(ao_longo, 0.62, 0) if t.x > 1.0 else Vector3(0, 0.62, ao_longo))
			_bloco(onde, Vector3(1.0 if t.x > 1.0 else 0.03, 0.76, 1.0 if t.z > 1.0 else 0.03), CREME)


func _balcao() -> void:
	_bloco(Vector3(1.6, 0.45, -2.6), Vector3(4.6, 0.9, 0.8), ROXO_ESCURO, true)
	_bloco(Vector3(1.6, 0.93, -2.6), Vector3(4.8, 0.08, 0.95), OURO)
	for i in 5:
		_bloco(Vector3(-0.3 + i * 0.95, 0.45, -2.19), Vector3(0.42, 0.62, 0.04), OURO if i % 2 == 0 else CREME)
	_proibido = _placa(Vector3(1.6, 0.47, -2.15), 0.17, "rival_dentro_socio" if Projetos.socio_do_bigode() else "rival_dentro_proibido", VERMELHO, Vector2(3.2, 0.34))
	# o cardápio na parede do fundo: quadro grande, preço maior ainda
	_bloco(Vector3(1.6, 2.2, -4.94), Vector3(3.9, 2.0, 0.1), OURO)
	_bloco(Vector3(1.6, 2.2, -4.9), Vector3(3.7, 1.8, 0.1), Color("#2B1838"))
	_texto(Vector3(1.6, 2.92, -4.84), 0.2, Dados.t("rival_dentro_cardapio_titulo"), OURO)
	_texto(Vector3(1.6, 2.12, -4.84), 0.14, Dados.t("rival_dentro_cardapio"), CREME)
	PontoToque.criar(self, Vector3(4.6, 2.4, 1.2), Vector3(1.6, 1.6, -3.0), _texto_espiar, _espiar)


func _trono(p: Vector3) -> void:
	_bloco(p + Vector3(0, 0.1, 0), Vector3(2.2, 0.2, 2.0), OURO, true)
	_bloco(p + Vector3(0, 0.28, -0.1), Vector3(1.7, 0.16, 1.5), VERMELHO, true)
	_bloco(p + Vector3(0, 0.6, -0.35), Vector3(0.95, 0.5, 0.85), ROXO, true)
	_bloco(p + Vector3(0, 1.35, -0.75), Vector3(1.05, 1.6, 0.18), OURO, true)
	_bloco(p + Vector3(0, 1.3, -0.66), Vector3(0.8, 1.3, 0.1), VERMELHO)
	for s: float in [-1.0, 1.0]:
		_bloco(p + Vector3(s * 0.52, 0.85, -0.35), Vector3(0.14, 0.4, 0.85), OURO)
		MobiliarioCidade._bola(_m, p + Vector3(s * 0.52, 1.1, 0.05), 0.12, OURO)
		MobiliarioCidade._tronco(_m, p + Vector3(s * 0.45, 2.15, -0.75), 0.09, 0.0, 0.35, 6, OURO)
	MobiliarioCidade._tronco(_m, p + Vector3(0, 2.15, -0.75), 0.13, 0.0, 0.5, 6, OURO)
	_placa(p + Vector3(0, 0.12, 1.03), 0.11, "rival_dentro_vip", ROXO_ESCURO, Vector2(1.9, 0.17))
	PontoToque.criar(self, Vector3(1.2, 2.0, 1.1), p + Vector3(0, 1.2, -0.3), _texto_sociedade, _propor)


## O retrato: três metros quadrados de bigode.
func _retrato(p: Vector3) -> void:
	_bloco(p + Vector3(0, 0.1, 0.02), Vector3(2.0, 2.3, 0.1), OURO)
	_bloco(p + Vector3(0, 0.1, 0.05), Vector3(1.7, 2.0, 0.1), Color("#8FC7C2"))
	var z := 0.12
	_bloco(p + Vector3(0, -0.62, z), Vector3(1.3, 0.55, 0.06), ROXO)  # terno
	_bloco(p + Vector3(0, -0.5, z + 0.02), Vector3(0.24, 0.32, 0.06), CREME)
	_bloco(p + Vector3(0, 0.15, z), Vector3(0.78, 0.95, 0.08), Color("#E8B48A"))
	_bloco(p + Vector3(0, 0.68, z + 0.01), Vector3(0.84, 0.24, 0.1), Color("#2A1B1B"))
	for s: float in [-1.0, 1.0]:
		_bloco(p + Vector3(s * 0.19, 0.3, z + 0.05), Vector3(0.1, 0.13, 0.03), Color("#2A1B1B"))
		_bloco(p + Vector3(s * 0.19, 0.44, z + 0.05), Vector3(0.22, 0.06, 0.03), Color("#2A1B1B"))
		_bloco(p + Vector3(s * 0.2, 0.0, z + 0.07), Vector3(0.42, 0.17, 0.06), Color("#2A1B1B"))
		_bloco(p + Vector3(s * 0.45, 0.09, z + 0.07), Vector3(0.14, 0.17, 0.06), Color("#2A1B1B"))
	MobiliarioCidade._bola(_m, p + Vector3(0, 0.14, z + 0.08), 0.1, Color("#D9986B"))
	_placa(p + Vector3(0, -1.14, 0.1), 0.1, "rival_dentro_retrato", ROXO_ESCURO, Vector2(1.9, 0.17))


func _trofeus() -> void:
	_bloco(Vector3(5.7, 1.25, -1.0), Vector3(0.5, 0.08, 4.0), OURO, true)
	for i in 4:
		var p := Vector3(5.7, 1.29, -2.5 + i * 1.0)
		var alto := 0.32 + 0.09 * (i % 3)
		_bloco(p + Vector3(0, 0.07, 0), Vector3(0.24, 0.14, 0.24), ROXO_ESCURO)
		MobiliarioCidade._tronco(_m, p + Vector3(0, 0.14, 0), 0.05, 0.04, alto * 0.5, 6, OURO)
		MobiliarioCidade._tronco(_m, p + Vector3(0, 0.14 + alto * 0.5, 0), 0.06, 0.17, alto * 0.6, 8, OURO)
		for s: float in [-1.0, 1.0]:
			_bloco(p + Vector3(0, 0.14 + alto * 0.85, s * 0.2), Vector3(0.05, 0.16, 0.05), OURO)
		var l := _texto(p + Vector3(-0.27, -0.16, 0), 0.075, Dados.t("rival_dentro_trofeu_%d" % (i + 1)), CREME)
		l.rotation.y = -PI / 2.0
	var titulo := _texto(Vector3(5.88, 2.7, -1.0), 0.24, Dados.t("rival_dentro_trofeus"), OURO)
	titulo.rotation.y = -PI / 2.0


func _porta() -> void:
	_bloco(Vector3(0, 1.2, 4.96), Vector3(2.0, 2.4, 0.12), OURO)
	_bloco(Vector3(0, 1.16, 4.92), Vector3(1.7, 2.3, 0.12), Color("#BFE3F2"))
	_bloco(Vector3(0, 1.16, 4.87), Vector3(0.07, 2.3, 0.1), OURO)
	var l := _texto(Vector3(0, 2.7, 4.86), 0.2, Dados.t("rival_dentro_saida"), OURO)
	l.rotation.y = PI
	PontoToque.criar(self, Vector3(2.2, 2.4, 0.5), Vector3(0, 1.2, 4.75), func() -> String: return Dados.t("acao_rival_sair"),
		func(j: Jogador) -> void: rival.sair(j))


func _placa(p: Vector3, alto: float, chave: String, fundo: Color, tam: Vector2) -> Label3D:
	_bloco(p, Vector3(tam.x, tam.y, 0.05), fundo)
	var l := _texto(p + Vector3(0, 0, 0.035), alto, Dados.t(chave), CREME)
	l.pixel_size = minf(l.pixel_size, tam.x * 0.94 / (64.0 * 0.58 * maxf(1.0, l.text.length())))
	return l


func _texto(p: Vector3, alto: float, texto: String, cor: Color) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font_size = 64
	l.pixel_size = alto / 64.0
	l.outline_size = 0
	l.modulate = cor
	l.position = p
	add_child(l)
	return l


# --- Móveis e gente ------------------------------------------------------------------------------

func _moveis() -> void:
	for p: Vector3 in [Vector3(-2.6, 0, 2.2), Vector3(2.4, 0, 1.6), Vector3(4.4, 0, 3.0), Vector3(-4.6, 0, 1.6)]:
		_movel("mesa_quadrada", Vector3(0.9, 0.76, 0.9), p, 0.0, OURO, true)
		_movel("cadeira_fofa", Vector3(0.48, 1.05, 0.48), p + Vector3(0, 0, 0.75), PI, Color("#B07BDB"), true)
		_movel("cadeira_fofa", Vector3(0.48, 1.05, 0.48), p + Vector3(0, 0, -0.75), 0.0, Color("#B07BDB"), true)
		_movel("luminaria_pendente", Vector3(0.56, 1.5, 0.56), p + Vector3(0, ALTO - 1.5, 0), 0.0, OURO, false)
	_movel("jukebox", Vector3(0.76, 1.38, 0.48), Vector3(-5.5, 0, 4.2), PI * 0.75, Color("#D9A0FF"), true)
	_movel("aquario", Vector3(1.1, 1.275, 0.45), Vector3(-2.2, 0, -4.6), 0.0, OURO, true)
	_movel("planta_grande", Vector3(1.01, 1.45, 0.74), Vector3(5.2, 0, -4.3), 0.0, Color("#E5B8FF"), true)
	_movel("tapete_redondo", Vector3(1.3, 0.05, 1.3), Vector3(0, 0.005, 3.2), 0.0, Color("#D9A0FF"), false)
	_movel("letreiro_loja", Vector3(1.6, 0.76, 0.19), Vector3(-2.2, 2.2, -4.85), 0.0, OURO, false)
	_texto(Vector3(-2.15, 2.56, -4.7), 0.13, Dados.t("rival_nome").to_upper(), ROXO_ESCURO)


func _movel(id: String, tam: Vector3, p: Vector3, giro: float, cor: Color, solido: bool) -> void:
	var no := Visuais.modelo("decoracao", id, "", tam, {"cor": cor})
	no.position = p
	no.rotation.y = giro
	add_child(no)
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, _pintado(mi.get_active_material(s), cor))
	if solido:
		_solido(p + Vector3(0, tam.y / 2.0, 0), tam)


static func _pintado(m: Material, cor: Color) -> Material:
	if not m is BaseMaterial3D:
		return m
	var chave := [m, cor]
	if not _pintados.has(chave):
		var n := m.duplicate() as BaseMaterial3D
		n.albedo_color = Color(cor.r, cor.g, cor.b, n.albedo_color.a)
		_pintados[chave] = n
	return _pintados[chave]


func _gente() -> void:
	_bigode = Visuais.modelo("personagem", "seu_bigode", "", Vector3(0.6, 1.6, 0.6), {"forma": "capsula", "cor": Color("#6E3F8F")})
	_bigode.position = Vector3(-2.7, 0, -2.2)
	_bigode.rotation.y = 0.35  # de olho em quem entra
	add_child(_bigode)
	_solido(_bigode.position + Vector3(0, 0.8, 0), Vector3(0.5, 1.6, 0.5))
	_balao = _texto(_bigode.position + Vector3(0, 1.75, 0), 0.15, "", CREME)
	_balao.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_balao.outline_size = 28
	_balao.outline_modulate = ROXO_ESCURO
	_balao.width = 1000
	_balao.no_depth_test = true
	_balao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_balao.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	PontoToque.criar(self, Vector3(0.9, 1.8, 0.9), _bigode.position + Vector3(0, 0.9, 0),
		func() -> String: return Dados.t("acao_rival_falar"), func(_j: Jogador) -> void: falar())


# --- O que dá pra fazer aqui ---------------------------------------------------------------------

## Nível 14: a proposta de sociedade é no trono dele. O primeiro toque é a conversa; o segundo assina.
# --- A receita copiada ---------------------------------------------------------------------------

var _prato: Node3D
var _cartaz: Label3D

## O que ele fotografou na sua loja fica num pedestal, com cartaz e tudo. Dá pra trocar o sal pelo açúcar (Bigode.estragar_copias).
func _copia() -> void:
	var c := Bigode.copias()
	if c.is_empty() or Projetos.socio_do_bigode():
		return
	var p := Vector3(-1.9, 0, -1.6)
	_bloco(p + Vector3(0, 0.4, 0), Vector3(0.7, 0.8, 0.7), ROXO_ESCURO, true)
	_bloco(p + Vector3(0, 0.83, 0), Vector3(0.82, 0.06, 0.82), OURO)
	_prato = LancheVisual.criar_do({"tipo": "lanche", "ingredientes": Dados.ramo(Jogo.ramo).get("cardapio", {}).get(str(c[0]["receita"]), {}).get("ingredientes", []), "pontos_carne": ["ponto"]})
	_prato.position = p + Vector3(0, 0.88, 0)
	add_child(_prato)
	_cartaz = _texto(p + Vector3(0, 1.55, 0), 0.13, Dados.t("big_cartaz", {"receita": Dados.nome_receita(str(c[0]["receita"]))}), OURO)
	_cartaz.outline_size = 14
	PontoToque.criar(self, Vector3(0.95, 1.5, 0.95), p + Vector3(0, 0.8, 0), func() -> String: return Dados.t("big_acao_trocar") if not Bigode.copias().is_empty() else "", _trocar_sal)


func _trocar_sal(_j: Jogador) -> void:
	var c := Bigode.estragar_copias()
	if c.is_empty():
		return
	Visuais.tocar_em("ingrediente_agua", _prato.global_position, 2.0)
	Efeitos.rajada(self, _prato.position + Vector3(0, 0.3, 0), Color.WHITE, 16, 0.05, 1.6)
	_cartaz.text = Dados.t("big_cartaz_ruim")
	dizer(Dados.t("big_fala_trocou"))
	Acontecimentos.registrar("copia_estragada", {"receita": c[0]["receita"]})
	Progressao.ganhar("rival")
	if rival != null:
		rival.atualizar()


func _texto_sociedade() -> String:
	if Projetos.socio_do_bigode() or not Imperio.liberado("bigode"):
		return ""
	return Dados.t("acao_rival_assinar" if _conversou else "acao_rival_propor", {"v": AppKit.dinheiro(Projetos.preco("bigode"))})


func _propor(_j: Jogador) -> void:
	if _texto_sociedade() == "":
		return
	if not _conversou:
		_conversou = true
		dizer(Dados.t("rival_fala_proposta", {"v": AppKit.dinheiro(Projetos.preco("bigode"))}))
		return
	if not Projetos.fazer("bigode"):
		Eventos.avisar(Projetos.motivo("bigode"), "ruim")
		return
	Visuais.tocar("comemoracao")
	Eventos.avisar(Dados.t("projeto_bigode_feito"), "bom")
	dizer(Dados.t("rival_fala_assinou"))
	_proibido.text = Dados.t("rival_dentro_socio")
	rival.atualizar()


func _texto_espiar() -> String:
	if Projetos.socio_do_bigode():
		return "!" + Dados.t("acao_rival_socio_nao_esconde")
	return Dados.t("acao_rival_espiar") if DiaEspecial.pode_espiar() else "!" + Dados.t("acao_rival_ja_espiou")


func _espiar(_j: Jogador) -> void:
	if not DiaEspecial.pode_espiar():
		return
	Eventos.avisar(DiaEspecial.espiar(), "bom")
	Visuais.tocar("pop_ui")
	dizer(Dados.t("rival_fala_flagrou"))


## O Bigode solta uma: do dia (vitória, espionagem) ou da coleção, em rodízio.
func falar() -> String:
	var chave := "rival_fala_%d" % (_fala % FALAS + 1)
	if Projetos.socio_do_bigode():
		chave = "rival_fala_socio_%d" % (_fala % 3 + 1)
	elif _fala == 0 and int(Jogo.rival.get("vitorias", 0)) > 0:
		chave = "rival_fala_perdendo"
	elif _fala == 0 and DiaEspecial.jogada_rival() == "boato":
		chave = "rival_fala_boato"
	_fala += 1
	return dizer(Dados.t(chave))


func dizer(texto: String) -> String:
	_balao.text = texto
	Visuais.tocar("pop_ui", -6.0)
	get_tree().create_timer(6.0).timeout.connect(_calar.bind(texto))
	return texto


func _calar(texto: String) -> void:
	if _balao.text == texto:
		_balao.text = ""
