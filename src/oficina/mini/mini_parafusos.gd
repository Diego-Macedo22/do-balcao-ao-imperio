class_name MiniParafusos
extends MiniOficina
## Tirar ou pôr parafusos: segura em cima dele e solta na hora certa. Passou do ponto, espana.
## cfg: modo "tirar"/"por", n, base (modelo embaixo), conjunto (o aparelho montado), tampa (mostra a tampa).

var _paraf: Array = []  # {no, p, v, feito}
var _atual := -1
var _anel: MeshInstance3D
var _chave: Node3D
var _tic := 0.0


func _por() -> bool:
	return str(cfg.get("modo", "tirar")) == "por"


func comecar() -> void:
	var t := Vector2(0.30, 0.20)
	var alto := 0.05
	if cfg.has("conjunto") or cfg.has("base"):
		var b := MontagemOficina.montar(cfg, not cfg.get("aberto", false))
		b.position = centro()
		add_child(b)
		var m := Forma.medida(b)
		t = Vector2(m.size.x, m.size.z) * 0.80
		alto = m.end.y
	else:
		add_child(Forma.caixa(Vector3(0.38, 0.05, 0.26), cores()[0], centro() + Vector3(0, 0.025, 0)))
	var certos: Array = MontagemOficina.conjunto(str(cfg.get("conjunto", ""))).get("parafusos", [])  # onde o aparelho leva parafuso
	var n := certos.size() if not certos.is_empty() else int(cfg.get("n", 4)) + (2 if dif() > 0.6 else 0)
	for k in n:
		var p := Vector3.ZERO
		if not certos.is_empty():
			p = Vector3(certos[k][0], float(certos[k][1]) - alto, certos[k][2])
		elif n <= 4:
			p = Vector3([-0.5, 0.5, 0.5, -0.5][k] * t.x, 0, [-0.5, -0.5, 0.5, 0.5][k] * t.y)
		else:
			var a := TAU * k / n + 0.4
			p = Vector3(cos(a) * t.x * 0.5, 0, sin(a) * t.y * 0.5)
		var no := Node3D.new()
		no.position = centro() + p + Vector3(0, alto, 0)
		no.add_child(Forma.cilindro(0.016, 0.008, Color("#C6CCD2"), Vector3(0, 0.004, 0), 0.8))
		no.add_child(Forma.cilindro(0.007, 0.03, Color("#9AA2AA"), Vector3(0, -0.014, 0), 0.7))
		no.add_child(Forma.caixa(Vector3(0.022, 0.002, 0.004), Color("#2A2D33"), Vector3(0, 0.0085, 0)))
		no.add_child(Forma.caixa(Vector3(0.004, 0.002, 0.022), Color("#2A2D33"), Vector3(0, 0.0085, 0)))
		add_child(no)
		_paraf.append({"no": no, "p": no.position, "v": 0.0, "feito": false})
	_anel = anel(0.030, 0.007, Color("#FFD23F"), 6)
	add_child(_anel)
	_chave = Node3D.new()
	_chave.add_child(Forma.cilindro(0.0045, 0.09, Color("#C6CCD2"), Vector3(0, 0.045, 0), 0.8))
	_chave.add_child(Forma.cilindro(0.017, 0.10, Color("#F2B33D"), Vector3(0, 0.14, 0), 0.5))
	add_child(_chave)


func plano() -> float:
	return centro().y + 0.06


func progresso() -> float:
	return float(_paraf[_atual]["v"]) if _atual >= 0 else float(_paraf.filter(func(x): return x["feito"]).size()) / maxf(_paraf.size(), 1.0)


func faixa_boa() -> Vector2:
	return Vector2(0.74, 0.94) if _atual >= 0 else Vector2.ZERO


func _mais_perto() -> int:
	var melhor := -1
	var d := 0.075
	for i in _paraf.size():
		if _paraf[i]["feito"]:
			continue
		var x := Vector2(ponta.x - _paraf[i]["p"].x, ponta.z - _paraf[i]["p"].z).length()
		if x < d:
			d = x
			melhor = i
	return melhor


func apertar() -> void:
	_atual = _mais_perto()


func soltar() -> void:
	if _atual < 0:
		return
	var x: Dictionary = _paraf[_atual]
	var v := float(x["v"])
	_atual = -1
	if v < 0.45:
		return  # mal começou: continua de onde está
	_resolver(x, "perfeito" if v >= 0.74 and v <= 0.94 else "bom")


func _resolver(x: Dictionary, n: String) -> void:
	x["feito"] = true
	x["nota"] = n
	recado(Dados.t("mira_" + n), x["p"] + Vector3(0, 0.07, 0), cor_nota(n), 30)
	Visuais.tocar("encaixe_" + n, -6.0)
	var no: Node3D = x["no"]
	if not _por():
		var tw := no.create_tween()
		tw.tween_property(no, "position", centro() + Vector3(0.36 + 0.03 * (_paraf.find(x) % 2), 0.02, -0.10 + 0.045 * _paraf.find(x)), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _paraf.all(func(q): return q["feito"]):
		fim(media(_paraf.map(func(q): return q["nota"])), 0.7)


func andar(delta: float) -> void:
	var i := _atual if _atual >= 0 else _mais_perto()
	_anel.visible = i >= 0 and not terminou
	_chave.position = ponta + Vector3(0.0, 0.01, 0.0)
	if i >= 0:
		_anel.position = _paraf[i]["p"] + Vector3(0, 0.012, 0)
		_chave.position = _paraf[i]["p"] + Vector3(0, 0.008, 0)
	_chave.visible = not terminou
	for x: Dictionary in _paraf:
		if not x["feito"]:
			var v := float(x["v"])
			x["no"].position.y = x["p"].y + 0.03 * (1.0 - v if _por() else v)
	if _atual < 0:
		return
	var x: Dictionary = _paraf[_atual]
	x["v"] = float(x["v"]) + delta / lerpf(1.15, 0.62, dif())
	var g := delta * 11.0 * (1.0 if _por() else -1.0)
	x["no"].rotation.y -= g
	_chave.rotation.y -= g
	_tic -= delta
	if _tic <= 0.0:
		_tic = 0.13
		Visuais.tocar("carretilha_corte", -16.0, 1.5)
	pintar(_anel, Mira.COR_PERFEITO if x["v"] >= 0.74 and x["v"] <= 0.94 else Color("#FFD23F"))
	if x["v"] > 1.12:
		_atual = -1
		erros += 1
		recado(Dados.t("of_espanou"), x["p"] + Vector3(0, 0.10, 0), cor_nota("torto"), 32)
		_resolver(x, "torto")


func demo() -> Array:
	return demo_segurar(_paraf[0]["p"], 0.95)
