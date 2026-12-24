class_name MiniEmpanar
extends MiniMundo
## Empanar na ordem certa: leva cada peça de tigela em tigela e rola até cobrir. Na massa de tempurá, só molha:
## ficar tempo demais faz casca grossa.

const RAIO := 0.075

var _nos: Array = []  # {no, etapa, cob, base, erros, pronto}
var _tig: Array = []  # posição de cada tigela
var _na_mao := -1
var _notas: Array = []
var _anel: MeshInstance3D
var _sobre := -1
var _som := 0.0


func _n() -> int:
	return int(cfg["n"])


func plano() -> float:
	return centro().y + 0.045


func largura() -> float:
	return 0.66


func vista() -> Array:
	return [Vector3(0.27, 1.42, 0.40), Vector3(0.27, 0.80, 0.0), 42.0]


func limites() -> Rect2:
	return Rect2(0.0, -0.18, 0.54, 0.36)


func progresso() -> float:
	return float(_notas.size()) / _n()


func acima_do_dedo() -> float:
	return 46.0


func comecar() -> void:
	arrasta = true
	var t: Array = cfg["tigelas"]
	for k in t.size():
		var p := Vector3(0.27, 0.785, 0) if t.size() == 1 else [Vector3(0.20, 0.785, -0.075), Vector3(0.34, 0.785, 0.06)][k] as Vector3
		var v := PratosMundo.peca(str(t[k]))
		v.position = p
		add_child(v)
		_tig.append(p)
		if t.size() > 1:
			var r := letreiro(str(k + 1), 40)
			r.position = p + Vector3(-0.07, 0.05, -0.05)
			add_child(r)
	for x in [0.05, 0.49]:
		var b := LancheVisual.bandeja()
		var c := Vitrine.caixa_de(b)
		b.scale = Vector3(0.12 / maxf(c.size.x, 0.01), 1.0, 0.34 / maxf(c.size.z, 0.01))
		b.position = Vector3(x, 0.787, 0)
		add_child(b)
	for k in _n():
		var no := Node3D.new()
		no.add_child(PratosMundo.peca(str(cfg["de"])))
		no.scale = Vector3.ONE * float(cfg.get("e", 1.0))
		no.position = Vector3(0.05, 0.80, (k - (_n() - 1) / 2.0) * 0.10)
		add_child(no)
		_nos.append({"no": no, "etapa": 0, "cob": 0.0, "base": no.position, "erros": 0, "pronto": false, "fora": false})
	_anel = anel(RAIO + 0.008, 0.008, Mira.COR_PERFEITO, 4)
	add_child(_anel)


func _tigela_em(p: Vector3) -> int:
	for k in _tig.size():
		if Vector2(p.x - _tig[k].x, p.z - _tig[k].z).length() < RAIO:
			return k
	return -1


func apertar() -> void:
	var d := 0.07
	_na_mao = -1
	for k in _nos.size():
		var q := Vector2(ponta.x - _nos[k]["no"].position.x, ponta.z - _nos[k]["no"].position.z).length()
		if q < d and not _nos[k]["pronto"]:
			d = q
			_na_mao = k
	if _na_mao >= 0:
		Visuais.tocar("pop_ui", -6.0)


func soltar() -> void:
	if _na_mao < 0:
		return
	var i: Dictionary = _nos[_na_mao]
	var k := _na_mao
	_na_mao = -1
	_sair(i)
	if i["etapa"] >= _tig.size():
		i["pronto"] = true
		var n: String = "torto" if i["fora"] else (["perfeito", "bom"][i["erros"]] if i["erros"] < 2 else "torto")
		_notas.append(n)
		i["base"] = Vector3(0.49, 0.80, (k - (_n() - 1) / 2.0) * 0.10)
		pular(i["no"], i["base"])
		recado(Dados.t("chef_nota_" + n), i["base"] + Vector3(-0.03, 0.07, 0), cor_nota(n), 30)
		Visuais.tocar("encaixe_" + n, -6.0)
		if _notas.size() == _n():
			nota_final(media(_notas), 1.0)
	elif _tigela_em(ponta) >= 0:
		i["base"] = _tig[_tigela_em(ponta)] + Vector3(0, 0.03, 0)


## Tirou da massa: conta se ficou no ponto (tempurá) e passa pra próxima.
func _sair(i: Dictionary) -> void:
	if cfg.has("max") and i["cob"] >= 1.0 and i["etapa"] < _tig.size():
		i["fora"] = i["cob"] > float(cfg["max"])
		if i["fora"]:
			recado(texto("_grossa"), i["no"].position + Vector3(0, 0.08, 0), Mira.COR_LONGE.lightened(0.3), 30)
		_avancar(i)


func _avancar(i: Dictionary) -> void:
	var ate: Array = cfg["ate"]
	var novo := PratosMundo.peca(str(ate[mini(i["etapa"], ate.size() - 1)]))
	for c in i["no"].get_children():
		c.queue_free()
	i["no"].add_child(novo)
	i["etapa"] += 1
	i["cob"] = 0.0
	Efeitos.pulinho(i["no"], 0.02)
	Visuais.tocar("encaixe_bom", -10.0)
	if i["etapa"] >= _tig.size() and cfg.has("ing"):
		gastar(str(cfg["ing"]))


func andar(delta: float) -> void:
	_anel.visible = false
	for k in _nos.size():
		var i: Dictionary = _nos[k]
		if i["pronto"] or k == _na_mao:
			continue
		i["no"].position = i["no"].position.lerp(i["base"], 1.0 - exp(-14.0 * delta))
	if _na_mao < 0 or terminou:
		_sobre = -1
		return
	var i: Dictionary = _nos[_na_mao]
	var no: Node3D = i["no"]
	var antes := no.position
	no.position = no.position.lerp(ponta, 1.0 - exp(-24.0 * delta))
	var t := _tigela_em(ponta)
	if t != _sobre:
		if _sobre >= 0 and cfg.has("max"):
			_sair(i)
		_sobre = t
		if t >= 0 and i["etapa"] < _tig.size() and t != i["etapa"]:
			i["erros"] += 1
			recado(texto("_ordem"), _tig[t] + Vector3(0, 0.1, 0), Mira.COR_BOM, 30)
			Visuais.tocar("erro_pedido", -10.0)
	if t < 0 or t != i["etapa"]:
		return
	no.position.y = _tig[t].y + 0.03
	var anda := no.position.distance_to(antes)
	i["cob"] += delta * 0.55 + minf(anda, 0.05) * 5.0
	no.rotation += Vector3(anda * 14.0, 0, anda * 9.0) if not cfg.has("max") else Vector3.ZERO
	_anel.visible = true
	_anel.position = _tig[t] + Vector3(0, 0.05, 0)
	var c: float = i["cob"]
	_anel.scale = Vector3(1, 0.15, 1) * lerpf(0.5, 1.0, minf(c, 1.0))
	pintar(_anel, Mira.COR_BOM if c < 1.0 else (Mira.COR_PERFEITO if c <= float(cfg.get("max", 9.0)) else Mira.COR_LONGE))
	_som -= delta + anda
	if _som <= 0.0:
		_som = 0.35
		Visuais.tocar("empana", -8.0)
	if c >= 1.0:
		if not cfg.has("max"):
			no.rotation = Vector3.ZERO
			_avancar(i)
		elif c - delta * 0.55 - minf(anda, 0.05) * 5.0 < 1.0:
			recado(texto("_tire"), _tig[t] + Vector3(0, 0.11, 0), Mira.COR_PERFEITO.lightened(0.3), 34)


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	for i in _nos:
		if not i.get("pronto", false):
			var r := [[0.01, i["base"], false], [0.4, i["base"], false], [0.2, i["base"], true]]
			for q in range(int(i["etapa"]), _tig.size()):
				r.append([0.6, _tig[q], true])
				for k in 9:
					r.append([0.09, _tig[q] + Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0)) * 0.025, true])
			return r + [[0.7, Vector3(0.49, 0, i["base"].z), true], [0.4, Vector3(0.49, 0, i["base"].z), false]]
	return []
