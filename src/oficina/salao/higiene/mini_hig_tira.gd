class_name MiniHigTira
extends MiniHigiene
## A conferência: seta escura = o vapor chegou ali, vai pra vitrine. Seta ainda rosa (ou envelope rasgado) = volta pro começo.

const VITRINE := Vector3(0.255, 0, -0.115)
const VOLTA := Vector3(-0.255, 0, -0.115)

var _env: Array = []  # {no, casa, bom, foi}
var _pega := -1


func _n() -> int:
	return 4 + roundi(dif() * 2.0)


func comecar() -> void:
	arrasta = true
	var c := centro()
	for cx: Array in [[VITRINE, "#4F9F7C", "hig_guardar", "✔"], [VOLTA, "#D8705A", "hig_refazer", "↺"]]:
		var p: Vector3 = c + cx[0]
		var cor := Color(str(cx[1]))
		add_child(Forma.caixa(Vector3(0.34, 0.006, 0.185), cor.darkened(0.30), p + Vector3(0, 0.003, 0), 0.2))
		for l: Array in [[Vector3(0.35, 0.040, 0.010), Vector3(0, 0.020, 0.0925)], [Vector3(0.35, 0.040, 0.010), Vector3(0, 0.020, -0.0925)], [Vector3(0.010, 0.040, 0.185), Vector3(0.170, 0.020, 0)], [Vector3(0.010, 0.040, 0.185), Vector3(-0.170, 0.020, 0)]]:
			add_child(Forma.caixa(l[0], cor, p + l[1], 0.35))
		var r := letreiro("%s %s" % [cx[3], Dados.t(cx[2])], 34)
		r.position = p + Vector3(0, 0.035, 0.105)
		add_child(r)
	var n := _n()
	var ruins := 1 + int(dif() > 0.4)
	var quais := range(n)
	quais.shuffle()
	quais = quais.slice(0, ruins)
	for i in n:
		var casa := c + Vector3((i - (n - 1) / 2.0) * minf(0.150, 0.80 / n), 0.0, 0.135)
		var no := envelope(i, casa, 1.22, _rng.randf_range(-0.05, 0.05))
		var ruim := quais.has(i)
		var rasgado := ruim and dif() > 0.4 and quais.find(i) == 1
		seta(no, PRONTA if not ruim or rasgado else CRUA.lerp(PRONTA, 0.30 * dif()))
		if rasgado:
			_rasgar(no)
		_env.append({"no": no, "casa": casa, "giro": no.rotation.y, "bom": not ruim, "foi": false})


## Um rasgo no canto do papel, com o instrumento aparecendo.
func _rasgar(e: Node3D) -> void:
	for k in 4:
		var t := Forma.caixa(Vector3(0.016 - k * 0.002, 0.0012, 0.0045), Color("#FFFFFF") if k % 2 else Color("#C9D3D8"), Vector3(-0.036 + k * 0.003, 0.0060, 0.050 - k * 0.007), 0.1)
		t.rotation = Vector3(0.0, 0.5 + 0.35 * (k % 2), 0.35)
		e.add_child(t)
	var furo := Forma.caixa(Vector3(0.022, 0.0008, 0.034), Color("#5A6870"), Vector3(-0.033, 0.0052, 0.044), 0.1)
	furo.rotation.y = 0.5
	e.add_child(furo)


func titulo() -> String:
	return "%s (%d/%d)" % [texto(), mini(_env.filter(func(e): return e["foi"]).size() + 1, _env.size()), _env.size()]


func progresso() -> float:
	return _env.filter(func(e): return e["foi"]).size() / float(maxi(_env.size(), 1))


func apertar() -> void:
	for i in _env.size():
		if not _env[i]["foi"] and Vector2(ponta.x - _env[i]["casa"].x, (ponta.z - _env[i]["casa"].z) * 0.5).length() < 0.055:
			_pega = i
			Visuais.tocar("sacola_papel", -12.0, 1.5)
			return


func soltar() -> void:
	if _pega < 0:
		return
	var e: Dictionary = _env[_pega]
	_pega = -1
	var lado := 0
	for p: Vector3 in [centro() + VITRINE, centro() + VOLTA]:
		if absf(ponta.x - p.x) < 0.19 and absf(ponta.z - p.z) < 0.125:
			lado = 1 if ponta.x > centro().x else -1
	if lado == 0:
		pular_pra(e["no"], e["casa"], e["giro"], 1.22)
		return
	if (lado > 0) != e["bom"]:
		errou(centro() + (VITRINE if lado > 0 else VOLTA), "hig_olhe_seta")
		pular_pra(e["no"], e["casa"], e["giro"], 1.22)
		return
	e["foi"] = true
	var k := _env.filter(func(x): return x["foi"] and x["bom"] == e["bom"]).size() - 1
	pular_pra(e["no"], centro() + (VITRINE if lado > 0 else VOLTA) + Vector3(-0.105 + k * 0.055, 0.008 + k * 0.006, 0), 0.0, 0.86)
	Visuais.tocar("encaixe_" + ("perfeito" if lado > 0 else "bom"), -8.0)
	recado("✔", centro() + (VITRINE if lado > 0 else VOLTA) + Vector3(0, 0.09, 0), cor_nota("perfeito"), 46, 0.5)
	if _env.all(func(x): return x["foi"]):
		fim(nota_por(8.0 + _env.size() * 3.0, 0.22), 0.8)


func andar(delta: float) -> void:
	if _pega >= 0:
		var no: Node3D = _env[_pega]["no"]
		no.position = no.position.lerp(Vector3(ponta.x, centro().y + 0.07, ponta.z), minf(delta * 22.0, 1.0))


func acima_do_dedo() -> float:
	return 30.0


func demo() -> Array:
	var j := jogada()
	return demo_arrastar(j[1], j[2], 0.9) if j[0] == "arrastar" else []


func jogada() -> Array:
	for e: Dictionary in _env:
		if not e["foi"]:
			return ["arrastar", e["casa"], centro() + (VITRINE if e["bom"] else VOLTA)]
	return ["esperar"]
