class_name MiniCabos
extends MiniOficina
## Ligar cada cabo na entrada que combina (o desenho manda, a cor ajuda). Com prática as entradas perdem a cor.
## cfg: n.

const SINAIS := [["●", "#D9382E"], ["◆", "#2F6FD6"], ["★", "#F2B33D"], ["■", "#1F7A4D"], ["▲", "#8C4FB0"], ["♥", "#E07A9A"]]

var _cabos: Array = []  # {s, p, casa, no, fio, ligado}
var _entradas: Array = []
var _mao := -1


func comecar() -> void:
	arrasta = true
	var n := clampi(int(cfg.get("n", 4)) + roundi(dif() * 2.0), 3, SINAIS.size())
	var ids := range(SINAIS.size())
	ids.shuffle()
	ids = ids.slice(0, n)
	var lugares := range(n)
	lugares.shuffle()
	var c := centro()
	add_child(Forma.caixa(Vector3(0.13, 0.05, 0.46), Color("#3A3D45"), c + Vector3(0.33, 0.02, 0.02), 0.4))
	add_child(Forma.caixa(Vector3(0.10, 0.05, 0.46), Color("#E8E2D6"), c + Vector3(-0.36, 0.02, 0.02), 0.3))
	for k in n:
		var s: Array = SINAIS[ids[k]]
		var cor := Color(str(s[1]))
		var z := -0.17 + 0.38 * k / float(n - 1)
		var zl: float = -0.17 + 0.38 * float(lugares[k]) / float(n - 1)
		var casa := c + Vector3(-0.27, 0.02, z)
		var no := Node3D.new()
		no.position = casa
		no.add_child(Forma.caixa(Vector3(0.055, 0.028, 0.036), cor, Vector3.ZERO, 0.5))
		no.add_child(Forma.caixa(Vector3(0.022, 0.016, 0.024), Color("#C6CCD2"), Vector3(0.036, 0, 0), 0.8))
		var l := letreiro(str(s[0]), 44)
		l.position = Vector3(0, 0.035, 0)
		no.add_child(l)
		add_child(no)
		var ent := c + Vector3(0.262, 0.02, zl)
		var cega := dif() > 0.6
		add_child(Forma.caixa(Vector3(0.012, 0.034, 0.046), Color("#8E949C") if cega else cor, ent + Vector3(0.008, 0, 0), 0.4))
		var e := letreiro(str(s[0]), 44)
		e.position = ent + Vector3(0.06, 0.04, 0)
		add_child(e)
		var fio := MeshInstance3D.new()
		fio.mesh = ImmediateMesh.new()
		fio.material_override = Forma.material(cor.darkened(0.15), 0.3)
		add_child(fio)
		_entradas.append({"s": k, "p": ent})
		_cabos.append({"s": k, "casa": casa, "no": no, "fio": fio, "ligado": false, "sai": c + Vector3(-0.31, 0.02, z), "ent": ent})
		_fio(_cabos[-1])


func plano() -> float:
	return centro().y + 0.03


func progresso() -> float:
	return float(_cabos.filter(func(x): return x["ligado"]).size()) / maxf(_cabos.size(), 1.0)


## O fio pendurado entre a saída e o plugue: uma fita com barriga.
func _fio(x: Dictionary) -> void:
	var im := (x["fio"] as MeshInstance3D).mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var a: Vector3 = x["sai"]
	var b: Vector3 = (x["no"] as Node3D).position - Vector3(0.027, 0, 0)
	for k in 15:
		var t := k / 14.0
		var p := a.lerp(b, t) + Vector3(0, 0.012 * sin(t * PI), 0.05 * sin(t * PI) * (1.0 if int(x["s"]) % 2 == 0 else -1.0))
		im.surface_set_normal(Vector3.UP)
		im.surface_add_vertex(p + Vector3(0, 0, -0.005))
		im.surface_set_normal(Vector3.UP)
		im.surface_add_vertex(p + Vector3(0, 0, 0.005))
	im.surface_end()


func apertar() -> void:
	_mao = -1
	var menor := 0.075
	for i in _cabos.size():
		if _cabos[i]["ligado"]:
			continue
		var p: Vector3 = (_cabos[i]["no"] as Node3D).position
		var d := Vector2(p.x - ponta.x, p.z - ponta.z).length()
		if d < menor:
			menor = d
			_mao = i
	if _mao >= 0:
		Visuais.tocar("pegar", -10.0)


func soltar() -> void:
	if _mao < 0:
		return
	var x: Dictionary = _cabos[_mao]
	_mao = -1
	for e: Dictionary in _entradas:
		if perto(e["p"], 0.055):
			if e["s"] == x["s"]:
				x["ligado"] = true
				(x["no"] as Node3D).position = e["p"] - Vector3(0.03, 0, 0)
				_fio(x)
				Visuais.tocar("encaixe_bom", -6.0)
				recado("⚡", e["p"] + Vector3(0, 0.07, 0), Color("#FFF3B0"), 44, 0.5)
				if progresso() >= 1.0:
					fim(nota_por(5.0 + _cabos.size() * 2.2, 0.22), 0.9)
				return
			errou(e["p"], "of_nao_entra")
	(x["no"] as Node3D).position = x["casa"]
	_fio(x)


func andar(_delta: float) -> void:
	if _mao >= 0 and not terminou:
		(_cabos[_mao]["no"] as Node3D).position = ponta + Vector3(0, 0.01, 0)
		_fio(_cabos[_mao])


func demo() -> Array:
	return demo_arrastar(_cabos[0]["casa"], _cabos[0]["ent"], 1.1)


func jogada() -> Array:
	for x: Dictionary in _cabos:
		if not x["ligado"]:
			return ["arrastar", x["casa"], x["ent"]]
	return []
