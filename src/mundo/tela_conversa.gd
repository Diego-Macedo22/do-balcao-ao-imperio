class_name TelaConversa
extends TelaBase
## A conversa curta com quem está na rua: o pedido (Aceitar / Agora não) ou o agradecimento com o prêmio.

var id := ""
var quem := ""
var fim := false
var premio := ""
var ao_aceitar := Callable()


func montar() -> void:
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	fechavel = false
	titulo.text = Missoes.nome_de(quem)
	painel.custom_minimum_size = Vector2(800, 0)
	var h := AppKit.linha(conteudo, 22)
	h.add_child(RetratoGente.criar(quem))
	var col := AppKit.coluna(h, 12)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var topo := AppKit.linha(col, 10)
	topo.add_child(PainelReceita.imagem(Missoes.icone(id), 48))
	var nome := AppKit.rot(Missoes.titulo(id), 26, Missoes.cor(id).darkened(0.2))
	nome.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	topo.add_child(nome)
	var fala := AppKit.paragrafo(Dados.t("mv_%s_%s" % [id, "fim" if fim else "pede"]), 24)
	fala.custom_minimum_size.x = 500
	col.add_child(fala)
	var caixa := AppKit.cartao(col, Tema.LANCHONETE_CREME, 12)
	if fim:
		var g := AppKit.linha(caixa, 10)
		g.add_child(PainelReceita.imagem("certo", 34))
		g.add_child(AppKit.rot(premio, 23, AppKit.VERDE))
	else:
		caixa.add_child(AppKit.paragrafo(Missoes.objetivo({"id": id}), 20))
		var g := AppKit.linha(caixa, 8)
		g.add_child(PainelReceita.imagem("moeda", 28))
		g.add_child(AppKit.rot(Missoes.texto_premio(Missoes.def(id)["premio"]), 20, AppKit.VERDE))
	var bts := linha()
	bts.alignment = BoxContainer.ALIGNMENT_CENTER
	if fim:
		AppKit.botao(bts, Dados.t("mv_beleza"), fechar, AppKit.VERDE, Vector2(280, 66), 26).name = "Valeu"
	else:
		AppKit.botao(bts, Dados.t("mv_agora_nao"), fechar, Tema.CREME, Vector2(240, 66), 24).name = "AgoraNao"
		AppKit.botao(bts, Dados.t("mv_aceitar"), _aceitar, AppKit.VERDE, Vector2(280, 66), 26).name = "Aceitar"


func _aceitar() -> void:
	loja.fechar_tela()
	ao_aceitar.call()


func _on_fechar() -> void:
	fechar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		fechar()
