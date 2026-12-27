class_name CasasCidade
extends Node3D
## As portas das moradias na cidade (kitnet, apartamento, casa e mansão), o bilhete que convida e a passagem pra dentro:
## a tela escurece, o jogador vai pro InteriorCasa (que só existe com ele por perto) e volta pro mesmo lugar.
## Filho da Loja. Sem a cidade ligada, as portas ficam na calçada em frente (a casa continua existindo).

const ALTURA_INTERIOR := 260.0  # acima do interior do rival (150)
const MONTA := 22.0
const SOLTA := 45.0

var loja: Loja
var portas: Dictionary = {}  # moradia -> Node3D (a frente é o +Z)
var interior: InteriorCasa
var visitante: Jogador
var _de_onde := Transform3D()
var _passando := false
var _pino: Sprite3D
var _bilhete: Node3D
var _conferir := 0.0
var _dia := -1


func montar(p_loja: Loja) -> CasasCidade:
	loja = p_loja
	name = "CasasCidade"
	loja.add_child(self)
	Casa.esquecer()
	var i := 0
	for id: String in Casa.dados()["ordem"]:
		_por_porta(id, _lugar(id, i))
		i += 1
	Casa.sino.mudou.connect(_na_mudanca)
	Dados.idioma_mudou.connect(atualizar)
	atualizar()
	return self


func _exit_tree() -> void:
	if Casa.sino.mudou.is_connected(_na_mudanca):
		Casa.sino.mudou.disconnect(_na_mudanca)
	if visitante != null:
		_saiu()


func _lugar(id: String, i: int) -> Transform3D:
	var p: Dictionary = Casa.moradia(id)["predio"]
	var porta: Array = p["porta"]
	if loja.cidade == null:
		return Transform3D(Basis(Vector3.UP, PI), Vector3(32.0 + i * 5.0, 0.0, 12.5))
	return (loja.cidade.transform * Cidade.lugar_do_item(p) * Transform3D(Basis(), Vector3(porta[0], porta[1], porta[2]))).orthonormalized()


func _por_porta(id: String, xf: Transform3D) -> void:
	var no := Node3D.new()
	no.name = "Porta_" + id
	add_child(no)
	no.transform = xf
	portas[id] = no
	var predio: Dictionary = Casa.moradia(id)["predio"]
	var largo := float(predio["largura"])
	var m := MoveisCasa.nova()
	if predio.get("capacho", true):  # na casa com degrau não cabe
		MoveisCasa.bloco(m, Vector3(0, 0.03, 0.36), Vector3(largo * 0.8, 0.04, 0.45), Color("#A8683F"), 0.015)
		MoveisCasa.bloco(m, Vector3(0, 0.04, 0.36), Vector3(largo * 0.8 - 0.14, 0.04, 0.31), Color("#E0AE6B"), 0.015)
	# a plaquinha: do lado da porta, ou nela quando a janela é colada
	var onde: Array = predio.get("placa", [largo / 2 + 0.42, 1.45, 0.03])
	var placa := Vector3(onde[0], onde[1], onde[2])
	MoveisCasa.bloco(m, placa, Vector3(0.62, 0.36, 0.05), MoveisCasa.MADEIRA_ESCURA, 0.02)
	MoveisCasa.bloco(m, placa + Vector3(0, 0, 0.02), Vector3(0.55, 0.29, 0.04), Color("#FFF3DA"), 0.012)
	var mi := MoveisCasa.no_da_malha(MoveisCasa.fechar(m))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 60.0
	no.add_child(mi)
	var l := Label3D.new()
	l.name = "Placa"
	l.font = Tema.fonte(true)
	l.font_size = 40
	l.pixel_size = 0.0021
	l.width = 240
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.outline_size = 0
	l.modulate = Color("#5B3A29")
	l.position = placa + Vector3(0, 0, 0.045)
	l.visibility_range_end = 30.0
	no.add_child(l)
	PontoToque.criar(no, Vector3(largo + 0.5, 2.1, 0.9), Vector3(0, 1.05, 0.35), _texto_porta.bind(id), _tocar_porta.bind(id)).name = "Ponto"


func _texto_porta(id: String) -> String:
	if Jogo.dia < 1:
		return ""
	if id == Casa.atual():
		return Dados.t("casa_acao_entrar")
	return Dados.t("casa_acao_ver", {"nome": Casa.nome(id)})


func _tocar_porta(j: Jogador, id: String) -> void:
	if id == Casa.atual():
		entrar(j)
		return
	var t := TelaMoradia.new()
	t.loja = loja
	t.id = id
	loja.abrir_tela(t)


## Textos das portas e o pino, na língua e no endereço de agora.
func atualizar() -> void:
	for id: String in portas:
		var l := (portas[id] as Node3D).get_node("Placa") as Label3D
		if id == Casa.atual():
			l.text = Dados.t("casa_placa_minha", {"nome": Jogo.nome_jogador if Jogo.nome_jogador != "" else Dados.t("casa_placa_lar")})
		elif Casa.tem(id):
			l.text = Dados.t("casa_placa_guardada")
		else:
			l.text = Dados.t("casa_placa_vende", {"v": AppKit.dinheiro(float(Casa.moradia(id)["preco"]))})
	_ver_convite()


# --- Convite: um bilhete na calçada da loja; quem pega ganha o pino na porta de casa -------------------------------

func _ver_convite() -> void:
	var quer := Casa.convidar() and loja.cidade != null
	if quer and _bilhete == null:
		_bilhete = Node3D.new()
		_bilhete.name = "Bilhete"
		add_child(_bilhete)
		_bilhete.position = Vector3(0.8, 0.02, loja.retangulo_lote().end.y + 1.5)
		_bilhete.rotation.y = 0.4
		_bilhete.scale = Vector3.ONE * 1.3
		var m := MoveisCasa.nova()
		MoveisCasa.bloco(m, Vector3(0, 0.02, 0), Vector3(0.36, 0.025, 0.25), Color("#FFF3DA"), 0.01)
		MoveisCasa.bloco(m, Vector3(0, 0.034, 0), Vector3(0.05, 0.012, 0.05), Color("#D9483B"), 0.005)
		MoveisCasa.tubo(m, Vector3(0.12, 0.05, 0.1), Vector3(0.12, 0.05, -0.06), 0.012, 0.012, MoveisCasa.LATAO, 8)
		MoveisCasa.bola(m, Vector3(0.12, 0.05, 0.13), Vector3(0.04, 0.012, 0.04), MoveisCasa.LATAO, 10)
		_bilhete.add_child(MoveisCasa.no_da_malha(MoveisCasa.fechar(m)))
		_bilhete.add_child(_novo_pino(1.0))
		PontoToque.criar(_bilhete, Vector3(0.8, 0.9, 0.8), Vector3(0, 0.45, 0), func() -> String: return Dados.t("casa_acao_bilhete"), _ler_bilhete)
	elif not quer and _bilhete != null:
		_bilhete.queue_free()
		_bilhete = null
	var pino := Casa.pino_na_porta()
	if pino and _pino == null:
		_pino = _novo_pino(2.5)
		_pino.position.z = 0.6
		(portas[Casa.atual()] as Node3D).add_child(_pino)
	elif not pino and _pino != null:
		_pino.queue_free()
		_pino = null


func _ler_bilhete(_j: Jogador) -> void:
	Casa.estado()["bilhete"] = true
	Visuais.tocar("sacola_papel")
	Eventos.avisar(Dados.t("casa_bilhete"), "bom")
	atualizar()


func _novo_pino(alto: float) -> Sprite3D:
	var p := Sprite3D.new()
	p.texture = Visuais.icone("pino_missao_visita")
	p.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	p.pixel_size = 0.0036
	p.shaded = false
	p.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	p.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.visibility_range_end = 160.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.offset = Vector2(0, 124)
	p.position.y = alto
	return p


## No mapa da cidade: a casa dele com o nome, e um ponto nas que ele pode ter.
func desenhar_no_mapa(tela: Control, mapa: TelaMapa) -> void:
	for id: String in portas:
		var p := mapa.no_mapa((portas[id] as Node3D).global_position)
		var minha := id == Casa.atual()
		tela.draw_circle(p, 10.0 if minha else 6.0, Color("#D9483B") if minha else Color("#D98A4B"))
		tela.draw_arc(p, 10.0 if minha else 6.0, 0, TAU, 20, Color.WHITE, 2.0)
		if minha:
			tela.draw_string(ThemeDB.fallback_font, p + Vector2(14, 6), Dados.t("casa_mapa"), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Tema.TEXTO)


# --- Entrar e sair -----------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if loja == null or not is_instance_valid(loja.jogador) or _passando:
		return
	_conferir -= delta
	if _conferir > 0.0:
		return
	_conferir = 0.25
	if _dia != Jogo.dia:
		_dia = Jogo.dia
		_ver_convite()
		if interior != null:
			interior.novo_dia()
	var p := loja.jogador.global_position
	if visitante != null:
		if interior == null or p.distance_to(interior.global_position) > 40.0:
			_saiu()  # o jogo levou o jogador pra outro canto (outra unidade, Mod Menu)
		return
	var d := p.distance_to((portas[Casa.atual()] as Node3D).global_position)
	if interior == null and d < MONTA:
		_montar_interior()
	elif interior != null and d > SOLTA:
		_soltar_interior()


func _montar_interior() -> void:
	if interior != null and interior.moradia == Casa.atual():
		return
	_soltar_interior()
	interior = InteriorCasa.new()
	add_child(interior)
	interior.global_transform = Transform3D(Basis(), (portas[Casa.atual()] as Node3D).global_position + Vector3.UP * ALTURA_INTERIOR)
	interior.montar(self)


func _soltar_interior() -> void:
	if interior != null:
		interior.queue_free()
		interior = null


func dentro() -> bool:
	return visitante != null


func entrar(j: Jogador) -> void:
	if _passando or visitante != null:
		return
	if j.moto != null:
		loja.moto.descer()
	_passando = true
	_montar_interior()
	_de_onde = Transform3D(Basis(Vector3.UP, j.rotation.y + PI), j.global_position)  # sai olhando pra rua
	var primeira: bool = not Casa.estado()["conheceu"]
	await piscar(func() -> void:
		visitante = j
		_mostrar_cidade(false)
		_por_la_dentro(j))
	_passando = false
	if primeira:
		Casa.estado()["conheceu"] = true
		Casa.estado()["bilhete"] = true
		atualizar()
		Acontecimentos.registrar("casa_nova", {"moradia": Casa.atual(), "nome": Casa.nome(), "primeira": true})
		Eventos.avisar(Dados.t("casa_bem_vindo"), "bom")


func _por_la_dentro(j: Jogador) -> void:
	j.velocity = Vector3.ZERO
	j.global_position = interior.to_global(interior.entrada())
	j.rotation.y = 0.0


func sair(j: Jogador) -> void:
	if _passando or visitante == null:
		return
	_passando = true
	await piscar(func() -> void:
		j.velocity = Vector3.ZERO
		j.global_position = _de_onde.origin
		j.rotation.y = _de_onde.basis.get_euler().y
		_saiu())
	_passando = false
	Jogo.salvar()


func _saiu() -> void:
	visitante = null
	_mostrar_cidade(true)


## Lá dentro não se vê a rua: a cidade não é desenhada (a colisão continua).
func _mostrar_cidade(sim: bool) -> void:
	if loja != null and is_instance_valid(loja.cidade):
		loja.cidade.visible = sim


## Móvel, tinta, caixa ou endereço novo.
func _na_mudanca() -> void:
	if not is_inside_tree():
		return
	atualizar()
	if interior == null:
		return
	if interior.moradia == Casa.atual():
		interior.pintar()
		interior.refazer_moveis()
		interior.refazer_caixas()
		return
	if visitante == null:
		_soltar_interior()
		return
	# mudou de casa de dentro da antiga (pelo computador): acorda na nova, e a rua é a da nova
	var porta := portas[Casa.atual()] as Node3D
	_de_onde = Transform3D(Basis(Vector3.UP, porta.global_rotation.y + PI), porta.to_global(Vector3(0, 0.1, 1.5)))
	_montar_interior()
	_por_la_dentro(visitante)


## Escurece, faz `no_escuro` e clareia, com o jogador parado.
func piscar(no_escuro: Callable, som := "sino_porta", espera := 0.0) -> void:
	loja.jogador.bloqueado = true
	var camada := CanvasLayer.new()
	camada.layer = 90
	var preto := ColorRect.new()
	preto.color = Color(0.13, 0.08, 0.07, 0.0)
	preto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camada.add_child(preto)
	add_child(camada)
	Visuais.tocar(som, -8.0)
	var t := create_tween()
	t.tween_property(preto, "color:a", 1.0, 0.22)
	if espera > 0.0:
		t.tween_interval(espera)
	await t.finished
	no_escuro.call()
	await get_tree().physics_frame
	t = create_tween()
	t.tween_property(preto, "color:a", 0.0, 0.3)
	await t.finished
	camada.queue_free()
	if not loja.tem_tela_aberta():
		loja.jogador.bloqueado = false
