class_name MiniLupa
extends MiniOficina
## Examinar um usado: arrasta fora da lupa pra girar, toca no defeito pra marcar. O que o jogador acha é o que ele pode usar na conversa.
## cfg: conjunto/modelo, marcas (quantos defeitos tem de verdade), cores. Devolve em cfg["achou"].

var _peca: Node3D
var _marcas: Array = []  # {no, achou}
var _lupa: Node3D
var _ant := Vector3.ZERO
var _andou := 0.0
var _giro := 0.0


func comecar() -> void:
	_peca = Node3D.new()
	_peca.position = centro()
	add_child(_peca)
	var m: Node3D = MontagemOficina.montar(cfg) if cfg.has("conjunto") else Forma.peca(str(cfg.get("modelo", "bolsa_premium")), cores()[0], cores()[1])
	_peca.add_child(Forma.ajustar(m, 0.40))
	var faces := _faces(_peca)
	for k in int(cfg.get("marcas", 2)):
		var f: Array = faces[_rng.randi() % faces.size()] if not faces.is_empty() else [Vector3(0.05 * k, 0.05, 0), Vector3.UP]
		for tenta in 12:
			if _marcas.all(func(q): return q["no"].position.distance_to(f[0]) > 0.07) or faces.is_empty():
				break
			f = faces[_rng.randi() % faces.size()]
		var no := Node3D.new()
		for j in 3:
			var t := Forma.caixa(Vector3(0.034 - 0.008 * j, 0.0012, 0.0035), Color("#1A1512") if j % 2 == 0 else Color("#F5EFE4"), Vector3(0.005 * j, 0.0008, (j - 1) * 0.007))
			t.rotation.y = 0.4 * (j - 1)
			no.add_child(t)
		no.position = f[0] + f[1] * 0.0015
		no.quaternion = Quaternion(Vector3.UP, f[1]) if f[1].dot(Vector3.UP) > -0.99 else Quaternion.IDENTITY
		_peca.add_child(no)
		_marcas.append({"no": no, "achou": false})
	_lupa = Node3D.new()
	_lupa.add_child(anel(0.062, 0.010, Color("#50565F"), 7))
	var cabo := marca(BoxMesh.new(), Color("#7A4A2E"), 7)
	(cabo.mesh as BoxMesh).size = Vector3(0.016, 0.004, 0.09)
	cabo.position = Vector3(0.062, 0, 0.082)
	cabo.rotation.y = 0.64
	_lupa.add_child(cabo)
	add_child(_lupa)


## Meio e normal dos triângulos virados pra cima (ou de lado, que o giro mostra).
static func _faces(raiz: Node3D) -> Array:
	var r: Array = []
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var p: Node = mi
		while p != raiz:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var f := mi.mesh.get_faces()
		for k in range(0, f.size() - 2, 3):
			var a := t * f[k]
			var b := t * f[k + 1]
			var c := t * f[k + 2]
			var n := (c - a).cross(b - a)
			if n.length() < 0.0006:
				continue
			n = n.normalized()
			if n.y > 0.35:
				r.append([(a + b + c) / 3.0, n])
	return r


func plano() -> float:
	return centro().y + 0.05


func _achadas() -> int:
	return _marcas.filter(func(q): return q["achou"]).size()


func titulo() -> String:
	return "%s · %s" % [texto(), Dados.t("of_achados", {"n": _achadas()})]


func texto_confirmar() -> String:
	return Dados.t("of_ja_vi") if not terminou else ""


func pode_confirmar() -> bool:
	return not terminou and tempo > 1.5


func confirmar() -> void:
	cfg["achou"] = _achadas()
	fim("perfeito" if _achadas() == _marcas.size() else ("bom" if _achadas() * 2 >= _marcas.size() else "torto"), 0.3)


func apertar() -> void:
	_andou = 0.0
	_ant = ponta


func soltar() -> void:
	if _andou > 0.03:
		return
	for m: Dictionary in _marcas:
		var p := _peca.transform * (m["no"] as Node3D).position
		if not m["achou"] and Vector2(p.x - ponta.x, p.z - ponta.z).length() < 0.05:
			m["achou"] = true
			var a := anel(0.026, 0.006, Mira.COR_LONGE, 6)
			a.position = m["no"].position + Vector3(0, 0.004, 0)
			_peca.add_child(a)
			recado(Dados.t("of_defeito"), p + Vector3(0, 0.08, 0), Color("#FFD23F"), 32)
			Visuais.tocar("medalha", -8.0)
			return


func teclas(v: Vector2, _delta: float) -> bool:
	return false if not apertado else _girar_tecla(v)


func _girar_tecla(v: Vector2) -> bool:
	_giro += v.x * 0.05
	_andou += absf(v.x)
	return true


func andar(delta: float) -> void:
	_lupa.position = ponta + Vector3(0, 0.05, 0)
	_lupa.visible = not terminou
	if apertado and not por_tecla:
		var dx := ponta.x - _ant.x
		_andou += absf(dx) + absf(ponta.z - _ant.z)
		_giro += dx * 6.0
		_ant = ponta
	_peca.rotation.y = lerp_angle(_peca.rotation.y, _giro, minf(delta * 14.0, 1.0))
	for m: Dictionary in _marcas:  # de longe mal aparece; embaixo da lupa cresce
		var p := _peca.transform * (m["no"] as Node3D).position
		var perto_dela := Vector2(p.x - ponta.x, p.z - ponta.z).length() < 0.075
		m["no"].scale = m["no"].scale.lerp(Vector3.ONE * (1.5 if perto_dela or m["achou"] else lerpf(0.75, 0.45, dif())), minf(delta * 10.0, 1.0))


func demo() -> Array:
	var c := centro()
	return demo_arrastar(c + Vector3(-0.1, 0, 0.12), c + Vector3(0.12, 0, 0.12), 0.9)
