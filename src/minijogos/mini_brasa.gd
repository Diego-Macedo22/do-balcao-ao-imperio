class_name MiniBrasa
extends MiniMundo
## Espeto na brasa: cada toque dá um quarto de volta. São quatro lados pra dourar por igual; o de baixo é o que está
## no calor, e a cor de cada lado está na rodinha em cima do espeto. Todos dourados, toca pra tirar.

const LADOS := 4

var _esp: Array = []  # {no, gira, lados, baixo, fora, pontos: [MeshInstance3D], modelo}
var _sel := 0
var _notas: Array = []


func centro() -> Vector3:
	return EstacaoChef.BOCA + Vector3(0, 0.02, 0)


func plano() -> float:
	return centro().y + 0.02


func largura() -> float:
	return 0.5


func vista() -> Array:
	return [centro() + Vector3(0.02, 0.52, 0.40), centro() + Vector3(0.02, 0, 0.01), 40.0]


func limites() -> Rect2:
	return Rect2(centro().x - 0.16, centro().z - 0.14, 0.32, 0.28)


func _tempo() -> float:
	return float(cfg["tempo"])


func _z(k: int) -> float:
	return (k - (int(cfg["n"]) - 1) / 2.0) * 0.085


func comecar() -> void:
	for k in int(cfg["n"]):
		var no := Node3D.new()
		no.position = centro() + Vector3(0, 0.012, _z(k))
		add_child(no)
		var e := {"no": no, "lados": [0.0, 0.0, 0.0, 0.0], "baixo": 0, "fora": false, "pontos": [], "estado": "", "vel": [1.0, 0.82, 1.15][k % 3]}
		for i in LADOS:  # a rodinha: um ponto por lado, o de baixo é o do calor
			var b := SphereMesh.new()
			b.radius = 0.0075
			b.height = 0.015
			var p := marca(b, Color.WHITE, 6)
			add_child(p)
			(e["pontos"] as Array).append(p)
		_esp.append(e)
		_vestir(e)
	Visuais.tocar("carne_chapa", -8.0)


func _vestir(e: Dictionary) -> void:
	var t: float = (e["lados"] as Array).max()
	var est := "queimado" if t > _tempo() * 1.75 else ("pronto" if (e["lados"] as Array).filter(func(x): return x >= _tempo() * 0.7).size() >= 2 else "cru")
	if est == e["estado"]:
		return
	e["estado"] = est
	for f in (e["no"] as Node3D).get_children():
		f.queue_free()
	(e["no"] as Node3D).add_child(PratosMundo.peca(str(cfg["modelo"]) + "_" + est))


func _cor(t: float) -> Color:
	if t > _tempo() * 1.75:
		return Color("#3A2A22")
	return Mira.COR_PERFEITO if t >= _tempo() * 0.85 else Color("#FFF1D6").lerp(Mira.COR_BOM, clampf(t / _tempo(), 0.0, 1.0))


func progresso() -> float:
	return float(_esp.filter(func(e): return e["fora"]).size()) / maxf(_esp.size(), 1)


func demo() -> Array:
	return demo_toque(centro() + Vector3(0, 0.02, _z(0)))


func teclas(v: Vector2, delta: float) -> bool:
	var dentro := range(_esp.size()).filter(func(k): return not _esp[k]["fora"])
	if dentro.is_empty():
		return true
	if not dentro.has(_sel):
		_sel = dentro[0]
	ponta = (_esp[_sel]["no"] as Node3D).position
	_sel = dentro[escolher(v, delta, dentro.find(_sel), dentro.map(func(k): return (_esp[k]["no"] as Node3D).position))]
	ponta = (_esp[_sel]["no"] as Node3D).position
	return true


func apertar() -> void:
	if terminou:
		return
	var melhor := -1
	for k in _esp.size():
		if not _esp[k]["fora"] and absf(ponta.z - _esp[k]["no"].position.z) < 0.045 and (melhor < 0 or absf(ponta.z - _esp[k]["no"].position.z) < absf(ponta.z - _esp[melhor]["no"].position.z)):
			melhor = k
	if melhor < 0:
		return
	var e: Dictionary = _esp[melhor]
	if (e["lados"] as Array).all(func(t): return t >= _tempo() * 0.85) or e["estado"] == "queimado":
		_tirar(e, melhor)
		return
	e["baixo"] = (int(e["baixo"]) + 1) % LADOS
	Visuais.tocar("carne_chapa", -14.0, 1.2)
	var no: Node3D = e["no"]
	var tw := no.create_tween()
	tw.tween_property(no, "rotation:x", int(e["baixo"]) * PI / 2.0 + (TAU if int(e["baixo"]) == 0 else 0.0), 0.16)
	if int(e["baixo"]) == 0:
		tw.tween_callback(func(): no.rotation.x = 0.0)


func _tirar(e: Dictionary, k: int) -> void:
	e["fora"] = true
	var piores := (e["lados"] as Array).map(func(t): return "torto" if t > _tempo() * 1.75 or t < _tempo() * 0.6 else ("perfeito" if t <= _tempo() * 1.35 else "bom"))
	var n := media(piores)
	_notas.append(n)
	movel.preparo["pontos"].append("queimado" if e["estado"] == "queimado" else "ponto")
	for p in e["pontos"]:
		(p as Node3D).queue_free()
	recado(Dados.t("chef_nota_" + n), (e["no"] as Node3D).position + Vector3(0, 0.1, 0), cor_nota(n), 32)
	pular(e["no"], EstacaoChef.PRATO + Vector3(0, 0.03, -0.05 + 0.05 * k))
	if _esp.all(func(x): return x["fora"]):
		nota_final(media(_notas))


func andar(delta: float) -> void:
	for e: Dictionary in _esp:
		if e["fora"]:
			continue
		var b: int = e["baixo"]
		e["lados"][b] = float(e["lados"][b]) + delta * float(e["vel"])
		_vestir(e)
		var c: Vector3 = (e["no"] as Node3D).position + Vector3(-0.135, 0.02, 0)
		for i in LADOS:
			var a := (i - b) * TAU / LADOS + PI / 2.0  # o lado do calor fica embaixo na rodinha
			var p: MeshInstance3D = e["pontos"][i]
			p.position = c + Vector3(cos(a), 0, sin(a)) * 0.017
			p.scale = Vector3.ONE * (1.35 if i == b else 1.0)
			((p.mesh as PrimitiveMesh).material as StandardMaterial3D).albedo_color = _cor(e["lados"][i])
