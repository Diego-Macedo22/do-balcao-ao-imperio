class_name AppNavegador
extends RefCounted
## Janelinha, o navegador do computador: guia de restaurantes, notícias da cidade e rede do bairro, tudo escrito
## com o que aconteceu no jogo (nada é sorteado aqui). A pesquisa acha ingrediente, receita, lote e site.
## Uma página é um texto: "inicio", "guia", "noticias", "rede" ou "busca:<termo>".

const COR := Color("#F2A541")
const SITES := ["guia", "noticias", "rede"]
const CORES_SITE := {"guia": Color("#D9603B"), "noticias": Color("#3D6F9E"), "rede": Color("#7B4BB7")}
const MAX_ACHADOS := 30
const DIAS_DE_NOVIDADE := 3  # inauguração ainda é notícia por isto

static var historico: Array = ["inicio"]
static var posicao := 0
static var _dono := 0  # o computador aberto agora: em outro, começa da página inicial


static func pagina() -> String:
	return str(historico[posicao])


static func montar(pc: TelaComputador, area: VBoxContainer) -> void:
	if _dono != pc.get_instance_id():
		_dono = pc.get_instance_id()
		historico = ["inicio"]
		posicao = 0
	_barra(pc, area)
	var p := pagina()
	if p.begins_with("busca:"):
		_busca(pc, area, p.trim_prefix("busca:"))
		return
	match p:
		"guia": _guia(pc, area)
		"noticias": _noticias(pc, area)
		"rede": _rede(area)
		_: _inicio(pc, area)


# --- Navegação --------------------------------------------------------------------------------------

static func ir(pc: TelaComputador, p: String) -> void:
	if p != pagina():
		historico = historico.slice(0, posicao + 1)
		historico.append(p)
		posicao = historico.size() - 1
	pc._mostrar_aba("navegador")


static func andar(pc: TelaComputador, passo: int) -> void:
	posicao = clampi(posicao + passo, 0, historico.size() - 1)
	pc._mostrar_aba("navegador")


## O que foi escrito na barra ou na pesquisa: endereço de site abre o site, o resto vira pesquisa.
static func abrir_texto(pc: TelaComputador, texto: String) -> void:
	var t := texto.strip_edges()
	if t == "":
		return
	for s in ["inicio"] + SITES:
		if _simples(t) in [_simples(endereco(s)), _simples(endereco(s).get_slice("://", 1)), _simples(Dados.t("nav_site_" + s))]:
			ir(pc, s)
			return
	if t.begins_with("janelinha://"):
		t = t.trim_prefix("janelinha://")
	ir(pc, "busca:" + t.left(40))


static func endereco(p: String) -> String:
	if p.begins_with("busca:"):
		return p.trim_prefix("busca:")
	return "janelinha://" + Dados.t("nav_end_" + p)


static func _barra(pc: TelaComputador, area: VBoxContainer) -> void:
	var h := AppKit.linha(area, 8)
	var botoes := {"Voltar": ["seta_esq", andar.bind(pc, -1), posicao > 0], "Avancar": ["seta_dir", andar.bind(pc, 1), posicao < historico.size() - 1],
		"Recarregar": ["girar", func(): pc._mostrar_aba("navegador"), true]}
	for n in botoes:
		var b := Tema.botao_icone(botoes[n][0], botoes[n][1], 48.0)
		b.name = n
		b.disabled = not botoes[n][2]
		b.tooltip_text = Dados.t("nav_dica_" + n.to_lower())
		h.add_child(b)
	var e := LineEdit.new()
	e.name = "Endereco"
	e.text = endereco(pagina())
	e.max_length = 60
	e.select_all_on_focus = true
	e.custom_minimum_size.y = 48
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.text_submitted.connect(func(t: String): abrir_texto(pc, t))
	_vestir(e)
	h.add_child(e)
	if pagina() != "inicio":
		AppKit.botao(h, Dados.t("nav_site_inicio"), ir.bind(pc, "inicio"), COR, Vector2(130, 48), 18).name = "Inicio"


## Campo claro e redondo, com a letra do jogo (o do Godot é cinza-escuro).
static func _vestir(e: LineEdit) -> void:
	for nome in ["normal", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color.WHITE
		s.set_corner_radius_all(18)
		s.content_margin_left = 18
		s.content_margin_right = 18
		s.border_color = COR if nome == "focus" else Tema.BORDA
		s.set_border_width_all(3 if nome == "focus" else 2)
		e.add_theme_stylebox_override(nome, s)
	for c in ["font_color", "font_selected_color", "caret_color"]:
		e.add_theme_color_override(c, Tema.TEXTO)
	e.add_theme_color_override("font_placeholder_color", Tema.fraco(0.55))
	e.add_theme_color_override("selection_color", COR.lerp(Color.WHITE, 0.5))


static func _inicio(pc: TelaComputador, area: VBoxContainer) -> void:
	var centro := AppKit.coluna(area, 16)
	centro.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var logo := Tema.titulo(Dados.t("app_navegador"), 72, COR)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	centro.add_child(logo)
	var h := AppKit.linha(centro, 8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var busca := LineEdit.new()
	busca.name = "Busca"
	busca.placeholder_text = Dados.t("nav_busca")
	busca.max_length = 40
	busca.custom_minimum_size = Vector2(620, 56)
	busca.text_submitted.connect(func(t: String): abrir_texto(pc, t))
	_vestir(busca)
	h.add_child(busca)
	AppKit.botao(h, Dados.t("nav_pesquisar"), func(): abrir_texto(pc, busca.text), COR, Vector2(150, 56)).name = "Pesquisar"
	var sites := AppKit.linha(centro, 18)
	sites.alignment = BoxContainer.ALIGNMENT_CENTER
	var resumo := {"guia": Dados.t("nav_resumo_guia", {"n": posicao_no_guia(), "t": ranking().size()}),
		"noticias": str(manchetes()[0]["titulo"]), "rede": Dados.t("nav_resumo_rede", {"n": posts().size()})}
	for s in SITES:
		var c := AppKit.cartao(sites, (CORES_SITE[s] as Color).lerp(Color.WHITE, 0.82))
		(c.get_parent() as Control).custom_minimum_size = Vector2(330, 150)
		(c.get_parent() as Control).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		AppKit.botao(c, Dados.t("nav_site_" + s), ir.bind(pc, s), (CORES_SITE[s] as Color).lerp(Color.WHITE, 0.55), Vector2(290, 60), 20).name = "Site_" + s
		c.add_child(AppKit.paragrafo(resumo[s], 17, Tema.fraco(0.85)))


static func _cabecalho(area: VBoxContainer, site: String) -> void:
	area.add_child(AppKit.rot(Dados.t("nav_site_" + site), 30, (CORES_SITE[site] as Color).darkened(0.15)))
	area.add_child(AppKit.paragrafo(Dados.t("nav_slogan_" + site), 16, Tema.fraco(0.7)))


# --- Guia de restaurantes ---------------------------------------------------------------------------

## A nota que o Bigode leva no placar do dia (a mesma conta do DiaEspecial.placar_rival).
static func nota_do_rival() -> float:
	var r := DiaEspecial.cfg("rival")
	return minf(float(r.get("media_base", 3.8)) + float(r.get("media_por_dia", 0.02)) * (Jogo.dia - int(Jogo.rival.get("aberto", Jogo.dia))), float(r.get("media_max", 4.4)))


## Do melhor pro pior: [{id, nome, nota, nivel, meu}]. O Bigode só entra depois de abrir.
static func ranking() -> Array:
	var l: Array = []
	for id: String in Imperio.unidades():
		var rep: Variant = Imperio.campo(id, "reputacao")
		l.append({"id": id, "nome": Imperio.nome(id), "nota": float(rep) if rep != null else 0.0, "nivel": Imperio.nivel_unidade(id), "meu": true})
	if DiaEspecial.rival_aberto():
		l.append({"id": "bigode", "nome": Dados.t("rival_nome"), "nota": nota_do_rival(), "nivel": 0, "meu": false})
	l.sort_custom(func(a, b): return float(a["nota"]) > float(b["nota"]))
	return l


## A melhor colocação de uma loja do jogador.
static func posicao_no_guia() -> int:
	var l := ranking()
	for i in l.size():
		if l[i]["meu"]:
			return i + 1
	return l.size()


static func faixa(nota: float) -> String:
	return "otimo" if nota >= 4.5 else "bom" if nota >= 3.5 else "medio" if nota >= 2.5 else "ruim"


static func _guia(pc: TelaComputador, area: VBoxContainer) -> void:
	_cabecalho(area, "guia")
	var v := AppKit.rolagem(area)
	var l := ranking()
	for i in l.size():
		var r: Dictionary = l[i]
		var h := AppKit.linha(AppKit.cartao(v, Color("#FFF1C9") if i == 0 else Tema.LANCHONETE_CREME), 16)
		(h.get_parent().get_parent() as Control).name = "Lugar_" + str(r["id"])
		var n := AppKit.rot("%dº" % (i + 1) if Dados.idioma != "en" else "#%d" % (i + 1), 34, CORES_SITE["guia"])
		n.custom_minimum_size.x = 62
		h.add_child(n)
		var meio := AppKit.coluna(h, 2)
		meio.add_child(AppKit.paragrafo(str(r["nome"]), 24))
		var chave := "nav_critica_bigode_fechado" if not r["meu"] and DiaEspecial.jogada_rival() == "fechado" else ("nav_critica_" if r["meu"] else "nav_critica_bigode_") + faixa(r["nota"])
		meio.add_child(AppKit.paragrafo(Dados.t(chave), 17, Tema.fraco(0.85)))
		var lado := AppKit.coluna(h, 2, false)
		lado.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lado.add_child(Tema.estrelas(float(r["nota"]), 26))
		lado.add_child(AppKit.rot(Dados.t("nav_nota", {"n": Dados.decimal(r["nota"])}) + ("" if not r["meu"] else "  ·  " + Dados.t("nav_nivel", {"n": r["nivel"]})), 17, Tema.fraco(0.85)))
		if r["meu"]:
			AppKit.botao(h, Dados.t("nav_administrar"), func():
				AppRede.escolhida = str(r["id"])
				pc._mostrar_aba("rede"), Tema.CREME, Vector2(150, 48), 17).name = "Administrar_" + str(r["id"])
	if not DiaEspecial.rival_aberto():
		v.add_child(AppKit.paragrafo(Dados.t("nav_guia_sozinho"), 17, Tema.fraco(0.7)))


# --- Notícias da cidade -----------------------------------------------------------------------------

static func _noticia(titulo: String, texto: String, aba := "", lote := "") -> Dictionary:
	return {"titulo": titulo, "texto": texto, "aba": aba, "lote": lote}


## O que é notícia hoje, a mais importante primeiro. Dia parado também sai no jornal.
static func manchetes() -> Array:
	var l: Array = []
	var bigode := {"nome": Dados.t("rival_nome")}
	var ev := DiaEspecial.tipo()
	if ev == "festival":
		var prato := {"receita": Dados.nome_receita(DiaEspecial.receita_festival())}
		l.append(_noticia(Dados.t("nav_man_festival", prato), Dados.t("evento_dia_festival", prato), "cardapio"))
	elif ev != "":
		l.append(_noticia(Dados.t("nav_man_" + ev), Dados.t("evento_dia_" + ev)))
	if Jogo.evento_dia.has("critico_nota"):
		var nota := float(Jogo.evento_dia["critico_nota"])
		l.push_front(_noticia(Dados.t("nav_man_critica", {"n": Dados.decimal(nota)}), Dados.t("nav_critica_" + faixa(nota))))
	if Cardapio.tema() != "":
		var coz := {"cozinha": Dados.t("cozinha_" + Cardapio.tema()), "n": int(Jogo.evento_dia.get("tema_servidos", 0)), "m": Cardapio.meta_tema()}
		l.append(_noticia(Dados.t("nav_man_tema", coz), Dados.t("tema_hoje", coz), "passaporte"))
	for id: String in Imperio.filiais():
		if Jogo.dia - int(Imperio.unidade(id).get("dia", 0)) <= DIAS_DE_NOVIDADE:
			l.append(_noticia(Dados.t("nav_man_filial", {"nome": Imperio.nome(id)}), Dados.t("nav_txt_filial", {"d": int(Imperio.unidade(id).get("dia", 0))}), "rede"))
	if Jogo.evento_dia.has("rival_abriu"):
		l.append(_noticia(Dados.t("nav_man_rival_abriu", bigode), Dados.t("nav_txt_rival_abriu", bigode)))
	elif Projetos.socio_do_bigode():
		l.append(_noticia(Dados.t("nav_man_rival_socio", bigode), Dados.t("nav_txt_rival_socio", bigode)))
	elif DiaEspecial.rival_aberto():
		l.append(_noticia(Dados.t("nav_man_rival_" + DiaEspecial.jogada_rival(), bigode), Dados.t("rival_jogada_" + DiaEspecial.jogada_rival(), bigode)))
	if Jogo.evento_dia.has("placar_rival"):
		l.append(_noticia(Dados.t("nav_man_placar"), str(Jogo.evento_dia["placar_rival"])))
	for id: String in Imperio.meus_terrenos():
		var lote := {"nome": Imperio.nome_terreno(id)}
		match Imperio.situacao(id):
			"obra":
				lote["d"] = int(Imperio.meus_terrenos()[id]["obra"]["pronto"])
				l.append(_noticia(Dados.t("nav_man_obra", lote), Dados.t("nav_txt_obra", lote), "imoveis", id))
			"meu": l.append(_noticia(Dados.t("nav_man_terreno", lote), Dados.t("nav_txt_terreno", lote), "imoveis", id))
	for f: Dictionary in Imperio.fatos():
		l.append(_noticia(Dados.t("imperio_fatos_titulo"), Dados.t(str(f["chave"]), f.get("args", {})), "rede"))
	if l.is_empty():
		l.append(_noticia(Dados.t("nav_man_calmo"), Dados.t("nav_txt_calmo")))
	return l


## O que já se sabe de amanhã: o dia temático pago, o que foi lido no quadro do Bigode e as obras que acabam.
static func previsao() -> Array:
	var l: Array = []
	if Jogo.tema_amanha != "":
		l.append(Dados.t("tema_marcado", {"cozinha": Dados.t("cozinha_" + Jogo.tema_amanha)}))
	if str(Jogo.rival.get("proxima", "")) != "":
		l.append(Dados.t("nav_prev_rival_" + str(Jogo.rival["proxima"]), {"nome": Dados.t("rival_nome")}))
	for id: String in Imperio.meus_terrenos():
		if Imperio.situacao(id) == "obra" and int(Imperio.meus_terrenos()[id]["obra"]["pronto"]) <= Jogo.dia + 1:
			l.append(Dados.t("nav_prev_obra", {"nome": Imperio.nome_terreno(id)}))
	return l


static func _noticias(pc: TelaComputador, area: VBoxContainer) -> void:
	_cabecalho(area, "noticias")
	var corpo := AppKit.linha(area, 14)
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := AppKit.rolagem(corpo)
	(v.get_parent() as Control).size_flags_stretch_ratio = 2.0
	var l := manchetes()
	for i in l.size():
		var n: Dictionary = l[i]
		var c := AppKit.cartao(v, Color("#E4EEF7") if i == 0 else Tema.LANCHONETE_CREME)
		(c.get_parent() as Control).name = "Noticia%d" % i
		c.add_child(AppKit.paragrafo(str(n["titulo"]), 28 if i == 0 else 21, (CORES_SITE["noticias"] as Color).darkened(0.25)))
		c.add_child(AppKit.paragrafo(str(n["texto"]), 18))
		if n["aba"] != "":
			var b := AppKit.botao(c, Dados.t("nav_ver_mais"), _abrir_aba.bind(pc, str(n["aba"]), str(n["lote"])), Tema.CREME, Vector2(140, 42), 16)
			b.name = "VerMais%d" % i
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var lado := AppKit.rolagem(corpo)
	var prev := AppKit.cartao(lado, Color("#FFF1C9"))
	prev.add_child(AppKit.paragrafo(Dados.t("nav_prev_titulo", {"d": Jogo.dia + 1}), 22))
	var amanha := previsao()
	for t in amanha if not amanha.is_empty() else [Dados.t("nav_prev_nada")]:
		prev.add_child(AppKit.paragrafo(str(t), 18))
	var livres := Imperio.terrenos().keys().filter(func(i): return Imperio.situacao(i) == "livre")
	if not livres.is_empty():
		var menor := INF
		for i in livres:
			menor = minf(menor, float(Imperio.terreno(i)["preco"]))
		var cl := AppKit.cartao(lado, Color("#DDF0E6"))
		cl.add_child(AppKit.paragrafo(Dados.t("nav_classificados"), 22))
		cl.add_child(AppKit.paragrafo(Dados.t("nav_classificados_txt", {"n": livres.size(), "v": Dados.reais(menor)}), 18))
		AppKit.botao(cl, Dados.t("nav_ver_lotes"), _abrir_aba.bind(pc, "imoveis", ""), Tema.CREME, Vector2(140, 44), 17).name = "VerLotes"


static func _abrir_aba(pc: TelaComputador, aba: String, lote := "") -> void:
	if lote != "":
		AppImoveis.filtro = "todos"
		AppImoveis.escolhido = lote
	pc._mostrar_aba(aba)


# --- Rede do bairro ---------------------------------------------------------------------------------

## Quem comeu hoje (do mais novo pro mais velho) e depois os clientes fixos que já vieram em outro dia:
## [{nome, fixo, nota, receita, texto, quando}].
static func posts() -> Array:
	var l: Array = []
	var de_hoje: Array = []
	var clientes: Array = Jogo.registro.get("clientes", [])
	for i in range(clientes.size() - 1, -1, -1):
		var c: Dictionary = clientes[i]
		var nome := str(c.get("nome", ""))
		var fixo := _fixo_de_nome(nome)
		var nota := float(c.get("nota", 0.0))
		if not fixo.is_empty():
			de_hoje.append(str(fixo["id"]))
		var prato := Dados.nome_receita(str(c.get("receita", "")))
		var texto := Dados.t("nav_post_%s_%d" % [faixa(nota), i % 2], {"receita": prato})
		if not fixo.is_empty():
			texto = _fala(fixo, nota) + "\n" + texto
		l.append({"nome": nome if not nome.begins_with("#") else Dados.t("nav_cliente", {"n": nome.trim_prefix("#")}), "fixo": fixo, "nota": nota,
			"texto": texto, "quando": Dados.t("nav_hoje")})
	for id: String in Jogo.fixos:
		var h: Dictionary = Jogo.fixos[id]
		var f := ClientesFixos.por_id(id)
		if f.is_empty() or id in de_hoje or not h.has("ultima_nota"):
			continue
		var dias := Jogo.dia - int(h.get("dia", Jogo.dia))
		l.append({"nome": str(f["nome"]), "fixo": f, "nota": float(h["ultima_nota"]), "texto": _fala(f, float(h["ultima_nota"])) + "\n" + Dados.t("nav_post_visitas", {"n": int(h.get("visitas", 1))}),
			"quando": Dados.t("nav_hoje") if dias <= 0 else Dados.t("nav_ontem") if dias == 1 else Dados.t("nav_dias_atras", {"n": dias})})
	return l


static func _fixo_de_nome(nome: String) -> Dictionary:
	for f: Dictionary in ClientesFixos.lista():
		if str(f.get("nome", "")) == nome:
			return f
	return {}


## A primeira fala dele pro caso (a mesma a cada visita à página).
static func _fala(fixo: Dictionary, nota: float) -> String:
	var falas: Array = fixo.get("falas", {}).get("recebeu" if nota >= 3.5 else "demorou", [])
	return str(falas[0]) if not falas.is_empty() else ""


static func _rede(area: VBoxContainer) -> void:
	_cabecalho(area, "rede")
	var v := AppKit.rolagem(area)
	var l := posts()
	if l.is_empty():
		var vazio := AppKit.cartao(v)
		var t := AppKit.paragrafo(Dados.t("nav_rede_vazia"), 20)
		t.name = "RedeVazia"
		vazio.add_child(t)
	for i in l.size():
		var p: Dictionary = l[i]
		var c := AppKit.cartao(v)
		(c.get_parent() as Control).name = "Post%d" % i
		var h := AppKit.linha(c, 14)
		h.add_child(_avatar(p))
		var meio := AppKit.coluna(h, 2)
		meio.add_child(AppKit.paragrafo("%s  ·  %s" % [p["nome"], p["quando"]], 20, (CORES_SITE["rede"] as Color).darkened(0.2)))
		meio.add_child(AppKit.paragrafo(str(p["texto"]), 18))
		var e := Tema.estrelas(float(p["nota"]), 24)
		e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(e)


## Retrato do cliente fixo, ou uma bolinha com a carinha da nota.
static func _avatar(p: Dictionary) -> Control:
	var tex: Texture2D = ClientesFixos.retrato(p["fixo"]) if not (p["fixo"] as Dictionary).is_empty() else null
	var c := Control.new()
	c.custom_minimum_size = Vector2(56, 56)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var nota := float(p["nota"])
	c.draw.connect(func():
		c.draw_circle(Vector2(28, 28), 28, (CORES_SITE["rede"] as Color).lerp(Color.WHITE, 0.6))
		if tex != null:
			var esc := 56.0 / maxf(tex.get_width(), tex.get_height())
			var t := tex.get_size() * esc
			c.draw_texture_rect(tex, Rect2((Vector2(56, 56) - t) / 2.0, t), false)
			return
		for x in [19.0, 37.0]:
			c.draw_circle(Vector2(x, 23), 3.5, Tema.TEXTO)
		if nota >= 3.5:
			c.draw_arc(Vector2(28, 30), 11, 0.3, PI - 0.3, 14, Tema.TEXTO, 3.0)
		elif nota >= 2.5:
			c.draw_line(Vector2(19, 38), Vector2(37, 38), Tema.TEXTO, 3.0)
		else:
			c.draw_arc(Vector2(28, 45), 11, PI + 0.4, TAU - 0.4, 14, Tema.TEXTO, 3.0))
	return c


# --- Pesquisa ---------------------------------------------------------------------------------------

## Sem maiúscula nem acento: "pao" acha "Pão".
static func _simples(t: String) -> String:
	var r := t.strip_edges().to_lower()
	for par: Array in [["áàâãä", "a"], ["éèêë", "e"], ["íìîï", "i"], ["óòôõö", "o"], ["úùûü", "u"], ["ç", "c"], ["ñ", "n"]]:
		for l in str(par[0]):
			r = r.replace(l, str(par[1]))
	return r


## [{tipo, id, nome, aba}]: "site", "ingrediente", "receita" ou "terreno". O que ainda não dá pra usar abre as Melhorias.
static func pesquisar(termo: String, loja: Loja = null) -> Array:
	var l: Array = []
	var alvo := _simples(termo)
	if alvo == "":
		return l
	var ramo := Dados.ramo(Jogo.ramo)
	var da_casa: Array = loja.receitas_da_loja() if loja != null else Jogo.receitas_disponiveis()
	for s in SITES:
		l.append({"tipo": "site", "id": s, "nome": Dados.t("nav_site_" + s), "aba": ""})
	for i in ramo.get("ingredientes", []):
		l.append({"tipo": "ingrediente", "id": str(i), "nome": Dados.nome_ingrediente(str(i)), "aba": "estoque" if Jogo.liberados.has(i) else "melhorias"})
	for r in ramo.get("cardapio", {}):
		l.append({"tipo": "receita", "id": str(r), "nome": Dados.nome_receita(str(r)), "aba": "cardapio" if da_casa.has(r) else "melhorias"})
	for t: String in Imperio.terrenos():
		l.append({"tipo": "terreno", "id": t, "nome": Imperio.nome_terreno(t), "aba": "imoveis"})
	l = l.filter(func(a): return _simples(a["nome"]).contains(alvo))
	l.sort_custom(func(a, b): return _simples(a["nome"]).find(alvo) * 1000 + str(a["nome"]).length() < _simples(b["nome"]).find(alvo) * 1000 + str(b["nome"]).length())
	return l


static func abrir_achado(pc: TelaComputador, a: Dictionary) -> void:
	match str(a["tipo"]):
		"site": ir(pc, str(a["id"]))
		"terreno": _abrir_aba(pc, "imoveis", str(a["id"]))
		"ingrediente":
			AppEstoque.filtro = "todos"
			pc.grupo_melhorias = "ingredientes"
			pc._mostrar_aba(str(a["aba"]))
		"receita":
			AppCardapio.filtro = "todas"
			var falta: bool = Dados.ramo(Jogo.ramo)["cardapio"][a["id"]].get("ingredientes", []).any(func(i): return not Jogo.liberados.has(i))
			pc.grupo_melhorias = "ingredientes" if falta else "equipamentos"
			pc._mostrar_aba(str(a["aba"]))


static func _busca(pc: TelaComputador, area: VBoxContainer, termo: String) -> void:
	var l := pesquisar(termo, pc.loja)
	area.add_child(AppKit.paragrafo(Dados.t("nav_achados" if not l.is_empty() else "nav_achou_nada", {"n": l.size(), "o": termo}), 22))
	var v := AppKit.rolagem(area)
	for i in mini(l.size(), MAX_ACHADOS):
		var a: Dictionary = l[i]
		var h := AppKit.linha(AppKit.cartao(v, Tema.LANCHONETE_CREME, 10), 14)
		var texto := AppKit.coluna(h, 0)
		texto.add_child(AppKit.paragrafo(str(a["nome"]), 21))
		texto.add_child(AppKit.paragrafo(_detalhe(a), 16, Tema.fraco(0.75)))
		AppKit.botao(h, Dados.t("nav_abrir"), abrir_achado.bind(pc, a), COR, Vector2(120, 46), 18).name = "Achado%d" % i
	if l.size() > MAX_ACHADOS:
		v.add_child(AppKit.paragrafo(Dados.t("nav_achados_mais", {"n": l.size() - MAX_ACHADOS}), 16, Tema.fraco(0.7)))


static func _detalhe(a: Dictionary) -> String:
	match str(a["tipo"]):
		"ingrediente": return Dados.t("nav_tipo_ingrediente") + "  ·  " + Dados.t("nav_ing_liberado" if a["aba"] == "estoque" else "nav_ing_fechado")
		"receita": return Dados.t("nav_tipo_receita") + "  ·  " + Dados.t("nav_receita_da_casa" if a["aba"] == "cardapio" else "nav_receita_falta")
		"terreno":
			var livre := Imperio.situacao(a["id"]) == "livre"
			return Dados.t("nav_tipo_terreno") + "  ·  " + ("R$ " + Dados.reais(float(Imperio.terreno(a["id"])["preco"])) if livre else Dados.t("imovel_sit_" + Imperio.situacao(a["id"])))
	return Dados.t("nav_tipo_" + str(a["tipo"]))
