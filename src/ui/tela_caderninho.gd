class_name TelaCaderninho
extends TelaBase
## O caderninho do balcão: uma página por freguês (vínculo, dívida, o de sempre, o que já aconteceu) e a
## página da rua (fama da casa, o que andam dizendo, lembranças). Só leitura; tudo vem do Bairro.
## Abre no caderninho do lado do caixa, na pausa ou na tecla B. O jogo fica pausado.

const RUA := "_rua"
const ALTURA := 380.0

var foco := ""
var da_pausa := false
var _lista: VBoxContainer
var _pagina: VBoxContainer
var _botoes := {}


func montar() -> void:
	titulo.text = Dados.t("caderninho_titulo")
	if ResourceLoader.exists("res://assets/ui/livro_receitas_fundo.png"):
		var papel := StyleBoxTexture.new()
		papel.texture = load("res://assets/ui/livro_receitas_fundo.png")
		papel.set_texture_margin_all(48)
		papel.set_content_margin_all(44)
		papel.content_margin_left = 66  # dentro da moldura desenhada no papel
		papel.content_margin_right = 66
		papel.content_margin_bottom = 68
		painel.add_theme_stylebox_override("panel", papel)
	conteudo.add_child(abas(self, da_pausa))
	var corpo := HBoxContainer.new()
	corpo.add_theme_constant_override("separation", 26)
	conteudo.add_child(corpo)
	_lista = _rolagem(corpo, 330.0)
	_pagina = _rolagem(corpo, 720.0)
	_pagina.add_theme_constant_override("separation", 9)
	_aba(RUA, Dados.t("caderninho_rua"), null)
	for id in conhecidos():
		_aba(id, Bairro.nome(id), Bairro.retrato(id))
	var faltam := ClientesFixos.lista().filter(func(f): return not Jogo.fixos.has(str(f["id"]))).size()
	if faltam > 0:
		_lista.add_child(Tema.rotulo(Dados.t("caderninho_faltam", {"n": faltam}), 20, Color(Tema.TEXTO, 0.65)))
	mostrar(foco if _botoes.has(foco) else RUA)
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS


## As duas abas do livro do balcão: receitas e fregueses.
static func abas(tela: TelaBase, da_pausa_: bool) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.name = "Abas"
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	var aqui := tela is TelaCaderninho
	var r := Tema.botao(Dados.t("livro_receitas"), func():
		if aqui:
			tela.loja.abrir_receitas(da_pausa_), Vector2(230, 80))
	var f := Tema.botao(Dados.t("livro_fregueses"), func():
		if not aqui:
			tela.loja.abrir_caderninho("", da_pausa_), Vector2(230, 80))
	Tema.pintar_botao(f if aqui else r, Tema.DESTAQUE)
	h.add_child(r)
	h.add_child(f)
	return h


## Quem já tem página: conhecidos com nome. Quem deve vem primeiro, depois os mais chegados.
static func conhecidos() -> Array:
	var ids: Array = []
	for f in ClientesFixos.lista() + Bairro.fregueses(false):
		if Jogo.fixos.has(str(f["id"])):
			ids.append(str(f["id"]))
	ids.sort_custom(func(a, b):
		var da := float(Bairro.pessoa(a).get("deve", 0.0)) > 0.0
		var db := float(Bairro.pessoa(b).get("deve", 0.0)) > 0.0
		return da if da != db else Bairro.vinculo(a) > Bairro.vinculo(b))
	return ids


func _rolagem(pai: Control, largura: float) -> VBoxContainer:
	var r := ScrollContainer.new()
	r.custom_minimum_size = Vector2(largura, ALTURA)
	r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pai.add_child(r)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	r.add_child(v)
	return v


func _aba(id: String, nome: String, foto: Texture2D) -> void:
	var b := Tema.botao(nome, mostrar.bind(id), Vector2(310, 80))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if foto != null:
		b.icon = foto
		b.add_theme_constant_override("icon_max_width", 48)
	if id != RUA and float(Bairro.pessoa(id).get("deve", 0.0)) > 0.0:
		b.text += "  · R$ " + Dados.reais(float(Bairro.pessoa(id)["deve"]))
	_botoes[id] = b
	_lista.add_child(b)


func mostrar(id: String) -> void:
	for k in _botoes:
		Tema.pintar_botao(_botoes[k], Color("#F2B872") if k == id else Tema.CREME)
	for f in _pagina.get_children():
		_pagina.remove_child(f)
		f.queue_free()
	if id == RUA:
		_pagina_da_rua()
	else:
		_pagina_da_pessoa(id)


func _texto(t: String, tam := 21, cor := Tema.TEXTO) -> Label:
	var l := Tema.rotulo(t, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 690
	_pagina.add_child(l)
	return l


func _pagina_da_pessoa(id: String) -> void:
	var p := Bairro.pessoa(id)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 20)
	_pagina.add_child(topo)
	topo.add_child(TelaConversa.retrato_moldura(Bairro.retrato(id), 150.0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(v)
	v.add_child(Tema.titulo(Bairro.nome(id), 34))
	var d := Bairro.degrau(id)
	v.add_child(Tema.rotulo("♥".repeat(d + 1) + "♡".repeat(4 - d) + "   " + Bairro.nome_degrau(d), 23, Tema.DESTAQUE))
	v.add_child(Tema.rotulo(Dados.t("caderninho_visitas", {"n": int(Jogo.fixos.get(id, {}).get("visitas", 0)),
		"dia": int(Jogo.fixos.get(id, {}).get("dia", 0))}), 19, Color(Tema.TEXTO, 0.75)))
	if d < 4:
		v.add_child(Tema.rotulo(Dados.t("caderninho_proximo_%d" % (d + 1)), 20, Color(Tema.TEXTO, 0.75)))
	var deve := float(p.get("deve", 0.0))
	if deve > 0.0:
		_texto(Dados.t("caderninho_deve", {"valor": Dados.reais(deve), "dia": int(p.get("desde", 0))}), 24, Tema.ALERTA)
	var c: Dictionary = p.get("pedido", {})
	if not c.is_empty():
		var q := Pedido.new()
		q.receita = str(c["receita"])
		q.sem = c.get("sem", [])
		q.fritas = bool(c.get("fritas", false))
		q.bebida = str(c.get("bebida", ""))
		_texto(Dados.t("caderninho_sempre", {"pedido": q.resumo()}), 21)
	_texto(Dados.t("caderninho_historia"), 21, Tema.DESTAQUE)
	var fatos: Array = p.get("fatos", [])
	if fatos.is_empty():
		_texto(Dados.t("caderninho_sem_historia"), 19, Color(Tema.TEXTO, 0.65))
	for i in range(fatos.size() - 1, -1, -1):
		_texto(Dados.t("caderninho_fato", {"dia": int(fatos[i]["dia"]), "t": str(fatos[i]["t"])}), 20)


func _pagina_da_rua() -> void:
	var titulo_fama := str(Bairro.dados_fama().get("nome", Dados.t("caderninho_sem_fama")))
	_pagina.add_child(Tema.titulo(titulo_fama, 34))
	_texto(str(Bairro.dados_fama().get("desc", Dados.t("caderninho_fama_dica"))), 20)
	for k in ["rapida", "caprichada", "coracao", "barata"]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		var n := Tema.rotulo(Dados.t("fama_eixo_" + k), 19)
		n.custom_minimum_size.x = 250
		h.add_child(n)
		var barra := ProgressBar.new()
		barra.show_percentage = false
		barra.custom_minimum_size = Vector2(400, 18)
		barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		barra.value = float(Bairro.estado()["fama"].get(k, 0.0))
		h.add_child(barra)
		_pagina.add_child(h)
	var na_rua := Bairro.total_na_rua()
	if na_rua > 0.0:
		_texto(Dados.t("caderninho_na_rua", {"valor": Dados.reais(na_rua), "n": Bairro.devedores().size()}), 22, Tema.ALERTA)
	_secao("caderninho_dizem", Bairro.boatos_de(Jogo.dia).map(func(b): return str(b["t"])), "caderninho_ninguem_diz")
	_secao("caderninho_marcado", Bairro.previsao(Jogo.dia).filter(func(p): return str(p["id"]) != "").map(func(p): return str(p["t"])), "")
	_secao("caderninho_mural", (Bairro.estado()["mural"] as Array).map(func(m):
		return Dados.t("caderninho_fato", {"dia": int(m["dia"]), "t": str(m["t"])})), "caderninho_mural_vazio")


func _secao(chave: String, linhas: Array, vazio: String) -> void:
	if linhas.is_empty() and vazio == "":
		return
	_texto(Dados.t(chave), 21, Tema.DESTAQUE)
	if linhas.is_empty():
		_texto(Dados.t(vazio), 19, Color(Tema.TEXTO, 0.65))
	for l in linhas:
		_texto("•  " + str(l), 20)


func _on_fechar() -> void:
	if da_pausa:
		loja.abrir_pausa()
	else:
		fechar()


func _exit_tree() -> void:
	if loja == null or not loja.tem_tela_aberta() or loja._tela_aberta == self:
		get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa") or event.is_action_pressed("caderninho"):
		get_viewport().set_input_as_handled()
		_on_fechar()
