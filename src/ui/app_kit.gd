class_name AppKit
extends RefCounted
## Peças que os aplicativos de gestão (banco, imóveis, rede) repetem: cartão, linha "rótulo — valor", selo, barra,
## seletor de opções e o gráfico de barras dos últimos dias.

const VERDE := Color("#3E8A5E")
const VERMELHO := Color("#C0392B")


static func rot(texto: String, tam := 20, cor: Color = Tema.TEXTO) -> Label:
	return TelaComputador._rot(texto, tam, cor)


## Texto que quebra linha dentro da largura que tiver.
static func paragrafo(texto: String, tam := 18, cor: Color = Tema.TEXTO) -> Label:
	var l := Tema.rotulo(texto, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func coluna(pai: Control, espaco := 8, crescer := true) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", espaco)
	if crescer:
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pai.add_child(v)
	return v


static func linha(pai: Control, espaco := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", espaco)
	pai.add_child(h)
	return h


## Cartão com a coluna de dentro.
static func cartao(pai: Control, cor: Color = Tema.LANCHONETE_CREME, margem := 16) -> VBoxContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(16)
	s.set_content_margin_all(margem)
	s.border_color = cor.darkened(0.1)
	s.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pai.add_child(p)
	return coluna(p, 6)


static func rolagem(pai: Control) -> VBoxContainer:
	var r := ScrollContainer.new()
	r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pai.add_child(r)
	return coluna(r, 8)


static func par(pai: Control, nome: String, valor: String, cor: Color = Tema.TEXTO, tam := 19) -> Label:
	var h := linha(pai)
	var n := rot(nome, tam, Tema.fraco(0.75))
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(n)
	var v := rot(valor, tam, cor)
	h.add_child(v)
	return v


static func dinheiro(v: float) -> String:
	return ("− " if v < -0.004 else "") + "R$ " + Dados.reais(absf(v))


static func cor_do_valor(v: float) -> Color:
	return VERDE if v >= 0.0 else VERMELHO


static func botao(pai: Control, texto: String, f: Callable, cor: Color = Tema.CREME, tam := Vector2(0, 50), letra := 19) -> Button:
	var b := Tema.botao(texto, f, tam)
	Tema.letra(b, letra)
	Tema.pintar_botao(b, cor)
	pai.add_child(b)
	return b


## Uma opção entre várias. `opcoes`: [[id, texto]].
static func escolha(pai: Control, opcoes: Array, atual: Variant, cor: Color, ao_mudar: Callable, largura := 110.0) -> HBoxContainer:
	var h := linha(pai, 6)
	for o in opcoes:
		botao(h, str(o[1]), func(): ao_mudar.call(o[0]), cor if o[0] == atual else Tema.CREME, Vector2(largura, 44), 17)
	return h


static func barra(pai: Control, fracao: float, cor: Color, alto := 14.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(80, alto)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.draw.connect(func():
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(int(alto / 2.0))
		s.bg_color = Color(0.3, 0.2, 0.15, 0.14)
		c.draw_style_box(s, Rect2(Vector2.ZERO, c.size))
		var f := clampf(fracao, 0.0, 1.0)
		if f > 0.0:
			var t := s.duplicate() as StyleBoxFlat
			t.bg_color = cor
			c.draw_style_box(t, Rect2(Vector2.ZERO, Vector2(maxf(c.size.x * f, alto), c.size.y))))
	pai.add_child(c)
	return c


## Lucro de cada dia, do mais velho pro mais novo; prejuízo desce da linha.
static func grafico(pai: Control, valores: Array, alto := 96.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(120, alto)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.draw.connect(func():
		var maior := 1.0
		var menor := 0.0
		for v in valores:
			maior = maxf(maior, float(v))
			menor = minf(menor, float(v))
		var esc := (alto - 26.0) / (maior - menor)
		var zero := 14.0 + maior * esc
		var larg := minf(c.size.x / maxf(valores.size(), 1.0), 74.0)
		var fonte := Tema.fonte()
		c.draw_line(Vector2(0, zero), Vector2(c.size.x, zero), Tema.fraco(0.35), 2.0)
		for i in valores.size():
			var v := float(valores[i])
			var topo := zero - maxf(v, 0.0) * esc
			var h := maxf(absf(v) * esc, 2.0)
			c.draw_rect(Rect2(i * larg + 5, topo, larg - 10, h), cor_do_valor(v))
			c.draw_string(fonte, Vector2(i * larg, topo - 3 if v >= 0.0 else zero + h + 13), str(int(v)), HORIZONTAL_ALIGNMENT_CENTER, larg, 13, Tema.TEXTO))
	pai.add_child(c)
	return c
