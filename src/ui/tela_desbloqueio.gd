class_name TelaDesbloqueio
extends TelaBase
## "Novo ingrediente desbloqueado!" (DESIGN.md, Marin): card creme no meio entrando com pop elástico,
## ícone grande com raios pastel girando atrás, nome, preço no lanche e o botão verde "Legal!".
## Fechar volta pro computador, na aba Melhorias.

const RAIOS := 12
const CORES_RAIOS := [Color("#FFE3A3"), Color("#FFC9B5")]

var tipo := "ingrediente"
var id := ""
var _raios: Control


func montar() -> void:
	var eh_ing := tipo == "ingrediente"
	titulo.text = Dados.t("desbloqueio_titulo" if eh_ing else "desbloqueio_titulo_eq")
	titulo.add_theme_font_size_override("font_size", 36)
	painel.custom_minimum_size = Vector2(680, 0)
	painel.add_theme_stylebox_override("panel", Tema.botao_caixa(Tema.LANCHONETE_CREME, 28, false))
	titulo.add_theme_color_override("font_color", Tema.LANCHONETE_VERMELHO)
	# ícone com raios atrás
	var palco := Control.new()
	palco.custom_minimum_size = Vector2(0, 230)
	conteudo.add_child(palco)
	_raios = Control.new()
	_raios.name = "Raios"
	_raios.draw.connect(_desenhar_raios)
	palco.add_child(_raios)
	var icone := TextureRect.new()
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.custom_minimum_size = Vector2(170, 170)
	icone.size = Vector2(170, 170)
	icone.texture = Visuais.icone(id)
	if icone.texture == null and not eh_ing:
		icone.texture = Visuais.icone("estrela_xp")
	var no_palco: Control = icone
	if icone.texture == null and eh_ing:
		# sem ícone ainda: o ingrediente em 3D, girando no meio dos raios
		var moldura := SubViewportContainer.new()
		moldura.stretch = true
		moldura.size = Vector2(190, 190)
		var v := Vitrine.new(Vector2i(190, 190))
		v.girando = true
		moldura.add_child(v)
		icone.free()
		no_palco = moldura
	palco.add_child(no_palco)
	if no_palco is SubViewportContainer:  # já na árvore: a câmera da vitrine consegue mirar
		(no_palco.get_child(0) as Vitrine).mostrar_no(Visuais.modelo("produto", id, Jogo.ramo, Vector3(0.12, 0.04, 0.12),
			{"forma": "cilindro", "cor": Color(str(Dados.produtos.get(id, {}).get("cor_placeholder", "#999999")))}))
	palco.resized.connect(func():
		var c := palco.size / 2.0
		_raios.position = c
		no_palco.position = c - no_palco.size / 2.0)
	var nome := Tema.titulo(Dados.nome_ingrediente(id) if eh_ing else Dados.t("eq_" + id), 44, Tema.TEXTO)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	conteudo.add_child(nome)
	var item := Jogo.item_progressao(tipo, id)
	var linhas: Array = []
	if eh_ing:
		linhas.append(Dados.t("desbloqueio_preco", {"preco": Dados.reais(float(item.get("preco_no_lanche", 0)))}))
		var novas := TelaDesbloqueio.receitas_com(id)
		if not novas.is_empty():
			linhas.append(Dados.t("desbloqueio_receitas", {"lista": ", ".join(novas.map(Dados.nome_receita))}))
		if Jogo.sem_cuba().has(id):
			linhas.append(Dados.t("pc_sem_cuba"))
	else:
		linhas.append(Dados.t("eqd_" + id))
	var info := Tema.rotulo("\n".join(linhas), 24, Color(Tema.TEXTO, 0.8))
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo.add_child(info)
	var h := linha()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var ok := Tema.botao(Dados.t("desbloqueio_legal"), fechar, Vector2(260, 72))
	ok.name = "Legal"
	Tema.pintar_botao(ok, Tema.SUCESSO.darkened(0.15))
	h.add_child(ok)
	# pop elástico
	painel.resized.connect(func(): painel.pivot_offset = painel.size / 2.0)
	painel.scale = Vector2(0.5, 0.5)
	var tw := create_tween()
	tw.tween_property(painel, "scale", Vector2(1.06, 1.06), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(painel, "scale", Vector2.ONE, 0.1)


## Lanches do cardápio que esse ingrediente acabou de liberar (os outros ingredientes já estão em uso).
static func receitas_com(ing: String) -> Array:
	var lista: Array = []
	var cardapio: Dictionary = Dados.ramo(Jogo.ramo).get("cardapio", {})
	# prato do chef só conta pra quem já comprou a estação
	var tem_chef: bool = Jogo.layout.get("pecas", []).any(func(p): return str(p.get("id", "")) == "estacao_chef")
	for r in cardapio:
		if PratosChef.eh_receita(r) and not tem_chef:
			continue
		if ing in cardapio[r].get("ingredientes", []) and Jogo.receita_disponivel(r):
			lista.append(r)
	return lista


func _process(delta: float) -> void:
	if _raios != null:
		_raios.rotation += delta * 0.35


func _desenhar_raios() -> void:
	var raio := 112.0
	for i in RAIOS:
		var a0 := TAU * i / RAIOS
		var a1 := a0 + TAU / RAIOS * 0.55
		var pts := PackedVector2Array([Vector2.ZERO, Vector2(cos(a0), sin(a0)) * raio, Vector2(cos(a1), sin(a1)) * raio])
		_raios.draw_colored_polygon(pts, CORES_RAIOS[i % 2])
	_raios.draw_circle(Vector2.ZERO, 64.0, Color("#FFF7EA"))


func fechar() -> void:
	var pc := TelaComputador.new()
	pc.loja = loja
	pc.aba_inicial = "melhorias"
	pc.grupo_melhorias = "ingredientes" if tipo == "ingrediente" else "equipamentos"
	loja.abrir_tela(pc)
