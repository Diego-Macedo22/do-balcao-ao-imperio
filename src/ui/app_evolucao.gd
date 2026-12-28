class_name AppEvolucao
extends RefCounted
## A evolução do estabelecimento em que o jogador está (Progressao): nível, título, XP, metas do próximo marco, o que cada nível
## dá, as especialidades e o histórico. O mesmo conteúdo serve à tela própria (TelaEvolucao: toque na barra de XP, tecla N ou
## pausa) e à aba Caminho do computador. A reputação aparece do lado, separada: é outra conta.

const COR := Color("#B5532E")
const PARTES := ["proximo", "recompensas", "escolhas", "historico"]

static var parte := "proximo"


## `refazer`: monta de novo quem chamou (trocou de aba, escolheu especialidade).
static func montar(area: Control, refazer: Callable) -> void:
	if not PARTES.has(parte):
		parte = "proximo"
	_cabeca(area)
	var h := AppKit.linha(area, 8)
	h.name = "Partes"
	for p: String in PARTES:
		var b := AppKit.botao(h, Dados.t("evo_aba_" + p), func():
			parte = p
			refazer.call(), Tema.DESTAQUE.darkened(0.1) if p == parte else Tema.CREME, Vector2(0, 52), 19)
		b.name = "Parte_" + p
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if p == "escolhas" and not Progressao.escolhas_pendentes().is_empty():
			b.text += "  ●"
	match parte:
		"proximo": _proximo(area)
		"recompensas": _recompensas(area)
		"escolhas": _escolhas(area, refazer)
		"historico": _historico(area)


## 12345 -> "12.345" (em inglês, "12,345").
static func inteiro(v: float) -> String:
	return Dados.reais(roundf(v)).left(-3)


static func titulo_da_casa(n: int) -> String:
	return Dados.t("evo_estagio_" + str(Progressao.estagio(n).get("id", "ponto")))


static func cor_do_estagio(n: int) -> Color:
	return Color(str(Progressao.estagio(n).get("cor", "#A9714B")))


## O selo redondo com o número do nível, na cor do título da casa.
static func selo(n: int, lado: float) -> Control:
	var c := Control.new()
	c.name = "Selo"
	c.custom_minimum_size = Vector2(lado, lado)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cor := cor_do_estagio(n)
	c.draw.connect(func():
		var m := c.size / 2.0
		var r := minf(m.x, m.y)
		c.draw_circle(m, r, cor.darkened(0.45), true, -1.0, true)
		c.draw_circle(m, r * 0.9, cor, true, -1.0, true)
		c.draw_circle(m, r * 0.72, Color("#FFF8EA"), true, -1.0, true)
		var f := Tema.fonte(true)
		var t := int(r * 0.92)
		var meio := (f.get_ascent(t) - f.get_descent(t)) / 2.0
		c.draw_string(f, Vector2(0, m.y + meio), str(n), HORIZONTAL_ALIGNMENT_CENTER, c.size.x, t, cor.darkened(0.6)))
	return c


## O texto debaixo da barra: quanto falta, se faltam só as metas, ou o topo.
static func situacao() -> String:
	if Jogo.nivel >= Progressao.nivel_max():
		return Dados.t("evo_topo")
	if Progressao.espera_metas():
		return Dados.t("evo_espera", {"n": Jogo.nivel + 1})
	return Dados.t("evo_falta", {"f": inteiro(maxi(Jogo.xp_do_nivel(Jogo.nivel + 1) - Jogo.xp, 0)), "n": Jogo.nivel + 1})


static func _cabeca(area: Control) -> void:
	var h := AppKit.linha(AppKit.cartao(area, Tema.LANCHONETE_CREME.lerp(cor_do_estagio(Jogo.nivel), 0.16), 12), 16)
	h.add_child(selo(Jogo.nivel, 92.0))
	var v := AppKit.coluna(h, 5)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var l := AppKit.linha(v)
	l.add_child(AppKit.rot(Dados.t("evo_nivel", {"n": Jogo.nivel}), 27, COR))
	var t := AppKit.rot("· " + titulo_da_casa(Jogo.nivel), 22, Tema.TEXTO)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.clip_text = true
	l.add_child(t)
	AppKit.barra(v, Jogo.progresso_nivel(), COR if not Progressao.espera_metas() else Color("#E0A030"), 22.0).name = "Barra"
	var b := AppKit.linha(v)
	var s := AppKit.rot(situacao(), 18, Tema.TEXTO)
	s.name = "Situacao"
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_child(s)
	var x := AppKit.rot(Dados.t("evo_xp_total", {"xp": inteiro(Jogo.xp)}), 18, Tema.fraco(0.8))
	x.name = "Total"
	b.add_child(x)
	h.add_child(VSeparator.new())
	var r := AppKit.coluna(h, 2, false)
	r.name = "Reputacao"
	r.custom_minimum_size.x = 226
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(AppKit.rot("%s: %s" % [Dados.t("evo_reputacao"), Dados.t("evo_rep_" + Progressao.nivel_de_reputacao(Jogo.reputacao))], 18, Tema.TEXTO))
	var e := AppKit.linha(r, 8)
	e.add_child(Tema.estrelas(Jogo.reputacao, 24))
	e.add_child(AppKit.rot(Dados.decimal(Jogo.reputacao), 18, Tema.fraco(0.8)))
	var d := AppKit.paragrafo(Dados.t("evo_reputacao_dica"), 14, Tema.fraco(0.75))
	r.add_child(d)


# --- Próximo nível --------------------------------------------------------------------------------

static func nome_da_meta(tipo: String) -> String:
	var k := "evo_m_%s_%s" % [tipo, Progressao.motor()]
	return Dados.t(k if Dados.textos.has(k) else "evo_m_" + tipo)


static func _valor_da_meta(tipo: String, v: float) -> String:
	return Dados.decimal(v) if tipo == "charme" else inteiro(v)


static func _proximo(area: Control) -> void:
	var colunas := AppKit.linha(area, 12)
	colunas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var esq := AppKit.rolagem(colunas)
	var dir := AppKit.rolagem(colunas)
	var m := Progressao.proximo_marco()
	var c := AppKit.cartao(esq, Tema.LANCHONETE_CREME, 14)
	c.get_parent().name = "Metas"
	if m == 0:
		c.add_child(AppKit.paragrafo(Dados.t("evo_sem_metas"), 20, AppKit.VERDE))
	else:
		var lista := Progressao.metas(m)
		c.add_child(AppKit.rot(Dados.t("evo_metas_titulo", {"n": m}), 22, COR))
		if Progressao.metas_feitas(m):
			c.add_child(AppKit.paragrafo(Dados.t("evo_metas_prontas"), 17, AppKit.VERDE))
		else:
			c.add_child(AppKit.paragrafo(Dados.t("evo_metas_precisa", {"p": Progressao.marco(m)["precisa"], "t": lista.size()}), 17))
		if m > Jogo.nivel + 1:
			c.add_child(AppKit.paragrafo(Dados.t("evo_metas_so_xp", {"n": Jogo.nivel + 1}), 16, Tema.fraco(0.75)))
		for x: Dictionary in lista:
			var v := AppKit.coluna(c, 2)
			v.name = "Meta_" + str(x["tipo"])
			var cor := AppKit.VERDE if x["feita"] else Tema.TEXTO
			AppKit.par(v, ("✓ " if x["feita"] else "") + nome_da_meta(x["tipo"]), "%s / %s" % [_valor_da_meta(x["tipo"], x["tem"]), _valor_da_meta(x["tipo"], x["alvo"])], cor, 18)
			AppKit.barra(v, float(x["tem"]) / maxf(float(x["alvo"]), 0.01), AppKit.VERDE if x["feita"] else COR, 10.0)
	esq.add_child(AppKit.paragrafo(Dados.t("evo_como"), 16, Tema.fraco(0.75)))
	if Jogo.nivel >= Progressao.nivel_max():
		return
	_cartao_do_nivel(dir, Jogo.nivel + 1, Dados.t("evo_ganha_titulo", {"n": Jogo.nivel + 1}), true)
	var g := grande_depois(Jogo.nivel + 1)
	if g > 0:
		_cartao_do_nivel(dir, g, Dados.t("evo_grande_titulo", {"n": g}), false)


## O próximo nível grande depois de `n`: título novo, especialidade, sistema ou prédio.
static func grande_depois(n: int) -> int:
	for k in range(n + 1, Progressao.nivel_max() + 1):
		if Dados.evolucao["escolhas"].has(str(k)) or not AppRede.sistemas_do_nivel(k).is_empty():
			return k
	return 0


## O que o nível `n` dá, em um cartão. O que é da empresa e ela já alcançou por outra unidade aparece marcado.
static func _cartao_do_nivel(pai: Control, n: int, nome: String, destaque: bool) -> void:
	var c := AppKit.cartao(pai, Tema.LANCHONETE_CREME.lerp(COR, 0.18) if destaque else Tema.LANCHONETE_CREME, 12)
	c.get_parent().name = "Nivel_%d" % n
	if n <= Jogo.nivel:
		c.get_parent().modulate = Color(1, 1, 1, 0.75)
	c.add_child(AppKit.rot(nome, 21, AppKit.VERDE if n <= Jogo.nivel else COR))
	var tem := n > Jogo.nivel and n <= Progressao.nivel_rede()
	for g: Dictionary in recompensas(n):
		var da_casa: bool = g.get("casa", false)
		var t: String = g["texto"] if g.has("texto") else "%s: %s" % [Dados.t(g["grupo"]), ", ".join(g["itens"])]
		var ja: bool = (n > Jogo.nivel and n + Jogo.base_do_ramo() - 1 <= Jogo.nivel_aqui()) if g.get("ramo", false) else (tem and not da_casa)
		if ja:
			t += " (%s)" % Dados.t("evo_ja_tem")
		c.add_child(AppKit.paragrafo(t, 17, Tema.fraco(0.7) if ja else Tema.TEXTO))


## Tudo o que o nível `n` dá: {grupo, itens, casa}. `casa` = vale só nesta unidade; o resto é da empresa inteira.
static func recompensas(n: int) -> Array:
	var r: Array = []
	for e in Dados.evolucao.get("estagios", []):
		if int(e["nivel"]) == n and n > 1:
			r.append({"grupo": "evo_estagio_novo", "itens": [], "casa": true, "texto": Dados.t("evo_estagio_novo", {"nome": Dados.t("evo_estagio_" + str(e["id"]))})})
	var v: Dictionary = Dados.evolucao.get("vantagens", {}).get(str(n), {})
	if not v.is_empty():
		r.append({"grupo": "caminho_vantagem", "itens": texto_do_bonus(v), "casa": true})
	if Dados.evolucao.get("escolhas", {}).has(str(n)):
		r.append({"grupo": "caminho_escolha", "itens": [Dados.t("evo_escolha_item")], "casa": true})
	r.append_array(AppRede.do_ramo(n))
	r.append_array(AppRede.do_nivel(n))
	return r


static func texto_do_bonus(b: Dictionary) -> Array:
	return b.keys().map(func(k): return Dados.t("evo_v_" + str(k), {"p": Dados.decimal(float(b[k]) * 100.0).trim_suffix(",0").trim_suffix(".0")}))


# --- Recompensas ----------------------------------------------------------------------------------

static func _recompensas(area: Control) -> void:
	var v := AppKit.rolagem(area)
	# o que vem pela frente primeiro; o que já é seu fica no fim
	for n: int in range(Jogo.nivel + 1, Progressao.nivel_max() + 1) + range(Jogo.nivel, 0, -1):
		var falta := Jogo.xp_do_nivel(n) - Jogo.xp
		var t := Dados.t("evo_nivel", {"n": n})
		if n <= Jogo.nivel:
			t += "  ✓"
		elif falta > 0:
			t += "  ·  %s XP" % inteiro(Jogo.xp_do_nivel(n))
		_cartao_do_nivel(v, n, t, n == Jogo.nivel + 1)


# --- Especialidades -------------------------------------------------------------------------------

static func _escolhas(area: Control, refazer: Callable) -> void:
	area.add_child(AppKit.paragrafo(Dados.t("evo_escolha_dica"), 17, Tema.fraco(0.85)))
	var v := AppKit.rolagem(area)
	for k: String in Dados.evolucao.get("escolhas", {}):
		var n := int(k)
		var aberto := Jogo.nivel >= n
		var feita := str((Progressao.estado()["escolhas"] as Dictionary).get(k, ""))
		var c := AppKit.cartao(v, Tema.LANCHONETE_CREME.lerp(COR, 0.18) if aberto and feita == "" else Tema.LANCHONETE_CREME, 12)
		c.get_parent().name = "Escolha_" + k
		if not aberto:
			c.get_parent().modulate = Color(1, 1, 1, 0.72)
		c.add_child(AppKit.rot(Dados.t("evo_nivel", {"n": n}) + ("" if aberto else "  ·  " + Dados.t("evo_abre_no", {"n": n})), 19, COR))
		var h := AppKit.linha(c, 10)
		for id: String in Dados.evolucao["escolhas"][k]:
			var minha := id == feita
			var o := AppKit.cartao(h, Tema.LANCHONETE_CREME.lerp(AppKit.VERDE, 0.25) if minha else Tema.CREME, 10)
			o.size_flags_stretch_ratio = 1.0
			o.add_child(AppKit.rot(Dados.t("evo_e_" + id) + ("  ✓" if minha else ""), 18, AppKit.VERDE if minha else Tema.TEXTO))
			var p := AppKit.paragrafo(", ".join(texto_do_bonus(Dados.evolucao["escolhas"][k][id])), 16)
			p.size_flags_vertical = Control.SIZE_EXPAND_FILL
			o.add_child(p)
			if aberto and not minha:
				var b := AppKit.botao(o, Dados.t("evo_escolher") if feita == "" else Dados.t("evo_trocar", {"v": AppKit.dinheiro(Progressao.preco_troca(n))}), func():
					if Progressao.escolher(n, id):
						Visuais.tocar("comemoracao")
					refazer.call(), Tema.SUCESSO.darkened(0.1) if feita == "" else Tema.CREME, Vector2(0, 48), 17)
				b.name = "Escolher_" + id
				b.disabled = feita != "" and Jogo.dinheiro < Progressao.preco_troca(n)


# --- Histórico ------------------------------------------------------------------------------------

static func _historico(area: Control) -> void:
	var p := Progressao.estado()
	if (p["historico"] as Array).is_empty():
		area.add_child(AppKit.paragrafo(Dados.t("evo_historico_vazio"), 20))
		return
	var colunas := AppKit.linha(area, 12)
	colunas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var esq := AppKit.rolagem(colunas)
	var dias: Array = (p["dias"] as Array).duplicate()
	var hoje: Dictionary = p["hoje"]
	if int(hoje.get("dia", -1)) == Jogo.dia and (dias.is_empty() or int(dias[-1]["dia"]) != Jogo.dia):
		dias.append({"dia": Jogo.dia, "cat": hoje.get("cat", {})})
	var c := AppKit.cartao(esq, Tema.LANCHONETE_CREME, 12)
	c.add_child(AppKit.rot(Dados.t("evo_historico_dias"), 20, COR))
	_grafico(c, dias)
	var c2 := AppKit.cartao(esq, Tema.LANCHONETE_CREME, 12)
	c2.add_child(AppKit.rot(Dados.t("evo_historico_tipos"), 20, COR))
	var total: Dictionary = p["total"]
	var soma := 0
	for k in total:
		soma += int(total[k])
	var cats: Array = (Dados.evolucao["categorias"] as Dictionary).keys().filter(func(k): return int(total.get(k, 0)) > 0)
	cats.sort_custom(func(a, b): return int(total[a]) > int(total[b]))
	for k: String in cats:
		var h := AppKit.linha(c2, 8)
		var n := AppKit.rot(Dados.t("evo_cat_" + k), 17)
		n.custom_minimum_size.x = 170
		h.add_child(n)
		AppKit.barra(h, float(total[k]) / int(total[cats[0]]), cor_da_categoria(k), 14.0)
		var q := AppKit.rot("%s  %d%%" % [inteiro(int(total[k])), roundi(100.0 * int(total[k]) / maxi(soma, 1))], 17, Tema.fraco(0.85))
		q.custom_minimum_size.x = 118
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(q)
	var dir := AppKit.rolagem(colunas)
	var dia := -1
	var cartao: VBoxContainer
	for x: Dictionary in p["historico"]:
		if int(x["dia"]) != dia:
			dia = int(x["dia"])
			cartao = AppKit.cartao(dir, Tema.LANCHONETE_CREME, 12)
			cartao.add_child(AppKit.rot(Dados.t("evo_historico_dia", {"n": dia}), 19, COR))
		AppKit.par(cartao, Dados.t("evo_a_" + str(x["id"])) + (" ×%d" % int(x["n"]) if int(x["n"]) > 1 else ""), "+%s" % inteiro(int(x["xp"])), AppKit.VERDE, 17)


static func cor_da_categoria(k: String) -> Color:
	return Color(str(Dados.evolucao["categorias"].get(k, {}).get("cor", "#D64545")))


## Uma coluna por dia, empilhada por categoria (as cores são as da lista de baixo), com o total em cima.
static func _grafico(pai: Control, dias: Array) -> void:
	var c := Control.new()
	c.name = "Grafico"
	c.custom_minimum_size = Vector2(120, 150)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var somas := dias.map(func(d): return (d["cat"] as Dictionary).values().reduce(func(a, b): return int(a) + int(b), 0))
	c.draw.connect(func():
		var maior := maxi(somas.max(), 1)
		var alto := c.size.y - 40.0
		var larg := minf(c.size.x / maxf(dias.size(), 1.0), 56.0)
		var f := Tema.fonte()
		for i in dias.size():
			var y := c.size.y - 20.0
			for k: String in Dados.evolucao["categorias"]:
				var h := alto * int((dias[i]["cat"] as Dictionary).get(k, 0)) / maior
				if h >= 0.5:
					c.draw_rect(Rect2(i * larg + 3, y - h, larg - 6, maxf(h - 1.0, 1.0)), cor_da_categoria(k))
					y -= h
			c.draw_string(f, Vector2(i * larg, y - 4), str(somas[i]) if somas[i] < 10000 else "%dk" % (somas[i] / 1000), HORIZONTAL_ALIGNMENT_CENTER, larg, 13, Tema.TEXTO)
			c.draw_string(f, Vector2(i * larg, c.size.y - 4), str(int(dias[i]["dia"])), HORIZONTAL_ALIGNMENT_CENTER, larg, 13, Tema.fraco(0.75))
		c.draw_line(Vector2(0, c.size.y - 19), Vector2(c.size.x, c.size.y - 19), Tema.fraco(0.35), 2.0))
	pai.add_child(c)
