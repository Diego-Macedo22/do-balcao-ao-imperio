class_name AppVaral
extends RefCounted
## A tela do Varal (RedeVaral tem as regras): o mural com os posts pendurados à esquerda e, à direita, a sua conta e o que dá pra publicar.
## É a mesma tela no aplicativo do computador e no site da rede dentro da Janelinha; as avaliações vêm de AppNavegador.posts().

const COR := Color("#7B4BB7")
const PAPEL := {"bom": Color("#FFF8E7"), "papo": Color("#EEF4FA"), "ruim": Color("#FBE6DC"), "rival": Color("#EDE3F7")}
const ALTO := 56.0  # botão que o dedo acerta
const AVALIACOES := 6

static var respondendo := 0  # o post com as três respostas abertas
static var compondo := ""  # o que está sendo publicado: "", foto, promo, rival
static var escolha := {}
static var _vistas := 0  # o que era novo quando a tela abriu fica marcado até sair dela
static var _dono := 0


static func montar(pc: TelaComputador, area: VBoxContainer) -> void:
	if _dono != pc.get_instance_id():
		_dono = pc.get_instance_id()
		respondendo = 0
		compondo = ""
		_vistas = int(RedeVaral.estado()["lidas"])
	elif RedeVaral.novas() > 0:
		_vistas = int(RedeVaral.estado()["lidas"])
	RedeVaral.ler()
	pc.atualizar_selo_varal()
	var corpo := AppKit.linha(area, 14)
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var mural := AppKit.rolagem(corpo)
	var rolo := mural.get_parent() as ScrollContainer
	rolo.name = "Mural"
	rolo.size_flags_stretch_ratio = 2.1
	_mural(pc, mural)
	var lado := AppKit.rolagem(corpo)
	_conta(lado)
	if compondo != "":
		_compor(pc, lado)
	else:
		_publicar(pc, lado)


## Redesenha sem perder o lugar da rolagem.
static func _de_novo(pc: TelaComputador) -> void:
	var antes := pc._area.find_child("Mural", true, false) as ScrollContainer
	var y := antes.scroll_vertical if antes != null else 0
	pc._mostrar_aba(pc._aba)
	await pc.get_tree().process_frame
	if not is_instance_valid(pc) or not is_instance_valid(pc._area):
		return
	for m in pc._area.find_children("Mural*", "ScrollContainer", true, false):
		if not m.is_queued_for_deletion():
			(m as ScrollContainer).scroll_vertical = y


# --- Mural ------------------------------------------------------------------------------------------

static func _secao(v: Control, chave: String) -> void:
	v.add_child(AppKit.rot(Dados.t("soc_" + chave), 22, COR.darkened(0.15)))


static func _mural(pc: TelaComputador, v: VBoxContainer) -> void:
	var de_hoje := RedeVaral.posts().filter(func(p): return int(p["dia"]) == Jogo.dia)
	var velhos := RedeVaral.posts().filter(func(p): return int(p["dia"]) != Jogo.dia)
	if not de_hoje.is_empty():
		_secao(v, "secao_hoje")
	elif velhos.is_empty():
		AppKit.cartao(v).add_child(AppKit.paragrafo(Dados.t("soc_vazio"), 20))
	for p in de_hoje:
		_post(pc, v, p)
	_secao(v, "secao_comeu")
	_avaliacoes(v)
	if not velhos.is_empty():
		_secao(v, "secao_outros")
	for p in velhos:
		_post(pc, v, p)


static func _avaliacoes(v: VBoxContainer) -> void:
	var l := AppNavegador.posts()
	if l.is_empty():
		var t := AppKit.paragrafo(Dados.t("nav_rede_vazia"), 18)
		t.name = "RedeVazia"
		AppKit.cartao(v).add_child(t)
	for i in mini(l.size(), AVALIACOES):
		var p: Dictionary = l[i]
		var c := AppKit.cartao(v, Tema.LANCHONETE_CREME, 12)
		(c.get_parent() as Control).name = "Post%d" % i
		var h := AppKit.linha(c, 14)
		h.add_child(AppNavegador._avatar(p))
		var meio := AppKit.coluna(h, 2)
		meio.add_child(AppKit.paragrafo("%s  ·  %s" % [p["nome"], p["quando"]], 19, COR.darkened(0.2)))
		meio.add_child(AppKit.paragrafo(str(p["texto"]), 18))
		var e := Tema.estrelas(float(p["nota"]), 24)
		e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(e)


static func _quando(dia: int) -> String:
	var dias := Jogo.dia - dia
	return Dados.t("nav_hoje") if dias <= 0 else Dados.t("nav_ontem") if dias == 1 else Dados.t("nav_dias_atras", {"n": dias})


static func _post(pc: TelaComputador, v: VBoxContainer, p: Dictionary) -> void:
	var n := int(p["n"])
	var meu := str(p["autor"]["t"]) == "loja"
	var c := AppKit.cartao(v, Color("#E3F1E4") if meu else PAPEL.get(str(p["h"]), PAPEL["bom"]))
	var folha := c.get_parent() as Control
	folha.name = "Varal%d" % n
	_prender(folha, n > _vistas and not meu)
	var h := AppKit.linha(c, 14)
	h.add_child(avatar(p["autor"]))
	var meio := AppKit.coluna(h, 4)
	meio.add_child(AppKit.paragrafo("%s  ·  %s" % [RedeVaral.nome_autor(p["autor"]), _quando(int(p["dia"]))], 19, COR.darkened(0.2)))
	meio.add_child(AppKit.paragrafo(RedeVaral.texto(p), 22))
	var receita := str(p["a"].get("receita", ""))
	if receita != "" and str(p["tipo"]) in ["selfie", "meu_foto", "meu_promo"]:
		h.add_child(_polaroide(receita))
	for com: Dictionary in p["cont"]:
		var linha := AppKit.linha(meio, 8)
		linha.add_child(avatar(com["autor"], 34.0))
		linha.add_child(AppKit.paragrafo("%s: %s" % [RedeVaral.nome_autor(com["autor"]), RedeVaral.frase(com["k"], int(com["v"]))], 17, Tema.fraco(0.9)))
	var acoes := AppKit.linha(meio, 10)
	if meu:
		acoes.add_child(AppKit.rot("❤ %d" % int(p["curtidas"]), 19, Tema.fraco(0.8)))
	else:
		var b := AppKit.botao(acoes, "❤ %s · %d" % [Dados.t("soc_curtir"), int(p["curtidas"])], func():
			RedeVaral.curtir(n)
			Visuais.tocar("pop_ui", -4.0)
			_de_novo(pc), Tema.CREME, Vector2(170, ALTO), 18)
		b.name = "Curtir%d" % n
		b.disabled = bool(p["curti"])
	if not RedeVaral.pode_responder(p):
		return
	if respondendo != n:
		AppKit.botao(acoes, Dados.t("soc_responder"), func():
			respondendo = n
			_de_novo(pc), COR.lerp(Color.WHITE, 0.55), Vector2(170, ALTO), 18).name = "Responder%d" % n
		return
	AppKit.botao(acoes, Dados.t("soc_deixar"), func():
		respondendo = 0
		_de_novo(pc), Tema.CREME, Vector2(170, ALTO), 18).name = "Deixar"
	for o: Dictionary in RedeVaral.opcoes(p):
		var tom := str(o["tom"])
		_frase(meio, tom, str(o["texto"]), func():
			respondendo = 0
			RedeVaral.responder(n, tom)
			Visuais.tocar("pop_ui", -2.0)
			_de_novo(pc)).name = "Tom_" + tom


## Uma resposta pronta: o tom em cima, a frase que vai sair embaixo. O cartão inteiro é o botão.
static func _frase(pai: Control, tom: String, texto: String, f: Callable) -> Button:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Tema.pintar_botao(b, Color.WHITE)
	b.pressed.connect(f)
	pai.add_child(b)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for l in ["left", "right"]:
		m.add_theme_constant_override("margin_" + l, 16)
	for l in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + l, 8)
	b.add_child(m)
	var v := AppKit.coluna(m, 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for l in [AppKit.rot(Dados.t("soc_tom_" + tom), 16, COR), AppKit.paragrafo(texto, 18)]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	var crescer := func(): b.custom_minimum_size.y = maxf(ALTO + 12.0, m.get_combined_minimum_size().y + 6.0)
	m.minimum_size_changed.connect(crescer)
	crescer.call()
	return b


## A corda e o pregador em cima da folha; o pregador vermelho é post novo.
static func _prender(folha: Control, nova: bool) -> void:
	folha.draw.connect(func():
		var x := folha.size.x - 46.0
		folha.draw_line(Vector2(0, 5), Vector2(folha.size.x, 5), Color("#B99B6B", 0.8), 2.5, true)
		folha.draw_rect(Rect2(x, -4, 12, 28), Tema.ALERTA if nova else Color("#D8A764"))
		folha.draw_rect(Rect2(x + 4.5, -4, 3, 28), Color(0, 0, 0, 0.18))
		folha.draw_rect(Rect2(x - 1, 6, 14, 4), Color("#8A8F99")))


static func _polaroide(receita: String) -> Control:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color.WHITE
	s.set_corner_radius_all(4)
	s.set_content_margin_all(8)
	s.content_margin_bottom = 20
	s.shadow_color = Color(0, 0, 0, 0.18)
	s.shadow_size = 5
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var f := AppCardapio._foto("prato_" + receita, 96)
	f.custom_minimum_size.x = 104
	p.add_child(f)
	return p


## Retrato de quem tem; dos outros, a cor e a inicial. O perfil falso tem um bigode que não engana ninguém.
static func avatar(a: Dictionary, lado := 60.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(lado, lado)
	c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var id := str(a["id"])
	var t := str(a["t"])
	var fixo := ClientesFixos.por_id(id) if t == "gente" else {}
	var foto: Texture2D = ClientesFixos.retrato(fixo) if not fixo.is_empty() else null
	var cor := Color("#8E7CC3")
	match t:
		"viz": cor = Color(str(RedeVaral.dados()["vizinhos"].get(id, "#8E7CC3")))
		"loja": cor = Color("#3E8A5E")
		"num": cor = Color("#7F9BB3")
		"big": cor = Color("#F0CDA8")
		"ladrao": cor = Color(str(Seguranca.cfg()["ladroes"].get(id, {}).get("gorro", "#2F3A56")))
		"gente": cor = Color.from_hsv(float(absi(id.hash()) % 100) / 100.0, 0.45, 0.65)
	var letra := RedeVaral.nome_autor(a).left(1).to_upper() if t != "num" else id
	c.draw.connect(func():
		var m := Vector2.ONE * lado / 2.0
		c.draw_circle(m, lado / 2.0, cor)
		if foto != null:
			var esc := lado / maxf(foto.get_width(), foto.get_height())
			var tam := foto.get_size() * esc
			c.draw_texture_rect(foto, Rect2(m - tam / 2.0, tam), false)
			return
		if t == "big":
			var u := lado / 60.0
			for x in [-10.0, 10.0]:
				c.draw_circle(m + Vector2(x, -9) * u, 7.5 * u, Color("#2B2622"), false, 2.5 * u, true)
				c.draw_circle(m + Vector2(x, -9) * u, 2.5 * u, Color("#2B2622"))
				c.draw_circle(m + Vector2(x * 0.75, 9) * u, 7.0 * u, Color("#4A2E1F"))
				c.draw_circle(m + Vector2(x * 1.7, 6) * u, 4.0 * u, Color("#4A2E1F"))
			return
		var tam_l := int(lado * (0.5 if letra.length() < 3 else 0.36))
		var fonte := Tema.fonte(true)
		c.draw_string(fonte, Vector2(0, lado / 2.0 + tam_l * 0.36), letra, HORIZONTAL_ALIGNMENT_CENTER, lado, tam_l, Color.WHITE))
	return c


# --- A sua conta ------------------------------------------------------------------------------------

static func _conta(v: VBoxContainer) -> void:
	var c := AppKit.cartao(v, Color("#EDE3F7"))
	var h := AppKit.linha(c, 12)
	var eu := {"t": "loja", "id": Imperio.atual()}
	h.add_child(avatar(eu))
	var m := AppKit.coluna(h, 0)
	m.add_child(AppKit.paragrafo(Imperio.nome(Imperio.atual()), 20))
	var s := AppKit.rot(Dados.t("soc_seguidores", {"n": RedeVaral.seguidores()}), 22, COR)
	s.name = "Seguidores"
	m.add_child(s)
	var pct := (RedeVaral.mult_movimento(Imperio.atual()) - 1.0) * 100.0
	c.add_child(AppKit.paragrafo(Dados.t("soc_efeito_zero") if absf(pct) < 0.5 else Dados.t("soc_efeito_mais" if pct > 0.0 else "soc_efeito_menos", {"n": roundi(absf(pct))}), 17,
		AppKit.cor_do_valor(pct) if absf(pct) >= 0.5 else Tema.fraco(0.75)))
	var pr := RedeVaral.promo()
	if not pr.is_empty():
		var a := AppKit.cartao(v, Color("#FFF1C9"))
		a.add_child(AppKit.paragrafo(Dados.t("soc_promo_no_ar", {"receita": Dados.nome_receita(pr["receita"]), "n": int(pr["desc"])}), 20))
		a.add_child(AppKit.paragrafo(Dados.t("soc_promo_vieram", {"n": int(pr["vieram"]), "v": Dados.reais(float(pr["dado"]))}), 17))


static func _publicar(pc: TelaComputador, v: VBoxContainer) -> void:
	var c := AppKit.cartao(v)
	c.add_child(AppKit.paragrafo(Dados.t("soc_resta", {"n": (RedeVaral.hoje()["meus"] as Array).size(), "m": int(RedeVaral.regra("publicar_dia", 2))}), 18))
	var tipos := ["foto", "loja", "promo", "rival", "obrigado"]
	if Negocio.atual().eh_varejo():
		tipos = ["loja", "rival", "obrigado"]  # sem cozinha não tem prato
	if RedeVaral.motivo("prova") == "":
		tipos.push_front("prova")  # a câmera pegou o Seu Bigode no flagra
	for t: String in tipos:
		var falta := RedeVaral.motivo(t)
		var b := AppKit.botao(c, Dados.t("soc_pub_" + t), func():
			if t in ["loja", "obrigado", "prova"]:
				_vai(pc, t, {"estrelas": pc.loja.charme_estrelas() if pc.loja != null else 0.0})
				return
			compondo = t
			escolha = {}
			_de_novo(pc), COR.lerp(Color.WHITE, 0.6), Vector2(0, ALTO), 20)
		b.name = "Pub_" + t
		b.disabled = falta != ""
		if falta != "" and falta != "soc_nao_limite":
			c.add_child(AppKit.paragrafo(Dados.t(falta), 15, Tema.fraco(0.7)))
	c.add_child(AppKit.paragrafo(Dados.t("soc_nao_limite" if RedeVaral.motivo("loja") == "soc_nao_limite" else "soc_sem_pressa"), 15, Tema.fraco(0.7)))


static func _vai(pc: TelaComputador, tipo: String, d: Dictionary) -> void:
	compondo = ""
	if not RedeVaral.publicar(tipo, d).is_empty():
		Visuais.tocar("camera_troca" if tipo in ["foto", "loja", "prova"] else "pop_ui", -4.0)
	await _de_novo(pc)
	if is_instance_valid(pc) and is_instance_valid(pc._area):  # o seu post acabou de ser pendurado: mostra ele
		for m in pc._area.find_children("Mural*", "ScrollContainer", true, false):
			(m as ScrollContainer).scroll_vertical = 0


static func _compor(pc: TelaComputador, v: VBoxContainer) -> void:
	var c := AppKit.cartao(v)
	c.add_child(AppKit.paragrafo(Dados.t("soc_pub_" + compondo), 24, COR.darkened(0.15)))
	if compondo == "rival":
		c.add_child(AppKit.paragrafo(Dados.t("soc_escolha_tom"), 18))
		for tom: String in RedeVaral.TONS:
			_frase(c, tom, RedeVaral.frase("m_rival_" + tom, 1), func(): _vai(pc, "rival", {"tom": tom})).name = "Tom_" + tom
	else:
		var lista: Array = RedeVaral.pratos_de_hoje().keys() if compondo == "foto" else RedeVaral.pratos(pc.loja)
		c.add_child(AppKit.paragrafo(Dados.t("soc_escolha_prato"), 18))
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 8)
		c.add_child(g)
		for r: String in lista:
			if escolha.has("receita") and escolha["receita"] != r:
				continue  # escolhido: os outros saem da frente
			g.add_child(_prato(pc, r))
		if compondo == "promo" and escolha.has("receita"):
			_desconto(pc, c)
	AppKit.botao(c, Dados.t("soc_voltar"), func():
		if escolha.is_empty():
			compondo = ""
		escolha = {}
		_de_novo(pc), Tema.CREME, Vector2(0, ALTO), 19).name = "VoltarPublicar"


static func _prato(pc: TelaComputador, r: String) -> Button:
	var b := Button.new()
	b.name = "Prato_" + r
	b.custom_minimum_size = Vector2(0, 128)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Tema.pintar_botao(b, Color.WHITE)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(AppCardapio._foto("prato_" + r, 78))
	v.add_child(AppCardapio._centro(Dados.nome_receita(r), 16))
	b.pressed.connect(func():
		if compondo == "foto":
			_vai(pc, "foto", {"receita": r})
		else:
			escolha = {"receita": r}
			_de_novo(pc))
	return b


static func _desconto(pc: TelaComputador, c: VBoxContainer) -> void:
	var r := str(escolha["receita"])
	c.add_child(AppKit.paragrafo(Dados.t("soc_escolha_desc"), 18))
	var h := AppKit.linha(c, 8)
	for d in RedeVaral.regra("descontos", []):
		var b := AppKit.botao(h, "%d%%" % int(d), func():
			escolha["desc"] = int(d)
			_de_novo(pc), COR.lerp(Color.WHITE, 0.45) if int(escolha.get("desc", 0)) == int(d) else Tema.CREME, Vector2(0, ALTO), 20)
		b.name = "Desc_%d" % int(d)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not escolha.has("desc"):
		return
	var a := Jogo.preco_receita(r)
	c.add_child(AppKit.paragrafo(Dados.t("soc_promo_conta", {"receita": Dados.nome_receita(r), "a": Dados.reais(a), "b": Dados.reais(snappedf(a * (1.0 - int(escolha["desc"]) / 100.0), 0.5))}), 18))
	if RedeVaral.cansou("promo:" + r):
		c.add_child(AppKit.paragrafo(Dados.t("soc_promo_cansou"), 16, Tema.ALERTA))
	AppKit.botao(c, Dados.t("soc_publicar"), func(): _vai(pc, "promo", escolha.duplicate()), Tema.SUCESSO, Vector2(0, ALTO + 6), 21).name = "PublicarPromo"
