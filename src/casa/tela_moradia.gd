class_name TelaMoradia
extends TelaBase
## A ficha de uma moradia (na porta dela e no computador): planta desenhada, o que tem de diferente, preço e mudança.

const CORES := {"quarto": "#E9B3A0", "suite": "#E9B3A0", "hospedes": "#F0C9A8", "quarto_sala": "#F2D29B", "banheiro": "#A9D3DB", "cozinha": "#F3C98B",
	"sala": "#CFE0B8", "sala_cozinha": "#D9DDA8", "salao": "#CFE0B8", "escritorio": "#C9BBDD", "jogos": "#F1B6C4"}

var id := ""


func montar() -> void:
	painel.custom_minimum_size = Vector2(860, 0)
	titulo.text = Casa.nome(id)
	ficha(conteudo, id, loja, func(comprou: bool):
		if comprou:
			fechar()
		else:
			limpar_conteudo()
			montar())


## `depois(mudou)`: a tela dona se refaz (ou fecha).
static func ficha(pai: Control, id: String, loja: Loja, depois: Callable) -> void:
	var m := Casa.moradia(id)
	var h := AppKit.linha(pai, 18)
	h.add_child(planta(id, Vector2(330, 250)))
	var c := AppKit.coluna(h, 8)
	c.add_child(AppKit.paragrafo(Dados.t("casa_desc_" + id), 20))
	AppKit.par(c, Dados.t("casa_area"), "%d m²" % roundi(Casa.area(id)))
	AppKit.par(c, Dados.t("casa_comodos"), str((m["comodos"] as Dictionary).size()))
	AppKit.par(c, Dados.t("casa_deposito_cabe"), str(int(m["deposito"])))
	var extras := []
	for f: Array in m["fixos"]:
		if str(f[0]) in ["horta", "trofeus"]:
			extras.append(Dados.t("casa_tem_" + str(f[0])))
	if not extras.is_empty():
		AppKit.par(c, Dados.t("casa_diferencial"), ", ".join(extras), AppKit.VERDE)
	if id == Casa.atual():
		c.add_child(AppKit.rot(Dados.t("casa_mora_aqui"), 22, AppKit.VERDE))
	elif Casa.tem(id):
		AppKit.botao(c, Dados.t("casa_mudar"), func():
			Casa.mudar(id)
			Jogo.salvar()
			_festa(id)
			depois.call(true), AppKit.VERDE, Vector2(300, 62), 24).name = "Mudar"
	else:
		var motivo := Casa.motivo_comprar(id)
		var b := AppKit.botao(c, Dados.t("casa_comprar", {"v": AppKit.dinheiro(float(m["preco"]))}), func():
			if Casa.comprar(id):
				_festa(id)
				depois.call(true)
			else:
				depois.call(false), AppKit.VERDE, Vector2(340, 62), 24)
		b.name = "Comprar"
		b.disabled = motivo != ""
		c.add_child(AppKit.paragrafo(motivo if motivo != "" else Dados.t("casa_mudanca_leva"), 17, Tema.fraco()))


static func _festa(id: String) -> void:
	Visuais.tocar("comemoracao")
	Eventos.avisar(Dados.t("casa_mudou", {"nome": Casa.nome(id)}), "bom")


## A planta baixa, com os cômodos na cor deles e as paredes no traço.
static func planta(id: String, tam: Vector2) -> Control:
	var c := Control.new()
	c.name = "Planta"
	c.custom_minimum_size = tam
	c.draw.connect(func():
		var m := Casa.moradia(id)
		var l := Vector2(m["lado"][0], m["lado"][1])
		# a mesma escala pra todas (a da mansão): a diferença de tamanho aparece de verdade, sem sumir com a kitnet
		var f := minf((tam.x - 14) / l.x, (tam.y - 14) / l.y) * lerpf(0.55, 1.0, clampf(l.x / 17.0, 0.0, 1.0))
		var p0 := (tam - l * f) / 2
		var no := func(x: float, z: float) -> Vector2: return p0 + (Vector2(x, z) + l / 2) * f
		c.draw_rect(Rect2(p0, l * f).grow(5), Color("#6B4A3A"))
		c.draw_rect(Rect2(p0, l * f), Color("#EFE0C2"))
		var fonte := Tema.fonte()
		for k: String in m["comodos"]:
			var r: Array = m["comodos"][k]
			var a: Vector2 = no.call(r[0], r[1])
			var b: Vector2 = no.call(r[2], r[3])
			c.draw_rect(Rect2(a, b - a), Color(CORES[k]))
		for w: Array in m["paredes"]:
			c.draw_line(no.call(w[0], w[1]), no.call(w[2], w[3]), Color("#6B4A3A"), 4.0)
		for k: String in m["comodos"]:
			var r: Array = m["comodos"][k]
			var a: Vector2 = no.call(r[0], r[1])
			var b: Vector2 = no.call(r[2], r[3])
			var t := Dados.t("casa_comodo_" + k)
			var g := 14
			while g > 8 and fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x > b.x - a.x - 6:
				g -= 1
			var y := (a.y + b.y) / 2 + 5 if k != "quarto_sala" else b.y - 24
			c.draw_string(fonte, Vector2(a.x, y), t, HORIZONTAL_ALIGNMENT_CENTER, b.x - a.x, g, Color("#4A332A"))
		var px: Vector2 = no.call(float(m["porta"]), l.y / 2)
		c.draw_line(px - Vector2(0.5 * f, -2), px + Vector2(0.5 * f, 2), Color("#F6D98B"), 7.0))
	return c
