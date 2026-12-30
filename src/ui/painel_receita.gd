class_name PainelReceita
extends Control
## A receita desenhada, à esquerda da bancada (inspirada nas comandas do Papa Louie): a pilha do lanche de
## baixo pra cima, o passo de agora em tomate, o que já foi em sálvia, as etapas (fogo, faca, servir), os
## acompanhamentos e o ponto da comida que está no fogo. A aba do lado recolhe tudo numa coluna de ícones.
## As contas ficam em funções estáticas sem interface (linhas, etapas, acompanhamentos, fogo): dá pra testar.

signal trocar(d: int)

const LARGURA := 292.0
const LARGURA_FINA := 92.0
const MARGEM := 12.0
const CAMINHO := "user://interface.cfg"
static var COR_OK := Color("#7FA287")
static var COR_OURO := Color("#F2B33D")
const PASSO_DO_FOGO := {"chapa": "acao_chapa", "fogao": "acao_fogao", "fritadeira": "acao_fritar"}

static var _aberto := -1  # -1 = ainda não leu a preferência

var loja: Loja
var bancada: Node3D
var pizza := false
var topo := 96.0  # começa embaixo do cartão de dia e dinheiro

var painel: PanelContainer
var bt_aba: Button
var _corpo: VBoxContainer
var _assinatura := ""
var _barras: Array = []  # barras do fogo, na ordem de fogo()
var _paciencia: ProgressBar


static func aberto() -> bool:
	if _aberto == -1:
		var cfg := ConfigFile.new()
		cfg.load(CAMINHO)
		_aberto = 1 if bool(cfg.get_value("receita", "aberto", true)) else 0
	return _aberto == 1


static func definir_aberto(v: bool) -> void:
	_aberto = 1 if v else 0
	var cfg := ConfigFile.new()
	cfg.load(CAMINHO)
	cfg.set_value("receita", "aberto", v)
	cfg.save(CAMINHO)


# --- Contas (sem interface) ---------------------------------------------------------------------

## O que já está montado: lista de ingredientes da bancada de lanche ou da pizza.
static func na_bancada(b: Node) -> Array:
	if b is BancadaPizza:
		return PizzaVisual.ingredientes(b.pizza.get("coberturas", [])) if not b.pizza.is_empty() else []
	return b.montagem if b != null else []


## A pilha do pedido, de baixo pra cima: [{ing, estado, icone, passo, tem, quer}].
## estado: "feito", "agora" (o próximo), "falta", "sem" (o cliente pediu sem) ou "sobra" (está no lanche
## mas ninguém pediu). passo: ícone do que fazer antes de pôr ("" = é só pôr).
static func linhas(p: Pedido, b: Node) -> Array:
	var saida: Array = []
	var tem := Pedido.contar(na_bancada(b))
	var pontos: Array = (b.pontos_carne as Array).duplicate() if b is BancadaMontagem else []
	var tabua: String = b.na_tabua if b is BancadaMontagem else ""
	var receita: Array = Dados.ramo(Jogo.ramo).get("cardapio", {}).get(p.receita, {}).get("ingredientes", []) + p.mais if p != null else []
	var quer := Pedido.contar(receita)
	for ing in quer:
		var l := {"ing": ing, "quer": int(quer[ing]), "tem": mini(int(tem.get(ing, 0)), int(quer[ing])),
			"icone": icone_de(ing), "passo": passo_de(ing, b), "estado": "falta"}
		if p.sem.has(ing):
			l["estado"] = "sem"
			l["quer"] = 0
			l["passo"] = "recusar"
		elif l["tem"] >= l["quer"]:
			l["estado"] = "feito"
			l["passo"] = "certo"
		if l["tem"] > 0 and Proteina.eh(ing) and not pontos.is_empty():
			l["icone"] = _icone_do_ponto(ing, str(pontos.pop_front()))
		saida.append(l)
	for ing in tem:
		var demais := int(tem[ing]) - (0 if p != null and p.sem.has(ing) else int(quer.get(ing, 0)))
		if demais <= 0:
			continue
		if p == null:  # montando à vontade: só mostra o que tem
			saida.append({"ing": ing, "quer": 0, "tem": int(tem[ing]), "icone": icone_de(ing), "passo": "", "estado": "feito"})
			continue
		var marcado := false
		for l in saida:
			if l["ing"] == ing and l["estado"] == "sem":
				l["estado"] = "sobra"
				l["tem"] = demais
				marcado = true
		if not marcado:
			saida.append({"ing": ing, "quer": 0, "tem": demais, "icone": icone_de(ing), "passo": "acao_lixo", "estado": "sobra"})
	if quer.has("pao"):
		saida.append({"ing": "pao", "quer": 1, "tem": 0, "icone": "pao_cima", "passo": "acao_servir", "estado": "falta", "tampa": true})
	# o passo de agora: o que está na tábua, senão o primeiro que falta de baixo pra cima
	var agora := -1
	for i in saida.size():
		if saida[i]["estado"] == "falta" and (agora == -1 or saida[i]["ing"] == tabua):
			agora = i
			if saida[i]["ing"] == tabua:
				break
	if agora >= 0:
		saida[agora]["estado"] = "agora"
	return saida


static func icone_de(ing: String) -> String:
	return "pao_baixo" if ing == "pao" else ing


static func passo_de(ing: String, b: Node) -> String:
	if ing == "asinha":
		return "acao_fritar"
	if Proteina.eh(ing):
		return PASSO_DO_FOGO.get(Proteina.onde(ing), "acao_chapa")
	if b is BancadaMontagem and b.precisa_cortar(ing) and int(Jogo.precortado.get(ing, 0)) <= 0:
		return "acao_cortar"
	return ""


## Ícone da comida no ponto dela ("morna" da estufa = pronta).
static func _icone_do_ponto(ing: String, ponto: String) -> String:
	var id := "%s_%s" % [ing, {"pronto": "ponto", "morna": "ponto", "queimada": "queimado"}.get(ponto, ponto)]
	return id if ResourceLoader.exists("res://assets/ui/icones/%s.png" % id) else ing


## O caminho do prato, em etapas: [{icone, feito}]. A primeira que falta é a de agora.
static func etapas(p: Pedido, b: Node) -> Array:
	var ls := linhas(p, b)
	var montado := not ls.is_empty() and ls.all(func(l): return l["estado"] in ["feito", "sem", "sobra"] or l.has("tampa"))
	if b is BancadaPizza:
		var pz: Dictionary = b.pizza
		var assada := not pz.is_empty() and str(pz.get("ponto", "cru")) != "cru"
		return [{"icone": "massa", "feito": assada or montado}, {"icone": "acao_forno", "feito": assada},
			{"icone": "oregano", "feito": bool(pz.get("oregano", false))},
			{"icone": "acao_cortar", "feito": bool(pz.get("fatiada", false))}, {"icone": "acao_servir", "feito": false}]
	if b is EstacaoChef:
		var tipo := PratosChef.tipo_da_receita(p.receita) if p != null else ""
		var dele: bool = not b.preparo.is_empty() and (p == null or b.preparo["receita"] == p.receita)
		var passos: Array = b.preparo["passos"] if dele else PratosChef.passos(tipo)
		var lista: Array = [{"icone": "acao_fritar", "feito": dele or not b.asinhas.is_empty()}] if tipo == "asinhas_molho" else []
		for i in passos.size():
			lista.append({"icone": TelaChef.ICONE_PASSO[passos[i]], "feito": dele and i < int(b.preparo["passo"])})
		return lista + [{"icone": "acao_servir", "feito": false}]
	var saida: Array = []
	var fogos := {}
	var corta := false
	var falta_corte := false
	for l in ls:
		if l["estado"] in ["sem", "sobra"]:
			continue
		var original := passo_de(l["ing"], b) if not l.has("tampa") else ""
		if original == "acao_cortar" or (b is BancadaMontagem and b.precisa_cortar(l["ing"])):
			corta = true
			falta_corte = falta_corte or l["estado"] != "feito"
		elif original != "":
			fogos[original] = bool(fogos.get(original, true)) and l["estado"] == "feito"
	for f in fogos:
		saida.append({"icone": f, "feito": fogos[f]})
	if corta:
		saida.append({"icone": "acao_cortar", "feito": not falta_corte})
	if p != null and Pratos.prato_da_receita(p.receita) == "pastel":
		saida.append({"icone": "acao_fritar", "feito": false})
	saida.append({"icone": "acao_servir", "feito": false})
	return saida


## Fritas, bebida e extra: [{icone, nome, feito}].
static func acompanhamentos(p: Pedido, b: Node) -> Array:
	var saida: Array = []
	if p == null:
		return saida
	if p.fritas:
		saida.append({"icone": "fritas", "nome": Dados.t("item_fritas"), "feito": b != null and "fritas" in b and b.fritas != ""})
	if p.pedacos > 0:
		saida.append({"icone": "acao_cortar", "nome": Dados.t("corte_titulo", {"n": p.pedacos}), "n": p.pedacos,
			"feito": b is BancadaPizza and not b.pizza.is_empty() and CortePizza.contar(CortePizza.cortes(b.pizza)) == p.pedacos})
	if p.tamanho != "":
		saida.append({"icone": "tam_" + p.tamanho, "nome": Dados.t("emb_tam_" + p.tamanho),
			"feito": b is BancadaPizza and not b.pizza.is_empty() and Embalagens.tamanho(b.pizza) == p.tamanho})
	if p.viagem:
		saida.append({"icone": "pra_viagem", "nome": Dados.t("emb_viagem"), "feito": false})
	if p.bebida != "":
		saida.append({"icone": MaquinaBebida.icone(p.bebida), "nome": MaquinaBebida.nome(p.bebida), "feito": b != null and b.bebida == p.bebida})
	if p.extra != "":
		saida.append({"icone": _icone_extra(p.extra), "nome": Extras.nome(p.extra), "feito": b != null and "extra" in b and b.extra == p.extra})
	return saida


static func _icone_extra(id: String) -> String:
	return "pastel_ponto" if id == "pastel" else id


## A comida no fogo agora: [{icone, frac 0..1, cor, passo}]. A barra enche até o ponto; depois esvazia até queimar.
static func fogo(l: Loja, so_pizza: bool) -> Array:
	var saida: Array = []
	if so_pizza:
		if l.forno_pizza != null:
			for e in l.forno_pizza.pizzas:
				saida.append(no_fogo("pizza", l.forno_pizza.ponto(e), float(e["t"]), l.forno_pizza.tempo(), l.forno_pizza.margem(), false))
		return saida
	for c_fogo in [l.chapa, l.fogao]:
		if c_fogo == null:
			continue
		for c in c_fogo.carnes:
			if c.get("dono") != null:
				continue  # a do cozinheiro é dele
			var virar: bool = c_fogo.precisa_virar(c)
			saida.append(no_fogo(str(c.get("ing", "carne")), c_fogo.ponto(c), float(c["lados"][c["baixo"]]),
				c_fogo.tempo_de(c), c_fogo.margem_de(c), virar))
	if l.fritadeira != null:
		for i in l.fritadeira.cestos.size():
			var c: Dictionary = l.fritadeira.cestos[i]
			if not c["fritando"] or c["dono"] != null:
				continue
			var item := str(c["item"])
			saida.append(no_fogo("fritas" if item == "batata" else item.trim_suffix("s") if item == "asinhas" else item,
				l.fritadeira.ponto(i), float(c["segundos"]), l.fritadeira.tempo_fritar(item), l.fritadeira.margem(item), false))
	return saida


static func no_fogo(ing: String, ponto: String, s: float, tempo: float, margem: float, virar: bool) -> Dictionary:
	var e := {"icone": _icone_do_ponto(ing, ponto), "frac": clampf(s / maxf(tempo, 0.01), 0.0, 1.0), "cor": Tema.DESTAQUE, "passo": ""}
	if ponto == "queimado":
		e.merge({"frac": 1.0, "cor": Tema.TEXTO, "passo": "acao_lixo"}, true)
	elif ponto != "cru" or virar:
		e.merge({"frac": clampf(1.0 - (s - tempo) / maxf(margem, 0.01), 0.0, 1.0), "cor": COR_OURO if virar else COR_OK,
			"passo": "acao_virar" if virar else "certo"}, true)
	return e


## Paciência de quem fez o pedido (1 = cheia, 0 = acabou; -1 = delivery ou sem cliente).
static func paciencia_de(l: Loja, p: Pedido) -> float:
	if l == null or p == null:
		return -1.0
	for c in l.clientes + (l.drive.esperando() if p.drive != "" and l.drive != null else []):
		if is_instance_valid(c) and c.pedido == p:
			return clampf(c.paciencia / maxf(c.paciencia_max, 0.01), 0.0, 1.0)
	return -1.0


static func usar_cores(daltonico: bool) -> void:
	COR_OK = Color("#5B9BD5") if daltonico else Color("#7FA287")
	COR_OURO = Color("#F0CF3A") if daltonico else Color("#F2B33D")


static func cor_paciencia(f: float) -> Color:
	return COR_OK if f > 0.5 else (COR_OURO if f > 0.22 else Tema.ALERTA)


# --- Interface ----------------------------------------------------------------------------------

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel = PanelContainer.new()
	painel.name = "Receita"
	var caixa := Tema.cartao()
	painel.add_theme_stylebox_override("panel", caixa)
	painel.position = Vector2(MARGEM, topo)
	add_child(painel)
	_corpo = VBoxContainer.new()
	_corpo.add_theme_constant_override("separation", 6)
	painel.add_child(_corpo)
	bt_aba = Tema.botao("", _alternar, Vector2(48, 76))
	bt_aba.name = "AbaReceita"
	bt_aba.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bt_aba.expand_icon = true
	for e in ["normal", "hover", "pressed", "hover_pressed"]:
		var s := Tema.botao_caixa(Tema.CREME, 14, e.contains("pressed"))
		s.content_margin_left = 6
		s.content_margin_right = 6
		bt_aba.add_theme_stylebox_override(e, s)
	add_child(bt_aba)


func _alternar() -> void:
	definir_aberto(not aberto())
	_assinatura = ""


## Chamado todo quadro pela tela: só redesenha quando algo muda; as barras andam sempre.
func atualizar(p: Pedido, total_pedidos: int) -> void:
	var ls := linhas(p, bancada)
	var et := etapas(p, bancada)
	var ac := acompanhamentos(p, bancada)
	var fg := fogo(loja, pizza).slice(0, 6 if aberto() else 3)
	var pac := paciencia_de(loja, p)
	var chave := str([p.numero if p != null else 0, total_pedidos, ls, et, ac, aberto(), pac >= 0.0, get_viewport_rect().size,
		fg.map(func(f): return [f["icone"], f["passo"]])])
	if chave != _assinatura:
		_assinatura = chave
		_desenhar(p, total_pedidos, ls, et, ac, fg, pac)
	for i in mini(fg.size(), _barras.size()):
		_barras[i].value = fg[i]["frac"]
		_barras[i].modulate = fg[i]["cor"]
	if _paciencia != null and is_instance_valid(_paciencia):
		_paciencia.value = maxf(pac, 0.0)
		_paciencia.modulate = cor_paciencia(pac)
	Tema.justo(painel)
	bt_aba.position = Vector2(painel.position.x + painel.size.x - 6.0, painel.position.y + 10.0)


func _desenhar(p: Pedido, total: int, ls: Array, et: Array, ac: Array, fg: Array, pac: float) -> void:
	for f in _corpo.get_children():
		_corpo.remove_child(f)
		f.queue_free()
	_barras.clear()
	_paciencia = null
	var largo := aberto()
	painel.custom_minimum_size.x = LARGURA if largo else LARGURA_FINA
	bt_aba.icon = Visuais.icone("diminuir" if largo else "aumentar")
	# cabeçalho: ◀ número e nome ▶
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 6)
	_corpo.add_child(cab)
	if largo and total > 1:
		cab.add_child(_seta("seta_esq", -1))
	var nome := VBoxContainer.new()
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.add_theme_constant_override("separation", -4)
	cab.add_child(nome)
	var num := Tema.rotulo("#%d" % p.numero if p != null else "", 24, Tema.DESTAQUE)
	num.add_theme_font_override("font", Tema.fonte(true))
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.visible = p != null and p.numero > 0  # 0 = sem pedido: só a receita do que está fazendo
	num.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.add_child(num)
	if largo:
		var t := Tema.rotulo(Dados.nome_receita(p.receita) if p != null else Dados.t("receita_livre"), 21)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.max_lines_visible = 2
		t.custom_minimum_size.x = LARGURA - (150.0 if total > 1 else 50.0)  # largura certa já no 1º quadro: sem isso o painel pula
		nome.add_child(t)
		if total > 1:
			cab.add_child(_seta("seta_dir", 1))
	if pac >= 0.0:
		var lp := HBoxContainer.new()
		lp.add_theme_constant_override("separation", 6)
		if largo:
			lp.add_child(imagem("paciencia", 24))
		_paciencia = barra(12)
		_paciencia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_paciencia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lp.add_child(_paciencia)
		_corpo.add_child(lp)
	# a pilha: a primeira camada fica embaixo, como no prato
	var fixo := 96.0 + (30.0 if pac >= 0.0 else 0.0) + (62.0 if largo else 0.0) + (66.0 if not ac.is_empty() else 0.0)
	fixo += (76.0 * ceilf(fg.size() / 3.0)) if largo else 58.0 * fg.size()
	if not largo:
		fixo += 46.0 * maxi(ac.size() - 1, 0)
	var livre := get_viewport_rect().size.y - topo - MARGEM - fixo
	var alt := clampf(livre / maxf(ls.size(), 1.0) - 2.0, 24.0, 46.0)
	var pilha := VBoxContainer.new()
	pilha.add_theme_constant_override("separation", 2)
	_corpo.add_child(pilha)
	for i in range(ls.size() - 1, -1, -1):
		pilha.add_child(_linha(ls[i], alt, largo))
	if ls.is_empty() and largo:
		var v := Tema.rotulo(Dados.t("receita_vazia"), 18, Tema.fraco(0.7))
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pilha.add_child(v)
	# acompanhamentos
	if not ac.is_empty():
		var caixa: BoxContainer = HBoxContainer.new() if largo else VBoxContainer.new()
		caixa.alignment = BoxContainer.ALIGNMENT_CENTER
		caixa.add_theme_constant_override("separation", 6 if largo else 2)
		_corpo.add_child(caixa)
		for a in ac:
			var ficha := _ficha(COR_OK if a["feito"] else Tema.CREME, a["feito"])
			var h := HBoxContainer.new()
			h.alignment = BoxContainer.ALIGNMENT_CENTER
			h.add_theme_constant_override("separation", 0)
			h.add_child(imagem(a["icone"], 46 if largo else 38))
			if a.has("n"):
				h.add_child(Tema.rotulo(str(a["n"]), 28 if largo else 22, Tema.DESTAQUE))
			if a["feito"]:
				h.add_child(imagem("certo", 26 if largo else 20))
			ficha.add_child(h)
			ficha.tooltip_text = a["nome"]
			ficha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			caixa.add_child(ficha)
	# etapas do prato
	if largo and p != null:
		var trilha := HBoxContainer.new()
		trilha.alignment = BoxContainer.ALIGNMENT_CENTER
		trilha.add_theme_constant_override("separation", 6)
		_corpo.add_child(trilha)
		var achou := false
		for e in et:
			var agora: bool = not e["feito"] and not achou
			achou = achou or agora
			var ficha := _ficha(COR_OK if e["feito"] else Color.WHITE, e["feito"], agora)
			var img := imagem(e["icone"], 38)
			img.modulate.a = 1.0 if e["feito"] or agora else 0.55
			ficha.add_child(img)
			trilha.add_child(ficha)
	# no fogo
	if not fg.is_empty():
		var grade := GridContainer.new()
		grade.columns = 3 if largo else 1
		grade.add_theme_constant_override("h_separation", 6)
		grade.add_theme_constant_override("v_separation", 4)
		_corpo.add_child(grade)
		for f in fg:
			var ficha := _ficha(Tema.CREME, false, f["passo"] in ["acao_virar", "certo"])
			ficha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 2)
			ficha.add_child(v)
			var h := HBoxContainer.new()
			h.alignment = BoxContainer.ALIGNMENT_CENTER
			h.add_theme_constant_override("separation", 2)
			h.add_child(imagem(f["icone"], 40 if largo else 30))
			if f["passo"] != "":
				h.add_child(imagem(f["passo"], 30 if largo else 24))
			v.add_child(h)
			var b := barra(9)
			v.add_child(b)
			_barras.append(b)
			grade.add_child(ficha)


func _linha(l: Dictionary, alt: float, largo: bool) -> Control:
	var estado: String = l["estado"]
	var cor: Color = {"feito": Color(COR_OK, 0.30), "agora": Color.WHITE, "sem": Color(Tema.ALERTA, 0.12),
		"sobra": Color(Tema.ALERTA, 0.25)}.get(estado, Color(Tema.CREME, 0.55))
	var ficha := _ficha(cor, false, estado == "agora")
	ficha.custom_minimum_size.y = alt
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8 if largo else 0)
	h.alignment = BoxContainer.ALIGNMENT_BEGIN if largo else BoxContainer.ALIGNMENT_CENTER
	ficha.add_child(h)
	var lado := alt - 4.0
	var img := imagem(l["icone"], lado)
	img.modulate.a = 0.4 if estado == "sem" else 1.0
	h.add_child(img)
	if not largo:
		if estado in ["feito", "sem", "sobra"]:
			h.add_child(imagem("certo" if estado == "feito" else "recusar", minf(lado, 24.0)))
		return ficha
	var texto := Dados.nome_ingrediente(l["ing"])
	if estado == "sem":
		texto = Dados.t("receita_sem", {"ing": texto.to_lower()})
	elif l.has("tampa"):
		texto = Dados.t("receita_fechar")
	elif int(l["quer"]) > 1:
		texto += "  %d/%d" % [l["tem"], l["quer"]]
	elif int(l["tem"]) > 1:
		texto += "  x%d" % l["tem"]
	var t := Tema.rotulo(texto, int(clampf(alt * 0.46, 16.0, 20.0)), Tema.ALERTA.darkened(0.2) if estado in ["sem", "sobra"] else Tema.TEXTO)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(t)
	if l["passo"] != "":
		h.add_child(imagem(l["passo"], lado))
	return ficha


func _seta(id: String, d: int) -> Button:
	var b := Tema.botao("", func(): trocar.emit(d), Vector2(56, 56))
	b.icon = Visuais.icone(id)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for e in ["normal", "hover", "pressed", "hover_pressed"]:
		var s := Tema.botao_caixa(Tema.CREME, 14, e.contains("pressed"))
		s.content_margin_left = 8
		s.content_margin_right = 8
		b.add_theme_stylebox_override(e, s)
	return b


static func _ficha(cor: Color, feito := false, agora := false) -> PanelContainer:
	var f := PanelContainer.new()
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = Color(cor, 0.45) if feito else cor
	s.set_corner_radius_all(12)
	s.set_content_margin_all(2)
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.set_border_width_all(3)
	s.border_color = Tema.DESTAQUE if agora else Color.TRANSPARENT
	s.anti_aliasing = true
	f.add_theme_stylebox_override("panel", s)
	return f


static func imagem(id: String, lado: float) -> TextureRect:
	var i := TextureRect.new()
	i.texture = Visuais.icone_do_jogo(id)
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	i.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	i.custom_minimum_size = Vector2(lado, lado)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


## Barra fina branca pintada por modulate (a cor diz o estado).
static func barra(alt: float) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.0
	b.custom_minimum_size = Vector2(0, alt)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for par in [["background", Color(0, 0, 0, 0.18)], ["fill", Color.WHITE]]:
		var s := StyleBoxFlat.new()
		s.bg_color = par[1]
		s.set_corner_radius_all(int(alt / 2.0))
		b.add_theme_stylebox_override(par[0], s)
	return b
