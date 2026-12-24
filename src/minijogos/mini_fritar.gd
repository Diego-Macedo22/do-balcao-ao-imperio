class_name MiniFritar
extends MiniMundo
## Fritar, dourar ou esquentar várias peças, cada uma no seu tempo: toca pra virar quando o anel dela fica verde e toca
## de novo pra tirar. O fogo é da estação: continua com a tela fechada.

var _nos: Array = []
var _estados: Array = []
var _aneis: Array = []
var _sel := 0
var _notas: Array = []


func _fr() -> Dictionary:
	return movel.preparo["fritura"]


func plano() -> float:
	return EstacaoChef.BOCA.y + altura_oleo(cfg_da(cfg))


func largura() -> float:
	return 0.62


func vista() -> Array:
	var y := plano()
	return [Vector3(-0.12, y + 0.66, 0.50), Vector3(-0.12, y - 0.02, 0.01), 40.0]


static func cfg_da(c: Dictionary) -> Dictionary:
	return {"modelo": c["modelo"], "fixo": c.get("fixo", 0), "tempo": float(c["tempo"]), "margem": float(c["margem"]), "vira": bool(c["vira"]),
		"raio": float(c["raio"]), "fila": c.get("fila", 0), "oleo": c.get("oleo", ""), "frigideira": c.get("frigideira", 0), "chapa": c.get("chapa", 0),
		"ex": float(c.get("ex", 1.0)), "e": float(c.get("e", 1.0))}


## Altura em que a comida fica, a partir da boca do fogo.
static func altura_oleo(fr: Dictionary) -> float:
	return 0.004 if fr.get("chapa", 0) else (0.013 if fr.get("frigideira", 0) else 0.075)


static func vasilha(fr: Dictionary) -> Node3D:
	if fr.get("chapa", 0):
		return Node3D.new()
	if fr.get("frigideira", 0):
		return EstacaoChef._no_fogao("frigideira_grande")
	var raiz := Node3D.new()
	raiz.add_child(EstacaoChef._no_fogao("tacho"))
	var o := PratosChef._disco(0.150, Color(str(fr.get("oleo", "#D9A03A"))), 0.08)
	o.position = EstacaoChef.BOCA + Vector3(0, altura_oleo(fr) - 0.004, 0)
	raiz.add_child(o)
	return raiz


static func lugar_no_fogo(fr: Dictionary, k: int) -> Vector3:
	var n: int = fr["pecas"].size()
	var y := altura_oleo(fr)
	if fr.get("fila", 0):
		return Vector3(0, y, (k - (n - 1) / 2.0) * float(fr["raio"]))
	var a := k * TAU / n + 0.6
	return Vector3(cos(a), 0, sin(a)) * float(fr["raio"]) * (0.0 if n == 1 else 1.0) + Vector3(0, y, 0)


## Peça k como está agora: mostra o lado de cima (o que já fritou).
static func modelo_peca(fr: Dictionary, k: int) -> Node3D:
	var p: Dictionary = fr["pecas"][k]
	var t := float(p["lados"][1 - int(p["baixo"])]) if fr["vira"] else float(p["lados"][0])
	if p["fora"]:
		t = maxf(p["lados"][0], p["lados"][1])
	var est := EstacaoChef.modelo_do_tempo(t, fr["tempo"], fr["margem"])
	var v := PratosMundo.peca(str(fr["modelo"]) + ("" if fr["fixo"] else "_" + est))
	v.scale *= float(fr.get("e", 1.0))
	if fr["fixo"] and est != "cru":
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(Color("#B9722B"), 0.28) if est == "pronto" else Color(Color("#2A1A12"), 0.7)
		for g in v.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).material_overlay = m
	return v


func comecar() -> void:
	if movel.preparo.get("fritura", {}).get("passo", "") != passo:
		var fr := cfg_da(cfg)
		fr["passo"] = passo
		fr["pecas"] = []
		for k in int(cfg["n"]):
			fr["pecas"].append({"lados": [0.0, 0.0], "baixo": 0, "vel": [1.0, 0.78, 1.18, 0.9][k % 4], "fora": false, "notas": []})
		movel.preparo["fritura"] = fr
		Visuais.tocar("fritadeira" if fr["oleo"] != "" else "carne_chapa", -7.0)
	add_child(vasilha(_fr()))
	var prato := PratosChef.louca(movel.preparo["tipo"])
	prato.position = EstacaoChef.PRATO
	add_child(prato)
	for k in _fr()["pecas"].size():
		var no := Node3D.new()
		add_child(no)
		_nos.append(no)
		_estados.append("")
		var a := anel(0.05 if _fr()["pecas"].size() > 1 else 0.13, 0.007, Mira.COR_BOM, 4)
		add_child(a)
		_aneis.append(a)
		if _fr()["pecas"][k]["fora"]:
			no.position = _fora(k)
			_notas.append(media(_fr()["pecas"][k]["notas"]))
		_por_modelo(k)


func _fora(k: int) -> Vector3:
	var n: int = _fr()["pecas"].size()
	return EstacaoChef.PRATO + Vector3(-0.055 + 0.055 * (k % 3), 0.014 + 0.012 * float(n > 3), 0.02 * (k / 3))


func _por_modelo(k: int) -> void:
	var p: Dictionary = _fr()["pecas"][k]
	var t := float(p["lados"][1 - int(p["baixo"])]) if _fr()["vira"] and not p["fora"] else maxf(p["lados"][0], p["lados"][1])
	var est := EstacaoChef.modelo_do_tempo(t, _fr()["tempo"], _fr()["margem"]) + str(p["fora"])
	if est == _estados[k]:
		return
	_estados[k] = est
	for f in _nos[k].get_children():
		f.queue_free()
	_nos[k].add_child(modelo_peca(_fr(), k))


func progresso() -> float:
	return float(_notas.size()) / _fr()["pecas"].size() if movel.preparo.get("fritura", {}).has("pecas") else (1.0 if terminou else 0.0)


func teclas(v: Vector2, delta: float) -> bool:
	var dentro := range(_nos.size()).filter(func(k): return not _fr()["pecas"][k]["fora"])
	if dentro.is_empty():
		return true
	if not dentro.has(_sel):
		_sel = dentro[0]
	ponta = EstacaoChef.BOCA + lugar_no_fogo(_fr(), _sel)
	var novo := escolher(v, delta, dentro.find(_sel), dentro.map(func(k): return EstacaoChef.BOCA + lugar_no_fogo(_fr(), k)))
	_sel = dentro[novo]
	ponta = EstacaoChef.BOCA + lugar_no_fogo(_fr(), _sel)
	return true


func apertar() -> void:
	var melhor := -1
	var d := 0.075 if _nos.size() > 1 else 0.2
	for k in _nos.size():
		if _fr()["pecas"][k]["fora"]:
			continue
		var p := EstacaoChef.BOCA + lugar_no_fogo(_fr(), k)
		var q := Vector2(ponta.x - p.x, ponta.z - p.z).length()
		if q < d:
			d = q
			melhor = k
	if melhor >= 0:
		mexer(melhor)


func mexer(k: int) -> void:
	var p: Dictionary = _fr()["pecas"][k]
	var tempo: float = _fr()["tempo"]
	var margem: float = _fr()["margem"]
	var t: float = p["lados"][p["baixo"]]
	if t < tempo * 0.35:
		recado(Dados.t("mini_fritar_cedo"), _nos[k].position + Vector3(0, 0.07, 0), Color("#CFE3F2"), 30, 0.6)
		return
	var ponto := EstacaoChef.ponto_de(t, tempo, margem)
	var n: String = "perfeito" if ponto == "ponto" and t >= tempo else ("bom" if ponto == "ponto" else "torto")
	p["notas"].append(n)
	recado(Dados.t({"perfeito": "mini_fritar_ok", "bom": "chef_grelha_cedo_pouco", "torto": "mini_fritar_cru" if ponto == "cru" else "chef_crocante_queimou"}[n]),
		_nos[k].position + Vector3(0, 0.07, 0), cor_nota(n), 32)
	Visuais.tocar("tira_no_ponto" if n != "torto" else "erro_pedido", -6.0)
	var no: Node3D = _nos[k]
	if _fr()["vira"] and int(p["baixo"]) == 0:
		p["baixo"] = 1
		var tw := pular(no, no.position, 0.3, 0.09)
		tw.parallel().tween_property(no, "rotation:x", TAU, 0.3)
		tw.tween_callback(func(): no.rotation.x = 0.0)
		Efeitos.rajada(self, to_global(no.position), Color("#F6D78A"), 8, 0.008, 0.4, 0.7, 0.35)
		return
	p["fora"] = true
	var piores: Array = [EstacaoChef.ponto_de(p["lados"][0], tempo, margem)]
	if _fr()["vira"]:
		piores.append(EstacaoChef.ponto_de(p["lados"][1], tempo, margem))
	movel.preparo["pontos"].append(EstacaoChef._pior(piores))
	_notas.append(media(p["notas"]))
	_aneis[k].visible = false
	_por_modelo(k)
	pular(no, _fora(k))
	if _notas.size() == _nos.size():
		var final := media(_notas)
		await get_tree().create_timer(0.35).timeout
		if is_inside_tree():
			nota_final(final, 0.8)
			movel.preparo["fritura"] = {}


func andar(_delta: float) -> void:
	if terminou or not movel.preparo.get("fritura", {}).has("pecas"):
		return
	for k in _nos.size():
		var p: Dictionary = _fr()["pecas"][k]
		if p["fora"]:
			continue
		_por_modelo(k)
		var onde := EstacaoChef.BOCA + lugar_no_fogo(_fr(), k)
		if _nos[k].rotation.x == 0.0:
			_nos[k].position = onde + Vector3(0, absf(sin(Time.get_ticks_msec() / 60.0 + k * 2.0)) * 0.0018, 0)
		var t: float = p["lados"][p["baixo"]]
		var tempo: float = _fr()["tempo"]
		var margem: float = _fr()["margem"]
		var cor := Color("#9FB4C7").lerp(Mira.COR_BOM, clampf(t / tempo, 0.0, 1.0))
		if t >= tempo + margem:
			cor = Mira.COR_LONGE
		elif t >= tempo:
			cor = Mira.COR_PERFEITO if t < tempo + margem * 0.7 else Color("#F2A33B")
		pintar(_aneis[k], cor)
		var s := lerpf(0.55, 1.0, clampf(t / tempo, 0.0, 1.0)) * (1.0 + (0.06 * sin(Time.get_ticks_msec() / 90.0) if t >= tempo else 0.0))
		_aneis[k].scale = Vector3(s, 0.15, s)
		_aneis[k].position = onde + Vector3(0, 0.035 if _fr()["oleo"] != "" else 0.02, 0)


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	for k in _nos.size():
		var p: Dictionary = _fr()["pecas"][k]
		if not p["fora"] and EstacaoChef.ponto_de(float(p["lados"][int(p["baixo"]) if _fr()["vira"] else 0]), _fr()["tempo"], _fr()["margem"]) == "ponto":
			return demo_toque(EstacaoChef.BOCA + lugar_no_fogo(_fr(), k))
	return []  # nada no ponto ainda: é esperar o anel
