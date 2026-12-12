class_name TelaComputador
extends TelaBase
## Computador da loja: comprar caixas de estoque (vão pra geladeira) e contratar.

var _rng := RandomNumberGenerator.new()
var _candidato: Dictionary = {}
var _linhas: Dictionary = {}
var _area_equipe: VBoxContainer


func montar() -> void:
	_rng.randomize()
	titulo.text = Dados.t("pc_titulo")
	painel.custom_minimum_size = Vector2(900, 0)
	conteudo.add_child(Tema.rotulo(Dados.t("pc_estoque"), 26, Tema.DESTAQUE))
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 20)
	grade.add_theme_constant_override("v_separation", 8)
	conteudo.add_child(grade)
	for ing in Dados.ramo(Jogo.ramo).get("ingredientes", []):
		var l := Tema.rotulo("", 22)
		l.custom_minimum_size = Vector2(520, 0)
		grade.add_child(l)
		var custo := float(Dados.produtos[ing].get("custo_caixa", 0))
		grade.add_child(Tema.botao(Dados.t("pc_comprar", {"custo": "%.0f" % custo}),
			func(): Jogo.comprar_caixa(ing), Vector2(200, 56)))
		_linhas[ing] = l
	conteudo.add_child(HSeparator.new())
	_area_equipe = VBoxContainer.new()
	_area_equipe.add_theme_constant_override("separation", 10)
	conteudo.add_child(_area_equipe)
	_montar_equipe()
	var baixo := linha()
	baixo.alignment = BoxContainer.ALIGNMENT_CENTER
	baixo.add_child(Tema.botao(Dados.t("pc_fechar"), fechar, Vector2(240, 64)))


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
	for ing in _linhas:
		(_linhas[ing] as Label).text = Dados.t("pc_linha_estoque", {"ing": Dados.nome_ingrediente(ing),
			"est": int(Jogo.estoque_estacao.get(ing, 0)), "res": int(Jogo.estoque_reserva.get(ing, 0))})


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		fechar()
