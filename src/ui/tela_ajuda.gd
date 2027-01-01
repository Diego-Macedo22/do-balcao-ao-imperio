class_name TelaAjuda
extends TelaBase
## "Como jogar": as instruções importantes, pra ler de novo quando precisar (pausa, tecla H ou F1).
## Cada assunto responde o mesmo: o que fazer, onde, como e como saber que deu certo. Onde dá, "Me mostre" fecha a
## tela e acende a seta em cima do lugar (Dicas.guiar).
##
## Assunto novo: uma linha em ASSUNTOS e os textos ajuda_<id>, _oque, _onde, _como (e _como_toque) e _certo.

const ASSUNTOS := [["controles", "camera_primeira"], ["atender", "bloquinho"], ["fogo", "acao_chapa"], ["montar", "hamburguer"], ["estacoes", "chapeu_chef"],
	["minijogos", "acao_mexer"], ["bebida", "refrigerante"], ["limpeza", "vassoura"], ["estoque", "estoque_cheio"], ["obra", "paleta"],
	["crescer", "estrela_xp"], ["cidade", "icone_mapa"]]
const SO_COZINHA := ["estacoes"]  # o chapéu de chef e os pratos do mundo não dizem nada pra quem não cozinha
const LINHAS := [["oque", "novo"], ["onde", "seta_baixo"], ["como", "mao_gesto"], ["certo", "certo"]]

static var abertas := 0  # quantas vezes foi aberta (a dica que fala dela confere)
static var _ultimo := "atender"  # reabre onde estava

var _voltar_pausa := false
var _detalhe: VBoxContainer
var _botoes: Dictionary = {}


func vindo_da_pausa() -> TelaAjuda:
	_voltar_pausa = true
	return self


func montar() -> void:
	abertas += 1
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	titulo.text = Dados.t("ajuda_titulo")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	conteudo.add_child(h)
	var lista := GridContainer.new()
	lista.columns = 2
	lista.add_theme_constant_override("h_separation", 8)
	lista.add_theme_constant_override("v_separation", 8)
	h.add_child(lista)
	for a in ASSUNTOS:
		if a[0] in SO_COZINHA and Negocio.atual().eh_varejo():
			continue
		var b := Tema.botao(Dados.t("ajuda_" + a[0]), _mostrar.bind(a[0]), Vector2(232, 66))
		b.name = "Assunto_" + a[0]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		Tema.letra(b, 19)
		Tema.por_icone(b, a[1], 40)
		lista.add_child(b)
		_botoes[a[0]] = b
	_detalhe = VBoxContainer.new()
	_detalhe.add_theme_constant_override("separation", 12)
	_detalhe.custom_minimum_size = Vector2(600, 430)
	h.add_child(_detalhe)
	var pe := HBoxContainer.new()
	pe.alignment = BoxContainer.ALIGNMENT_CENTER
	pe.add_theme_constant_override("separation", 16)
	conteudo.add_child(pe)
	var rever := Tema.botao(Dados.t("ajuda_rever"), func(): pass, Vector2(380, 60))
	rever.name = "ReverDicas"
	rever.pressed.connect(func():
		Jogo.dicas_vistas = {}
		Jogo.aulas_obra = {}
		Jogo.gestos_vistos = {}
		Jogo.dicas_ligadas = true
		if loja.dicas != null:
			loja.dicas.recomecar()
		rever.text = "✔ " + Dados.t("ajuda_rever_ok")
		rever.disabled = true)
	pe.add_child(rever)
	if not Escola.pra_rever(loja).is_empty() and is_instance_valid(loja.bancada) and not Negocio.atual().eh_varejo():
		var aulas := Tema.botao(Dados.t("aulas_botao"), _aulas, Vector2(300, 60))
		aulas.name = "AulasFamilia"
		pe.add_child(aulas)
	var ok := Tema.botao(Dados.t("menu_voltar"), _on_fechar, Vector2(260, 60))
	ok.name = "Voltar"
	Tema.pintar_botao(ok, Tema.DESTAQUE)
	pe.add_child(ok)
	_mostrar(_ultimo if _botoes.has(_ultimo) else "atender")


func _mostrar(id: String) -> void:
	_ultimo = id
	for a in _botoes:
		Tema.pintar_botao(_botoes[a], Tema.DESTAQUE if a == id else Tema.CREME)
	for f in _detalhe.get_children():
		_detalhe.remove_child(f)
		f.queue_free()
	_detalhe.add_child(Tema.titulo(Dados.t("ajuda_" + id), 30))
	for l in LINHAS:
		var chave := "ajuda_%s_%s" % [id, l[0]]
		if Jogo.usar_toque() and Dados.textos.has(chave + "_toque"):
			chave += "_toque"
		if not Dados.textos.has(chave):
			continue
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		_detalhe.add_child(h)
		var ic := PainelReceita.imagem(l[1], 46)
		ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(ic)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(Tema.rotulo(Dados.t("ajuda_linha_" + l[0]), 17, Tema.DESTAQUE.darkened(0.2)))
		v.add_child(Tema.rotulo(Dados.t(chave), 21))
	if id == "obra" and loja.motivo_obra() == "":
		var aulas := Tema.botao(Dados.t("ajuda_aulas_obra"), func():
			fechar()
			if loja.modo_obra != null or loja.abrir_obra():
				loja.modo_obra.tutorial.abrir_lista(), Vector2(360, 60))
		aulas.name = "AulasObra"
		aulas.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		Tema.por_icone(aulas, "obra_aulas", 40)
		_detalhe.add_child(aulas)
	var alvo: Variant = Dicas.lugar_de(loja, id)
	if alvo != null and Jogo.fase != "balanco":
		var b := Tema.botao(Dados.t("ajuda_mostrar"), _me_mostre.bind(id), Vector2(300, 60))
		b.name = "MeMostre"
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		Tema.por_icone(b, "seta_baixo", 36)
		_detalhe.add_child(b)
	_encaixar.call_deferred()


## Refazer uma aula: a visita volta assim que a loja estiver aberta e vazia (Loja.aula_pedida).
func _aulas() -> void:
	for a in _botoes:
		Tema.pintar_botao(_botoes[a], Tema.CREME)
	for f in _detalhe.get_children():
		_detalhe.remove_child(f)
		f.queue_free()
	_detalhe.add_child(Tema.titulo(Dados.t("aulas_titulo"), 30))
	for id: String in Escola.pra_rever(loja):
		var b := Tema.botao("%s  ·  %s" % [Dados.t("aula_fam_" + id), Escola.nome(id)], func():
			if not Escola.da_pra_servir(id, loja):  # sem ingrediente ela nunca começaria
				Eventos.avisar(Dados.t("aulas_falta", {"nome": Escola.nome(id)}), "ruim")
				return
			loja.aula_pedida = id
			Eventos.avisar(Dados.t("aulas_vem", {"nome": Escola.nome(id)}))
			fechar(), Vector2(560, 58))
		b.name = "Aula_" + id
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.icon = Escola.retrato(id)
		b.expand_icon = true
		b.disabled = loja.professor() != null
		_detalhe.add_child(b)
	_encaixar.call_deferred()


func _me_mostre(id: String) -> void:
	loja.dicas.guiar(id)
	fechar()


func _on_fechar() -> void:
	if _voltar_pausa:
		loja.abrir_pausa()
	else:
		fechar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa") or event.is_action_pressed("ajuda"):
		get_viewport().set_input_as_handled()
		_on_fechar()


func _exit_tree() -> void:
	if loja == null or not loja.tem_tela_aberta() or loja._tela_aberta == self:
		get_tree().paused = false
