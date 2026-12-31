class_name Ambiente
extends RefCounted
## Como é ficar na loja: seis notas de 0 a 1 (decoração, conforto, diversão, luz, limpeza e espaço). Cada uma enche com coisas
## DIFERENTES: a cópia vale metade da anterior e passar de 1 não rende nada, então o que falta melhora mais que repetir o que
## já tem. O efeito é pequeno de propósito: até +0,25 (ou -0,2) na nota do cliente e um pouco de paciência.

const PARTES := ["decoracao", "conforto", "diversao", "luz", "limpeza", "espaco"]
const PESO := {"decoracao": 1.2, "conforto": 1.0, "diversao": 0.9, "luz": 0.7, "limpeza": 1.3, "espaco": 0.9}
## pedaço do id -> quanto a primeira peça vale
const CONFORTO := {"poltrona": 0.4, "puff": 0.35, "booth": 0.35, "tapete": 0.25, "provador": 0.3, "banco_prova": 0.3, "cadeira": 0.2, "banqueta": 0.2, "estante_retirada": 0.15}
const DIVERSAO := {"tv_": 0.4, "jukebox": 0.4, "aquario": 0.4, "fliperama": 0.4, "mesa_rpg": 0.45, "maquina_brindes": 0.3, "totem_": 0.3, "robo_lata": 0.25, "mini_gol": 0.4,
	"esteira_teste": 0.35, "tabela_basquete": 0.4, "placar_eletronico": 0.3, "mesa_gamer": 0.4, "mesa_demonstracao": 0.3, "pombo_ligeiro": 0.3, "mapa_rotas": 0.25, "manequim": 0.15}
const VALE_JANELA := 0.3

static var _guardado := {}  # loja -> [quando, notas]


## {parte: 0..1}, conferido no máximo de 2 em 2 segundos.
static func medir(loja: Loja) -> Dictionary:
	var agora := Time.get_ticks_msec()
	var g: Array = _guardado.get(loja.get_instance_id(), [])
	if not g.is_empty() and agora - int(g[0]) < 2000:
		return g[1]
	_guardado = {loja.get_instance_id(): [agora, contar(loja)]}
	return _guardado[loja.get_instance_id()][1]


static func contar(loja: Loja) -> Dictionary:
	var vistos := {}
	var n := {"conforto": 0.0, "diversao": 0.0, "luz": 0.0}
	var ocupa := 0.0
	for o in loja.pecas:
		if not is_instance_valid(o) or o.is_queued_for_deletion() or not o is ObjetoLoja:
			continue
		var id: String = o.id_peca
		var repetida := pow(0.5, int(vistos.get(id, 0)))
		vistos[id] = int(vistos.get(id, 0)) + 1
		n["conforto"] += _vale(CONFORTO, id) * repetida
		n["diversao"] += (_vale(DIVERSAO, id) if not id.begins_with("tv_") or Televisao.ligada(o) else 0.0) * repetida
		if Paredes.eh_janela(id):
			n["luz"] += VALE_JANELA * repetida
		elif Charme.tipo_enfeite(id) == "luz":
			n["luz"] += 0.3 * repetida
		if o.bloqueia and not Paredes.eh(o) and not id in Loja.CASCA and o.position.y < 0.3:
			ocupa += o.tamanho.x * o.tamanho.z
	var livre := 1.0 - ocupa / maxf(loja.retangulo_lote().get_area(), 1.0)
	var r := {"decoracao": Charme.estrelas(loja.charme_pontos()) / 5.0, "luz": 0.25 + n["luz"], "conforto": n["conforto"], "diversao": n["diversao"],
		"limpeza": 1.0 - 0.2 * loja.sujeira_no_chao(), "espaco": (livre - 0.35) / 0.3}
	for k in r:
		r[k] = clampf(float(r[k]), 0.0, 1.0)
	return r


static func _vale(tabela: Dictionary, id: String) -> float:
	for k: String in tabela:
		if id.begins_with(k):
			return tabela[k]
	return 0.0


## A média com peso, 0 a 1.
static func nota(m: Dictionary) -> float:
	var s := 0.0
	var p := 0.0
	for k: String in PARTES:
		s += float(m[k]) * float(PESO[k])
		p += float(PESO[k])
	return s / p


## Quanto a nota do cliente muda: 0 numa loja comum.
static func bonus(loja: Loja) -> float:
	return clampf((nota(medir(loja)) - 0.45) * 0.55, -0.2, 0.25)


static func mult_paciencia(loja: Loja) -> float:
	return 1.0 + bonus(loja) * 0.3


## A parte que mais melhora a loja se for cuidada agora ("" = está tudo bom).
static func pior(m: Dictionary) -> String:
	var r := ""
	var falta := 0.35
	for k: String in PARTES:
		var f := (1.0 - float(m[k])) * float(PESO[k])
		if f > falta:
			falta = f
			r = k
	return r


## O que o cliente comenta ao entrar: a melhor parte da loja, ou a pior. "" = nada chama a atenção.
static func fala(loja: Loja, rng: RandomNumberGenerator) -> String:
	if rng.randf() > 0.16:
		return ""
	var m := medir(loja)
	var boas := PARTES.filter(func(k): return float(m[k]) >= 0.7 and k != "espaco")
	var ruins := PARTES.filter(func(k): return float(m[k]) <= 0.2 and k in ["limpeza", "espaco", "decoracao"])
	if not ruins.is_empty():
		return "amb_fala_ruim_" + str(ruins[rng.randi() % ruins.size()])
	return "amb_fala_" + str(boas[rng.randi() % boas.size()]) if not boas.is_empty() else ""


## As seis barrinhas com o conselho, pra tela do computador.
static func painel(loja: Loja) -> Control:
	var m := contar(loja)
	var v := VBoxContainer.new()
	v.name = "Ambiente"
	v.add_theme_constant_override("separation", 6)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 22)
	g.add_theme_constant_override("v_separation", 8)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(g)
	for k: String in PARTES:
		var c := VBoxContainer.new()
		c.custom_minimum_size.x = 230
		c.add_theme_constant_override("separation", 2)
		c.add_child(Tema.rotulo("%s  %d%%" % [Dados.t("amb_" + k), roundi(float(m[k]) * 100.0)], 18, Tema.TEXTO))
		AppKit.barra(c, float(m[k]), Tema.SUCESSO if float(m[k]) >= 0.5 else Tema.DESTAQUE, 12.0)
		g.add_child(c)
	var p := pior(m)
	var d := Tema.rotulo(Dados.t("amb_dica_" + p) if p != "" else Dados.t("amb_dica_tudo"), 18, Tema.fraco(0.85))
	d.name = "Conselho"
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	return v
