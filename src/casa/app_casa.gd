class_name AppCasa
extends RefCounted
## "Meu Lar" no computador (o da loja e o de casa): onde se mora, as moradias à venda, o depósito (com a volta de um móvel
## pra loja) e os móveis de casa, que chegam numa caixa na entrada.

const COLUNAS := 5

static var escolhida := ""
static var grupo := "quarto"


static func montar(pc: TelaComputador, area: VBoxContainer) -> void:
	var refazer := func(_m = null): pc._mostrar_aba("casa")
	if escolhida == "" or not Casa.dados()["ordem"].has(escolhida):
		escolhida = Casa.atual()
	var fila := AppKit.linha(area, 8)
	for id: String in Casa.dados()["ordem"]:
		var b := AppKit.botao(fila, Casa.nome(id) + (" ✔" if id == Casa.atual() else ""), func():
			escolhida = id
			refazer.call(), Tema.DESTAQUE.darkened(0.1) if id == escolhida else Tema.CREME, Vector2(180, 48), 18)
		b.name = "Moradia_" + id
	var corpo := AppKit.rolagem(area)
	TelaMoradia.ficha(AppKit.cartao(corpo), escolhida, pc.loja, refazer)
	var d := AppKit.cartao(corpo)
	var topo := AppKit.linha(d)
	topo.add_child(AppKit.rot(Dados.t("casa_deposito_titulo", {"n": Casa.deposito().size(), "max": Casa.capacidade()}), 22))
	topo.add_child(AppKit.rot(Dados.t("casa_aconchego", {"n": Casa.aconchego()}), 18, Tema.fraco()))
	topo.add_child(Tema.estrelas(Casa.estrelas(), 24))
	if Casa.deposito().is_empty():
		d.add_child(AppKit.paragrafo(Dados.t("casa_deposito_vazio"), 17, Tema.fraco()))
	var vistos := {}
	for id: String in Casa.deposito():
		if vistos.has(id):
			continue
		vistos[id] = true
		var h := AppKit.linha(d)
		var n := Casa.deposito().count(id)
		var r := AppKit.rot(Casa.nome_peca(id) + (" ×%d" % n if n > 1 else ""), 19)
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(r)
		if Casa.pode_ir_pra_loja(id):
			AppKit.botao(h, Dados.t("casa_levar_loja"), func():
				Casa.levar_pra_loja(id, pc.loja)
				refazer.call(), Tema.CREME, Vector2(210, 44), 17).name = "Levar_" + id
		else:
			h.add_child(AppKit.rot(Dados.t("casa_so_de_casa"), 16, Tema.fraco()))
	d.add_child(AppKit.paragrafo(Dados.t("casa_mandar_dica"), 16, Tema.fraco()))


static func montar_moveis(pc: TelaComputador, area: VBoxContainer) -> void:
	var refazer := func(): pc._mostrar_aba("casa_moveis")
	var topo := AppKit.linha(area, 8)
	for g: String in Casa.dados()["loja"]:
		AppKit.botao(topo, Dados.t("casa_grupo_" + g), func():
			grupo = g
			refazer.call(), Tema.DESTAQUE.darkened(0.1) if g == grupo else Tema.CREME, Vector2(150, 48), 19).name = "GrupoCasa_" + g
	var aviso := AppKit.rot(Dados.t("casa_chegou_n", {"n": (Casa.estado()["caixas"] as Array).size()}), 18, AppKit.VERDE)
	aviso.name = "NaEntrada"
	aviso.visible = not (Casa.estado()["caixas"] as Array).is_empty()
	topo.add_child(aviso)
	var rol := AppKit.rolagem(area)
	var grade := GridContainer.new()
	grade.columns = COLUNAS
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 10)
	rol.add_child(grade)
	var fotos := ModoDecorar.FotografoCasa.new(Vector2i(300, 236))
	area.add_child(fotos)
	var quadros := {}
	for id: String in Casa.dados()["loja"][grupo]:
		var c := AppKit.cartao(grade, Tema.LANCHONETE_CREME, 8)
		c.get_parent().name = "Casa_" + id
		var f := TextureRect.new()
		f.custom_minimum_size = Vector2(158, 112)
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		f.texture = Vitrine.fotos.get(id, Visuais.icone("grupo_moveis"))
		c.add_child(f)
		quadros[id] = f
		var n := AppKit.rot(Casa.nome_peca(id), 16)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.clip_text = true
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		n.custom_minimum_size.x = 158
		c.add_child(n)
		var b := AppKit.botao(c, AppKit.dinheiro(float(Casa.peca(id)["preco"])), func():
			if Casa.comprar_movel(id):
				aviso.visible = true
				aviso.text = Dados.t("casa_chegou_n", {"n": (Casa.estado()["caixas"] as Array).size()})
				Eventos.avisar(Dados.t("casa_comprou", {"nome": Casa.nome_peca(id)}), "bom")
			else:
				Eventos.avisar(Casa.motivo_movel(id), "ruim"), AppKit.VERDE, Vector2(158, 44), 18)
		b.name = "Comprar"
		var peca_dela: bool = Casa.peca(id)["minha"]
		if not peca_dela and not Jogo.movel_liberado(id):
			b.text = Casa.motivo_movel(id)
			b.disabled = true
	fotos.foto_pronta.connect(func(id: String, t: Texture2D):
		if quadros.has(id) and is_instance_valid(quadros[id]):
			(quadros[id] as TextureRect).texture = t)
	fotos.fotografar(quadros.keys())
