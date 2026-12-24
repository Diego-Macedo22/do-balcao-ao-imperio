class_name TelaReceitas
extends TelaBase
## Livro de receitas (como o do Papa Louie / Good Pizza): à esquerda o cardápio da loja, à direita
## o prato montado em 3D girando, os ingredientes de baixo pra cima e o passo a passo.
## Abre pela pausa ou pela tecla R; o jogo fica pausado enquanto está aberto.

var _lista: VBoxContainer
var _nome: Label
var _preco: Label
var _ordem: VBoxContainer
var _titulo_ordem: Label
var _passos: Label
var _palco: Node3D
var _prato: Node3D
var _voltar_pausa := false
var foco := ""  # abre já nessa receita
var nova := false  # cartão "Receita nova!" (primeiro pedido dela)


func montar() -> void:
	titulo.text = Dados.t("receitas_nova_titulo" if nova else "receitas_titulo")
	painel.custom_minimum_size = Vector2(1180, 0)
	# papel pautado de livro de receitas (Marin)
	if ResourceLoader.exists("res://assets/ui/livro_receitas_fundo.png"):
		var papel := StyleBoxTexture.new()
		papel.texture = load("res://assets/ui/livro_receitas_fundo.png")
		papel.set_texture_margin_all(48)
		papel.set_content_margin_all(44)
		painel.add_theme_stylebox_override("panel", papel)
	var corpo := HBoxContainer.new()
	corpo.add_theme_constant_override("separation", 18)
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	conteudo.add_child(corpo)
	# lista
	var rolar := ScrollContainer.new()
	rolar.custom_minimum_size = Vector2(320, 470)
	rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(rolar)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 6)
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolar.add_child(_lista)
	# detalhe: prato em 3D + receita
	var detalhe := HBoxContainer.new()
	detalhe.add_theme_constant_override("separation", 16)
	corpo.add_child(detalhe)
	var cena := SubViewportContainer.new()
	cena.custom_minimum_size = Vector2(340, 340)
	cena.stretch = true
	detalhe.add_child(cena)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	cena.add_child(vp)
	_palco = Node3D.new()
	vp.add_child(_palco)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 0.33, 0.62)
	cam.rotation.x = -0.42
	vp.add_child(cam)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.9, 0.5, 0)
	sol.light_energy = 1.3
	vp.add_child(sol)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFE9D2")
	amb.environment.ambient_light_energy = 0.7
	vp.add_child(amb)
	var texto := VBoxContainer.new()
	texto.add_theme_constant_override("separation", 8)
	texto.custom_minimum_size.x = 400
	detalhe.add_child(texto)
	_nome = Tema.titulo("", 32)
	texto.add_child(_nome)
	_preco = Tema.rotulo("", 20, Color(Tema.TEXTO, 0.75))
	texto.add_child(_preco)
	_titulo_ordem = Tema.rotulo("", 20, Tema.DESTAQUE)
	texto.add_child(_titulo_ordem)
	_ordem = VBoxContainer.new()
	_ordem.add_theme_constant_override("separation", 2)
	texto.add_child(_ordem)
	texto.add_child(Tema.rotulo(Dados.t("receitas_como"), 20, Tema.DESTAQUE))
	_passos = Tema.rotulo("", 18)
	_passos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_passos.custom_minimum_size.x = 400
	texto.add_child(_passos)
	var rodape := linha()
	rodape.alignment = BoxContainer.ALIGNMENT_CENTER
	rodape.add_child(Tema.botao(Dados.t("receitas_fechar"), _on_fechar, Vector2(300, 60)))
	_preencher_lista()
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS


## Abre a partir da pausa: ao fechar, volta pra pausa.
func vindo_da_pausa() -> TelaReceitas:
	_voltar_pausa = true
	return self


static func receitas_ordenadas() -> Array:
	var cardapio: Dictionary = Dados.ramo(Jogo.ramo).get("cardapio", {})
	var disponiveis := Jogo.receitas_disponiveis()
	var ids := cardapio.keys()
	var ordem: Array = ["lanchonete"] + Cardapio.cozinhas()
	# por cozinha (a da casa primeiro); em cada uma, o que a loja já faz antes do que falta liberar
	ids.sort_custom(func(a, b):
		var ca := ordem.find(Cardapio.cozinha(a))
		var cb := ordem.find(Cardapio.cozinha(b))
		if ca != cb:
			return ca < cb
		var da := disponiveis.has(a)
		var db := disponiveis.has(b)
		if da != db:
			return da
		return (cardapio[a]["ingredientes"] as Array).size() < (cardapio[b]["ingredientes"] as Array).size())
	return ids


func _preencher_lista() -> void:
	var disponiveis := Jogo.receitas_disponiveis()
	var primeira := ""
	var cozinha := ""
	for id in receitas_ordenadas():
		var tem: bool = disponiveis.has(id)
		if Cardapio.cozinha(id) != cozinha:
			cozinha = Cardapio.cozinha(id)
			_lista.add_child(Tema.rotulo(Dados.t("cozinha_" + cozinha), 20, Tema.DESTAQUE))
		var b := Tema.botao(Dados.t("receita_" + id) + ("" if tem else "  🔒"), _mostrar.bind(id), Vector2(310, 52))
		b.name = "Receita_" + id
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 19)
		Tema.por_icone(b, "prato_" + id, 40)
		if not tem:
			b.modulate = Color(1, 1, 1, 0.55)
		_lista.add_child(b)
		if primeira == "" and tem:
			primeira = id
	if foco != "":
		primeira = foco
	if primeira == "" and _lista.get_child_count() > 0:
		primeira = str(receitas_ordenadas()[0])
	if primeira != "":
		_mostrar(primeira)


func _mostrar(id: String) -> void:
	var r: Dictionary = Dados.ramo(Jogo.ramo).get("cardapio", {}).get(id, {})
	var ings: Array = r.get("ingredientes", [])
	var pizza := PizzaVisual.eh_receita(id)
	var chef := PratosChef.tipo_da_receita(id)
	_nome.text = Dados.t("receita_" + id)
	var faltam := ings.filter(func(i): return not Jogo.ingredientes_em_uso().has(i))
	_preco.text = Dados.t("receitas_preco", {"preco": int(r.get("preco", 0))})
	if not faltam.is_empty():
		_preco.text += "  ·  " + Dados.t("receitas_falta", {"lista": ", ".join(faltam.map(func(i): return Dados.t("ing_" + i)))})
	# ordem de montagem (nos pratos de estação, a lista é do que vai; o passo a passo diz a ordem)
	_titulo_ordem.text = Dados.t("receitas_vai" if PratosMundo.tem(id) else "receitas_ordem")
	for f in _ordem.get_children():
		f.queue_free()
	var ordem := ings.duplicate()
	if not pizza and ordem.has("pao"):
		ordem.append("pao_cima")
	for k in ordem.size():
		var ing := str(ordem[k])
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		h.add_child(PainelReceita.imagem(PainelReceita.icone_de(ing), 34))
		var nome := Dados.t("receitas_pao_cima") if ing == "pao_cima" else Dados.t("ing_" + ing)
		var rot := Tema.rotulo("%d. %s" % [k + 1, nome], 19)
		rot.autowrap_mode = TextServer.AUTOWRAP_OFF
		h.add_child(rot)
		# o que fazer com ele antes de pôr: chapa, fogão, fritadeira ou faca (o mesmo ícone da bancada)
		var passo := "acao_cortar" if ing in Dados.ramo(Jogo.ramo).get("cortar", []) and not pizza else PainelReceita.passo_de(ing, null)
		if passo != "":
			h.add_child(PainelReceita.imagem(passo, 34))
		_ordem.add_child(h)
	_passos.text = _como_fazer(ings, pizza) if chef == "" else (PratosMundo.como_fazer(id) if PratosMundo.tem(id) else Dados.t("receitas_passos_" + chef))
	# prato em 3D
	if _prato != null:
		_prato.queue_free()
	_prato = prato_pronto(id)
	_palco.add_child(_prato)
	var caixa := Vitrine.caixa_de(_prato)
	var maior := maxf(maxf(caixa.size.x, caixa.size.z), caixa.size.y * 1.6)
	if maior > 0.0:
		_prato.scale = Vector3.ONE * (0.24 / maior)
	_prato.position.y = -caixa.get_center().y * _prato.scale.y
	Visuais.tocar("pop_ui", -5.0)


## O prato pronto e bem feito (o livro gira; os ícones do cardápio são fotos dele).
static func prato_pronto(id: String) -> Node3D:
	var ings: Array = Dados.ramo(Jogo.ramo).get("cardapio", {}).get(id, {}).get("ingredientes", [])
	var pizza := PizzaVisual.eh_receita(id)
	var chef := PratosChef.tipo_da_receita(id)
	var lanche := {"tipo": "lanche", "ingredientes": ings, "prato": "pizza" if pizza else "",
		"ponto": "pronto", "fatiada": true, "oregano": true, "seed": 7}
	if pizza:
		lanche["coberturas"] = ings
	if chef != "":
		lanche.merge({"chef": true, "prato": chef, "receita": id}, true)
	return LancheVisual.criar_do(lanche)


func _como_fazer(ings: Array, pizza: bool) -> String:
	if pizza:
		return Dados.t("receitas_passos_pizza")
	var prato := Pratos.prato(ings)
	if prato != "":
		return Dados.t("receitas_passos_" + prato)  # cachorro-quente, asinhas, pastel
	var linhas := []
	var cortar: Array = Dados.ramo(Jogo.ramo).get("cortar", [])
	for ing in ings:
		if Proteina.ONDE.has(ing):
			linhas.append("• " + Dados.t("receitas_passo_" + str(Proteina.ONDE[ing]), {"ing": Dados.t("ing_" + ing)}))
		elif ing in cortar:
			linhas.append("• " + Dados.t("receitas_passo_cortar", {"ing": Dados.t("ing_" + ing)}))
	linhas.append("• " + Dados.t("receitas_passo_montar"))
	linhas.append("• " + Dados.t("receitas_passo_entregar"))
	return "\n".join(linhas)


func _process(delta: float) -> void:
	if _prato != null and is_instance_valid(_prato):
		_prato.rotation.y += delta * 0.8


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa") or event.is_action_pressed("receitas"):
		get_viewport().set_input_as_handled()
		_on_fechar()


func _on_fechar() -> void:
	if _voltar_pausa and loja != null:
		loja.abrir_pausa()
		return
	fechar()


func _exit_tree() -> void:
	# indo pra outra tela que também pausa (pausa <-> receitas), o jogo continua parado
	if loja == null or not loja.tem_tela_aberta() or loja._tela_aberta == self:
		get_tree().paused = false
