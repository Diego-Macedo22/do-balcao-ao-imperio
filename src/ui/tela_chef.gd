class_name TelaChef
extends TelaBase
## Estação do Chef: escolhe o prato, joga os passos dele (um MiniJogo de cada vez, no PalcoMini) e serve.
## Fechar no meio guarda o prato na estação; reabrir continua do mesmo passo.

const ICONE_PASSO := {"panela": "tigela_sopa", "mexer": "acao_mexer", "concha": "acao_servir", "sal": "acao_sacudir", "verde": "cheiro_verde",
	"grelha": "acao_fogao", "crocante": "acao_fogao", "empratar": "prato_raso", "sacudir": "acao_sacudir",
	"espalhar": "acao_espalhar", "enrolar": "acao_enrolar", "fatiar": "acao_cortar", "moldar": "acao_moldar", "empanar": "acao_empanar",
	"fritar": "acao_fritar", "virar": "acao_fogao", "dourar": "acao_fogao", "cozer": "acao_cozer", "saltear": "acao_wok", "ninho": "acao_garfo",
	"polvilhar": "acao_sacudir", "ralar": "acao_ralar", "macarico": "acao_macarico", "dobrar": "acao_dobrar", "pregas": "acao_pregas", "abafar": "acao_abafar", "servir": "acao_servir", "espremer": "acao_espremer",
	"camadas": "acao_camadas", "regar": "acao_regar", "descascar": "camarao_casca", "brasa": "acao_fogao", "coco": "coco_verde",
	"macerar": "acao_moldar", "bater": "acao_sacudir", "camadas_copo": "acao_regar", "decorar": "acao_mexer",
	"chope": "acao_servir", "dosar": "acao_regar", "pincelar": "acao_espalhar", "martelar": "caranguejo", "abanar": "acao_abafar"}

var estacao: EstacaoChef
var palco: PalcoMini
var _ui: Dictionary = {}
var _indice := 0
var _sem_pedido: Pedido  # prato que ninguém pediu: o painel mostra a receita dele mesmo
var _lista: HFlowContainer
var _bt_servir: Button
var _bt_lixo: Button
var _camera: Camera3D  # a do jogador: é pra ela que tudo volta


func montar() -> void:
	titulo.text = ""
	_fundo.color = Color(0, 0, 0, 0.0)
	esconder_painel()
	_ui = LayoutBancada.criar(self, estacao, false)
	(_ui["receita"] as PainelReceita).trocar.connect(func(d): _indice += d)
	var lado: VBoxContainer = _ui["lado"]
	_bt_lixo = LayoutBancada.acao(Dados.t("montagem_lixo"), _on_lixo, Color(), lado, "acao_lixo")
	_bt_servir = LayoutBancada.acao(Dados.t("chef_servir"), _on_servir, Tema.SUCESSO.darkened(0.15), lado, "acao_servir")
	_lista = HFlowContainer.new()
	_lista.name = "Pratos"
	_lista.alignment = FlowContainer.ALIGNMENT_CENTER
	_lista.add_theme_constant_override("h_separation", 10)
	_lista.add_theme_constant_override("v_separation", 10)
	_lista.anchor_left = 0.0
	_lista.anchor_right = 1.0
	_lista.anchor_top = 1.0
	_lista.anchor_bottom = 1.0
	_lista.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_lista.offset_left = PainelReceita.LARGURA + 30.0
	_lista.offset_right = -20.0
	_lista.offset_bottom = -16.0
	_lista.offset_top = -16.0
	_lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lista)


func _ready() -> void:
	super._ready()
	_camera = PalcoMini.de_verdade(get_viewport().get_camera_3d())
	if loja != null and loja.hud != null:
		loja.hud.mostrar_tickets(false)
	estacao.mostrar_cena(false)
	_seguir()


func _tickets() -> Array:
	var lista: Array = loja.tickets.filter(func(p): return PratosChef.estacao_da_receita(p.receita) == estacao.id_peca)
	if not estacao.preparo.is_empty():  # no meio de um prato: o painel fica no pedido dele
		var dele := lista.filter(func(p): return p.receita == estacao.preparo["receita"])
		if not dele.is_empty():
			return dele
		if _sem_pedido == null or _sem_pedido.receita != estacao.preparo["receita"]:
			_sem_pedido = Pedido.new()
			_sem_pedido.receita = estacao.preparo["receita"]
		return [_sem_pedido]
	return lista


## Põe na tela o que vem agora: escolher, o próximo passo ou o prato pronto.
func _seguir() -> void:
	var mini: MiniJogo
	var passo := estacao.passo_atual()
	estacao.mostrar_cena(passo == "")
	if passo == "":
		mini = MiniVitrine.new()
		mini.pronto = not estacao.preparo.is_empty()
	else:
		mini = mini_do_passo(passo)
		mini.passo = passo
		mini.cfg = PratosMundo.cfg(estacao.preparo["receita"], passo)
		if passo == "empratar" and mini.cfg.has("servir"):
			mini.free()
			mini = MiniServir.new()
			mini.passo = passo
			mini.cfg = PratosMundo.cfg(estacao.preparo["receita"], passo)
		if mini is MiniTemperar:
			mini.verde = passo == "verde"
		elif mini is MiniGrelha:
			mini.ing = "bife" if estacao.preparo["tipo"] == "pf" else "tilapia"
	_trocar_palco(mini)
	_montar_lista()


static func mini_do_passo(passo: String) -> MiniJogo:
	match passo:
		"panela": return MiniPanela.new()
		"mexer": return MiniMexer.new()
		"concha": return MiniConcha.new()
		"sal", "verde": return MiniTemperar.new()
		"grelha": return MiniGrelha.new()
		"crocante": return MiniCrocante.new()
		"empratar": return MiniEmpratar.new()
		"sacudir": return MiniSacudir.new()
		"espalhar": return MiniEspalhar.new()
		"enrolar": return MiniEnrolar.new()
		"fatiar": return MiniFatiar.new()
		"moldar": return MiniMoldar.new()
		"empanar": return MiniEmpanar.new()
		"fritar", "virar", "dourar": return MiniFritar.new()
		"cozer": return MiniCozer.new()
		"saltear": return MiniSaltear.new()
		"ninho": return MiniMexer.new()
		"polvilhar", "ralar": return MiniPolvilhar.new()
		"macarico": return MiniMacarico.new()
		"dobrar": return MiniDobrar.new()
		"espremer": return MiniEspremer.new()
		"camadas": return MiniCamadas.new()
		"regar": return MiniRegar.new()
		"servir": return MiniServir.new()
		"descascar": return MiniDescascar.new()
		"brasa": return MiniBrasa.new()
		"coco": return MiniCoco.new()
		"macerar": return MiniMacerar.new()
		"bater": return MiniBater.new()
		"camadas_copo": return MiniCamadasCopo.new()
		"decorar": return MiniDecorar.new()
		"chope": return MiniChope.new()
		"dosar": return MiniDosar.new()
		"pincelar": return MiniPincelar.new()
		"martelar": return MiniMartelar.new()
		"abanar": return MiniAbanar.new()
		"pregas": return MiniPregas.new()
		"abafar": return MiniAbafar.new()
	return MiniVitrine.new()


func _trocar_palco(mini: MiniJogo) -> void:
	var velho := palco
	palco = PalcoMini.new()
	palco.volta = _camera if is_instance_valid(_camera) else null
	palco.iniciar(self, _ui, estacao, mini)
	if velho != null:
		velho.sair()
	palco.acabou.connect(_passou)


func _passou(nota: String) -> void:
	if _fechando:
		return
	estacao.passar(nota)
	_seguir()


# --- Escolher o prato --------------------------------------------------------------------------

func _montar_lista() -> void:
	for f in _lista.get_children():
		f.queue_free()
	_lista.visible = estacao.preparo.is_empty()
	if not _lista.visible:
		return
	var pedidos := loja.tickets.map(func(p): return p.receita)
	var ids: Array = Dados.ramo(Jogo.ramo).get("cardapio", {}).keys().filter(func(i): return PratosChef.estacao_da_receita(i) == estacao.id_peca)
	# o sem álcool de um drink só entra na lista quando alguém pede (ou quando o par dele está desligado)
	ids = ids.filter(func(i): return pedidos.has(i) or not (Dados.ramo(Jogo.ramo)["cardapio"][i].has("par_de") and Bebidas.alcool_liberado()))
	ids.sort_custom(func(a, b): return int(pedidos.has(a)) > int(pedidos.has(b)))
	var muitos := ids.size() > 9
	for id in ids:
		var falta := estacao.falta(id)
		var quantos := pedidos.count(id)
		var b := Tema.botao(Dados.nome_receita(id) + ("" if quantos == 0 else " (%d)" % quantos) + ("" if falta == "" else "\n" + falta),
			_escolher.bind(id), Vector2(222, 74) if muitos else Vector2(264, 84))
		Tema.letra(b, (17 if muitos else 19) if falta == "" else 16)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		Tema.por_icone(b, "prato_" + id, 50 if muitos else 62)
		b.disabled = falta != ""
		if quantos > 0 and falta == "":
			Tema.pintar_botao(b, Tema.DESTAQUE)
		_lista.add_child(b)


func _escolher(id: String) -> void:
	if estacao.comecar(id):
		_seguir()


func _process(_delta: float) -> void:
	if estacao == null or not is_instance_valid(estacao):
		return
	var t := _tickets()
	_indice = posmod(_indice, maxi(t.size(), 1))
	(_ui["receita"] as PainelReceita).atualizar(t[_indice] if not t.is_empty() else null, t.size())
	var pronto := estacao.pode_servir()
	_bt_servir.visible = pronto
	_bt_servir.disabled = not (loja.jogador.mao_vazia() or loja.jogador.bandeja_com_espaco())
	_bt_lixo.visible = pronto


func _on_lixo() -> void:
	estacao.descartar()
	Visuais.tocar("lixo", -6.0)
	_seguir()


func _on_servir() -> void:
	var lanche := estacao.servir()
	if lanche.is_empty():
		return
	lanche["do_jogador"] = true
	loja.jogador.receber_lanche(lanche)
	Visuais.tocar("pedido_entregue", -8.0)
	fechar()


# --- Entrada e saída -----------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if palco != null and not _fechando and palco.entrada(event):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		fechar()


func fechar() -> void:
	_guardar()
	super.fechar()


func _guardar() -> void:
	if loja != null and is_instance_valid(loja) and loja.hud != null:
		loja.hud.mostrar_tickets(true)
	if palco != null and is_instance_valid(palco):
		palco.sair()
	palco = null
	if is_instance_valid(estacao):
		estacao.mostrar_cena(true)
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _exit_tree() -> void:
	_guardar()
