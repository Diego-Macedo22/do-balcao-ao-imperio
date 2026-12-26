class_name MiniEsfregar
extends MiniOficina
## Esfregar até sumir: poeira, barro, manchas, amassados. cfg: base/conjunto (o que está sendo limpo), n, ferramenta
## ("escova", "pano", "ferro"), cor (da sujeira). O ferro parado no mesmo lugar queima.

var _manchas: Array = []  # {no, v}
var _ferr: Node3D
var _ant := Vector3.ZERO
var _som := 0.0
var _calor := 0.0
var _area := Vector2(0.30, 0.20)
var _topo := 0.03


func _ferro() -> bool:
	return str(cfg.get("ferramenta", "pano")) == "ferro"


func comecar() -> void:
	var m: Node3D
	if cfg.has("peca_roupa"):
		m = Tecido.peca_aberta(str(cfg["peca_roupa"]), cores()[0], cores()[1])
	elif cfg.has("conjunto") or cfg.has("base"):
		m = MontagemOficina.montar(cfg, cfg.get("inteiro", false))
	else:
		m = Forma.caixa(Vector3(0.36, 0.03, 0.26), cores()[0], Vector3(0, 0.015, 0))
	m.position += centro()
	add_child(m)
	var b := Forma.medida(m) if not m is MeshInstance3D else (m as MeshInstance3D).mesh.get_aabb()
	_area = Vector2(b.size.x, b.size.z)
	_topo = b.end.y + (0.015 if m is MeshInstance3D else 0.0)
	var n := int(cfg.get("n", 6)) + roundi(dif() * 4.0)
	var cor := Color(str(cfg.get("cor", "#6B4A2E")))
	for k in n:
		var a := k * 2.4 + 0.5
		var r := sqrt((k + 0.5) / n) * 0.40
		var p := centro() + Vector3(cos(a) * r * _area.x, _topo + 0.003 + k * 0.0004, sin(a) * r * _area.y)
		var no := Node3D.new()
		no.position = p
		if _ferro():
			for j in 3:  # amassado: riscos tortos
				var t := marca(BoxMesh.new(), Color(cor, 0.55), 2)
				(t.mesh as BoxMesh).size = Vector3(0.06 - j * 0.012, 0.0008, 0.004)
				t.position = Vector3(0.004 * j, 0, (j - 1) * 0.012)
				t.rotation.y = 0.35 * (j - 1) + k
				no.add_child(t)
		else:
			for j in 4:
				var c := CylinderMesh.new()
				c.top_radius = 0.030 - j * 0.004
				c.bottom_radius = c.top_radius
				c.height = 0.0008
				c.radial_segments = 14
				var t := marca(c, Color(cor, 0.42), 2)
				t.position = Vector3(cos(j * 2.1 + k) * 0.016 * j, 0.0002 * j, sin(j * 2.1 + k) * 0.014 * j)
				no.add_child(t)
		add_child(no)
		_manchas.append({"no": no, "v": 1.0})
	_ferr = Node3D.new()
	match str(cfg.get("ferramenta", "pano")):
		"escova":
			_ferr.add_child(Forma.caixa(Vector3(0.09, 0.018, 0.035), Color("#E3C197"), Vector3(0, 0.035, 0)))
			_ferr.add_child(Forma.caixa(Vector3(0.08, 0.024, 0.028), Color("#F5F1E6"), Vector3(0, 0.014, 0)))
		"ferro":
			_ferr.add_child(Forma.caixa(Vector3(0.075, 0.012, 0.12), Color("#C6CCD2"), Vector3(0, 0.006, 0), 0.8))
			_ferr.add_child(Forma.caixa(Vector3(0.066, 0.03, 0.10), Color("#2F6FD6"), Vector3(0, 0.027, 0), 0.5))
			_ferr.add_child(Forma.caixa(Vector3(0.024, 0.02, 0.10), Color("#2A2D33"), Vector3(0, 0.075, 0), 0.5))
			_ferr.add_child(Forma.caixa(Vector3(0.022, 0.035, 0.02), Color("#2A2D33"), Vector3(0, 0.055, 0.035), 0.5))
		_:
			_ferr.add_child(Forma.caixa(Vector3(0.085, 0.016, 0.075), Color("#4BA3E0"), Vector3(0, 0.01, 0), 0.05))
			_ferr.add_child(Forma.caixa(Vector3(0.06, 0.014, 0.055), Color("#6DB9EE"), Vector3(0.004, 0.022, 0.003), 0.05))
	add_child(_ferr)


func plano() -> float:
	return centro().y + _topo


func progresso() -> float:
	var s := 0.0
	for m: Dictionary in _manchas:
		s += float(m["v"])
	return 1.0 - s / maxf(_manchas.size(), 1.0)


func andar(delta: float) -> void:
	_ferr.visible = not terminou
	_ferr.position = ponta + Vector3(0, 0.003 if apertado else 0.045, 0)
	var d := minf(Vector2(ponta.x - _ant.x, ponta.z - _ant.z).length(), 0.08)
	_ant = ponta
	if terminou or not (apertado or por_tecla and Input.is_action_pressed("interagir_tecla")):
		_calor = maxf(_calor - delta, 0.0)
		return
	if _ferro():
		_calor = maxf(_calor - delta * 2.0, 0.0) if d > 0.0015 else _calor + delta
		if _calor > lerpf(1.1, 0.7, dif()):
			_calor = -0.5
			errou(ponta, "of_queimou")
			Visuais.tocar("chapa_chiando", -8.0)
	_som -= delta
	if d > 0.002 and _som <= 0.0:
		_som = 0.16
		Visuais.tocar("spray" if _ferro() else "esfregar", -9.0)
	for m: Dictionary in _manchas:
		if m["v"] <= 0.0:
			continue
		var no: Node3D = m["no"]
		if Vector2(no.position.x - ponta.x, no.position.z - ponta.z).length() < 0.06:
			m["v"] = maxf(float(m["v"]) - d * lerpf(7.5, 5.5, dif()), 0.0)
			no.scale = Vector3.ONE * lerpf(0.55, 1.0, m["v"])
			for mi: MeshInstance3D in no.get_children():
				((mi.mesh as PrimitiveMesh).material as StandardMaterial3D).albedo_color.a = 0.5 * float(m["v"])
			if m["v"] <= 0.0:
				no.visible = false
				Visuais.tocar("limpou", -8.0)
				recado("✦", no.position + Vector3(0, 0.03, 0), Color("#FFF3B0"), 40, 0.5)
	if progresso() >= 0.985:
		fim(nota_por(7.0 + _manchas.size() * 1.3), 0.7)


func demo() -> Array:
	var p: Vector3 = _manchas[0]["no"].position
	var d := Vector3(0.05, 0, 0)
	return demo_passar([p - d, p + d, p - d, p + d, p - d], 1.6)
