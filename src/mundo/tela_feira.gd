class_name TelaFeira
extends TelaBase
## As três ofertas da barraca da calçada (evento "feira").

var feira: EventoVivo
var _linha: HBoxContainer


func montar() -> void:
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	titulo.text = Dados.t("mv_ev_feira")
	painel.custom_minimum_size = Vector2(800, 0)
	_linha = linha()
	_mostrar()


func _mostrar() -> void:
	for c in _linha.get_children():
		_linha.remove_child(c)
		c.queue_free()
	for i in feira.ofertas.size():
		var o: Dictionary = feira.ofertas[i]
		var col := AppKit.cartao(_linha)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.custom_minimum_size.x = 210
		var img := PainelReceita.imagem(str(o["icone"]), 96)
		img.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(img)
		for par in [[str(o["nome"]), 21, Tema.TEXTO], [Dados.t("mv_ev_feira_un", {"n": int(o["n"])}), 17, Tema.fraco(0.75)],
				[Dados.t("mv_ev_feira_antes", {"v": Dados.reais(float(o["cheio"]))}), 17, Tema.fraco(0.75)]]:
			var l := AppKit.paragrafo(par[0], par[1], par[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(l)
		var b := AppKit.botao(col, Dados.t("mv_ev_feira_levou") if o["levou"] else Dados.t("mv_ev_feira_comprar", {"v": Dados.reais(float(o["preco"]))}), _comprar.bind(i), AppKit.VERDE, Vector2(200, 60), 19)
		b.disabled = bool(o["levou"]) or Jogo.dinheiro < float(o["preco"])


func _comprar(i: int) -> void:
	if feira.comprar(i):
		_mostrar()


func _on_fechar() -> void:
	fechar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		fechar()
