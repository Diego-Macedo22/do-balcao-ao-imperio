class_name TelaVisuais
extends TelaBase
## Lista para a Marin: arquivos de arte que o código procurou e não achou (CONTRATO.md, seção 3).


func montar() -> void:
	var lista: Array = Visuais.faltando.keys()
	lista.sort()
	titulo.text = Dados.t("visuais_titulo", {"n": lista.size()})
	painel.custom_minimum_size = Vector2(900, 560)
	conteudo.add_child(Tema.rotulo(Dados.t("visuais_dica"), 20, Color(Tema.TEXTO, 0.75)))
	var rolagem := ScrollContainer.new()
	rolagem.custom_minimum_size = Vector2(860, 400)
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	conteudo.add_child(rolagem)
	var texto := Tema.rotulo("\n".join(lista.map(func(c): return str(c).trim_prefix("res://"))) if not lista.is_empty()
		else Dados.t("visuais_nenhum"), 20, Tema.LANCHONETE_CREME)
	texto.custom_minimum_size = Vector2(840, 0)
	rolagem.add_child(texto)
	var h := linha()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(Tema.botao(Dados.t("pc_fechar"), fechar, Vector2(240, 64)))
	print("Visuais faltando:\n  " + "\n  ".join(lista))
