class_name TelaComputador
extends TelaBase
## Computador da loja, em abas: estoque (caixas vão pra geladeira), móveis (chegam de caminhão) e equipe.

var _rng := RandomNumberGenerator.new()
var _candidato: Dictionary = {}
var _linhas: Dictionary = {}
var _area_equipe: VBoxContainer
var _area: VBoxContainer
var _aba := "estoque"
var _rotulo_a_caminho: Label
var aba_inicial := "estoque"


func montar() -> void:
	_rng.randomize()
	titulo.text = Dados.t("pc_titulo")
	painel.custom_minimum_size = Vector2(900, 0)
	var abas := linha()
	abas.alignment = BoxContainer.ALIGNMENT_CENTER
	for aba in ["estoque", "moveis", "equipe"]:
		var b := Tema.botao(Dados.t("pc_aba_" + aba), _mostrar_aba.bind(aba), Vector2(220, 56))
		b.name = "Aba_" + aba
		abas.add_child(b)
	_area = VBoxContainer.new()
	_area.add_theme_constant_override("separation", 10)
	_area.custom_minimum_size = Vector2(0, 380)
	conteudo.add_child(_area)
	var baixo := linha()
	baixo.alignment = BoxContainer.ALIGNMENT_CENTER
	baixo.add_child(Tema.botao(Dados.t("pc_fechar"), fechar, Vector2(240, 64)))
	_mostrar_aba(aba_inicial)


func _mostrar_aba(aba: String) -> void:
	_aba = aba
	_linhas.clear()
	_rotulo_a_caminho = null
	for filho in _area.get_children():
		filho.queue_free()
	match aba:
		"estoque": _montar_estoque()
		"moveis": _montar_moveis()
		"equipe":
			_area_equipe = VBoxContainer.new()
			_area_equipe.add_theme_constant_override("separation", 10)
			_area.add_child(_area_equipe)
			_montar_equipe()


func _montar_estoque() -> void:
	var grade := _grade()
	for ing in Dados.ramo(Jogo.ramo).get("ingredientes", []):
		var l := Tema.rotulo("", 22)
		l.custom_minimum_size = Vector2(520, 0)
		grade.add_child(l)
		var custo := float(Dados.produtos[ing].get("custo_caixa", 0))
		grade.add_child(Tema.botao(Dados.t("pc_comprar", {"custo": "%.0f" % custo}),
			func(): Jogo.comprar_caixa(ing), Vector2(200, 56)))
		_linhas[ing] = l


const GRUPOS_MOVEIS := ["cozinha", "salao", "decoracao"]


func _montar_moveis() -> void:
	_area.add_child(Tema.rotulo(Dados.t("pc_moveis_dica"), 20, Color(Tema.TEXTO, 0.7)))
	# muitas peças (estilo catálogo): seções por grupo, do mais barato ao mais caro, com rolagem
	var rolagem := ScrollContainer.new()
	rolagem.custom_minimum_size = Vector2(0, 420)
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_area.add_child(rolagem)
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 10)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(lista)
	var pecas: Dictionary = Dados.construcao.get("pecas", {})
	for grupo in GRUPOS_MOVEIS:
		var ids: Array = pecas.keys().filter(func(i): return pecas[i].has("preco") and str(pecas[i].get("grupo", "salao")) == grupo)
		if ids.is_empty():
			continue
		ids.sort_custom(func(a, b): return float(pecas[a]["preco"]) < float(pecas[b]["preco"]))
		lista.add_child(Tema.rotulo(Dados.t("pc_grupo_" + grupo), 26, Tema.DESTAQUE))
		var grade := GridContainer.new()
		grade.columns = 2
		grade.add_theme_constant_override("h_separation", 20)
		grade.add_theme_constant_override("v_separation", 8)
		lista.add_child(grade)
		for id in ids:
			var l := Tema.rotulo(loja.construcao.nome_peca(id), 24)
			l.custom_minimum_size = Vector2(520, 0)
			grade.add_child(l)
			var b := Tema.botao(Dados.t("pc_encomendar", {"preco": "%.0f" % float(pecas[id]["preco"])}),
				func(): loja.entregas.encomendar(id), Vector2(200, 56))
			b.name = "Comprar_" + id
			grade.add_child(b)
	_rotulo_a_caminho = Tema.rotulo("", 22, Tema.DESTAQUE)
	_area.add_child(_rotulo_a_caminho)


func _grade() -> GridContainer:
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 20)
	grade.add_theme_constant_override("v_separation", 8)
	_area.add_child(grade)
	return grade


func _montar_equipe() -> void:
	for filho in _area_equipe.get_children():
		filho.queue_free()
	if not Jogo.funcionarios.is_empty():
		for f in Jogo.funcionarios:
			_area_equipe.add_child(Tema.rotulo(Dados.t("pc_ja_tem_funcionario",
				{"nome": f["nome"], "trait": Dados.t("trait_" + str(f["trait"]))}), 22))
		return
	var dia_libera := int(Dados.cfg("dia_libera_contratacao", 2))
	if Jogo.dia < dia_libera:
		_area_equipe.add_child(Tema.rotulo(Dados.t("pc_contratacao_bloqueada", {"dia": dia_libera}), 22, Color(Tema.TEXTO, 0.6)))
		return
	if _candidato.is_empty():
		_area_equipe.add_child(Tema.botao(Dados.t("pc_contratar"), _novo_candidato, Vector2(360, 64)))
		return
	_area_equipe.add_child(Tema.rotulo(Dados.t("pc_candidato", {
		"nome": _candidato["nome"], "trait": Dados.t("trait_" + str(_candidato["trait"])),
		"salario": "%.0f" % float(_candidato["salario"])}), 24, Tema.LANCHONETE_CREME))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.add_child(Tema.botao(Dados.t("pc_contratar_botao"), _contratar, Vector2(240, 64)))
	h.add_child(Tema.botao(Dados.t("pc_outro_candidato"), _novo_candidato, Vector2(280, 64)))
	_area_equipe.add_child(h)


func _novo_candidato() -> void:
	_candidato = Jogo.gerar_candidato(_rng)
	_montar_equipe()


func _contratar() -> void:
	var c := _candidato
	Jogo.contratar(c)
	_candidato = {}
	var popup := TelaEvento.new()
	popup.loja = loja
	popup.texto_titulo = Dados.t("evento_contratou_titulo")
	popup.texto = Dados.t("evento_contratou", {"nome": c["nome"]})
	loja.abrir_tela(popup)
	Visuais.tocar("contratou")


func _process(_delta: float) -> void:
	if _rotulo_a_caminho != null:
		var n := Jogo.encomendas.size()
		_rotulo_a_caminho.text = Dados.t("pc_a_caminho", {"n": n}) if n > 0 else ""
	for ing in _linhas:
		(_linhas[ing] as Label).text = Dados.t("pc_linha_estoque", {"ing": Dados.nome_ingrediente(ing),
			"est": int(Jogo.estoque_estacao.get(ing, 0)), "res": int(Jogo.estoque_reserva.get(ing, 0))})


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		fechar()
