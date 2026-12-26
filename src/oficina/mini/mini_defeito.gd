class_name MiniDefeito
extends MiniOficina
## Diagnóstico: encosta a ponta do medidor em cada peça e vê o ponteiro. Peça boa sobe pro verde e fica; a estragada treme e cai.
## Depois diz qual é. cfg: conjunto, defeito (id; o serviço sorteia), cores.

var _pontos: Array = []  # {id, p, lido}
var _lendo := -1
var _t := 0.0
var _ultimo := -1
var _agulha: Node3D
var _luz: MeshInstance3D
var _ponta_no: Node3D
var _marcas: Array = []


func comecar() -> void:
	var m := MontagemOficina.montar(cfg, false)
	m.position = centro() + Vector3(0.10, 0, 0)
	add_child(m)
	for d: Dictionary in MontagemOficina.conjunto(str(cfg["conjunto"]))["pecas"]:
		var no := m.get_node_or_null(NodePath(str(d["id"]).validate_node_name())) as Node3D
		if no == null or not bool(d.get("mede", true)):
			continue
		var b := Forma.medida(no)
		var p := m.position + no.transform * Vector3(b.get_center().x, b.end.y, b.get_center().z)
		for q: Dictionary in _pontos:  # peça em cima de peça: as marcas não se cobrem
			if Vector2(q["p"].x - p.x, q["p"].z - p.z).length() < 0.05:
				p.x += 0.055
		_pontos.append({"id": d["id"], "nome": MontagemOficina.nome(d), "p": p, "lido": false})
		var a := anel(0.022, 0.006, Color("#FFD23F"), 5)
		a.position = p + Vector3(0, 0.006, 0)
		add_child(a)
		_marcas.append(a)
	if not cfg.has("defeito") or not _pontos.any(func(q): return q["id"] == cfg["defeito"]):
		cfg["defeito"] = _pontos.pick_random()["id"]
	var med := Node3D.new()
	med.position = centro() + Vector3(-0.31, 0, 0.0)
	med.rotation.x = deg_to_rad(14)
	add_child(med)
	med.add_child(Forma.caixa(Vector3(0.16, 0.04, 0.24), Color("#F2B33D"), Vector3(0, 0.02, 0), 0.5))
	med.add_child(Forma.caixa(Vector3(0.13, 0.004, 0.10), Color("#FBF6EA"), Vector3(0, 0.042, -0.055)))
	med.add_child(Forma.caixa(Vector3(0.05, 0.005, 0.02), Mira.COR_PERFEITO, Vector3(0.034, 0.044, -0.09)))
	med.add_child(Forma.cilindro(0.03, 0.014, Color("#2A2D33"), Vector3(0, 0.046, 0.055)))
	_luz = Forma.esfera(0.011, Color("#50565F"), Vector3(0.055, 0.045, 0.02))
	med.add_child(_luz)
	_agulha = Node3D.new()
	_agulha.position = Vector3(0, 0.048, -0.012)
	_agulha.add_child(Forma.caixa(Vector3(0.005, 0.003, 0.075), Color("#D9382E"), Vector3(0, 0, -0.037)))
	med.add_child(_agulha)
	_ponta_no = Node3D.new()
	_ponta_no.add_child(Forma.cilindro(0.002, 0.03, Color("#C6CCD2"), Vector3(0, 0.015, 0), 0.8, 0.005))
	_ponta_no.add_child(Forma.cilindro(0.011, 0.10, Color("#D9382E"), Vector3(0, 0.08, 0), 0.5))
	_ponta_no.rotation.z = -0.35
	add_child(_ponta_no)


func plano() -> float:
	return centro().y + 0.05


func progresso() -> float:
	return clampf(_t / _demora(), 0.0, 1.0) if _lendo >= 0 else float(_pontos.filter(func(q): return q["lido"]).size()) / maxf(_pontos.size(), 1.0)


func _demora() -> float:
	return 0.75


## Onde a marca aparece no plano em que o dedo anda: a câmera olha de lado, e peça alta (o cooler) parece mais pro fundo.
func _visto(p: Vector3) -> Vector3:
	var cam: Vector3 = vista()[0]
	return cam + (p - cam) * ((plano() - cam.y) / (p.y - cam.y))


func apertar() -> void:
	_lendo = -1
	var d := 0.06
	for i in _pontos.size():
		var v := _visto(_pontos[i]["p"])
		var x := Vector2(ponta.x - v.x, ponta.z - v.z).length()
		if x < d:
			d = x
			_lendo = i
	_t = 0.0


func soltar() -> void:
	_lendo = -1


func opcoes() -> Array:
	if terminou:
		return []
	return _pontos.filter(func(q): return q["lido"]).map(func(q): return [Dados.t("of_e_esta", {"peca": q["nome"]}), ""])


func escolher(i: int) -> void:
	var lidos := _pontos.filter(func(q): return q["lido"])
	if i >= lidos.size() or terminou:
		return
	var q: Dictionary = lidos[i]
	if q["id"] == cfg["defeito"]:
		recado(Dados.t("of_achou"), q["p"] + Vector3(0, 0.12, 0), cor_nota("perfeito"), 40)
		fim(["perfeito", "bom"][mini(erros, 1)] if erros < 2 else "torto", 0.9)
	else:
		errou(q["p"], "of_essa_boa")


func andar(delta: float) -> void:
	_ponta_no.position = ponta if _lendo < 0 else _pontos[_lendo]["p"]
	var alvo := 0.0
	if _lendo >= 0:
		_t += delta
		var ruim: bool = _pontos[_lendo]["id"] == cfg["defeito"]
		var f := clampf(_t / _demora(), 0.0, 1.0)
		if ruim:
			alvo = f * 0.5 * (0.6 + 0.4 * sin(tempo * 34.0)) if f < 1.0 else 0.08 + 0.05 * sin(tempo * 40.0)
		else:
			alvo = f * 0.86 + 0.03 * sin(tempo * 30.0) * (1.0 - f)
		if f >= 1.0 and not _pontos[_lendo]["lido"]:
			_pontos[_lendo]["lido"] = true
			_ultimo = _lendo
			Visuais.tocar("encaixe_torto" if ruim else "bip_caixa", -6.0)
			pintar(_marcas[_lendo], Color("#FFF8EE"))
		_luz.material_override = Forma.material(Mira.COR_PERFEITO if f >= 1.0 and not ruim else (Color("#D9382E") if f >= 1.0 else Color("#50565F")))
	_agulha.rotation.y = lerpf(_agulha.rotation.y, deg_to_rad(lerpf(48.0, -48.0, alvo)), minf(delta * 12.0, 1.0))


func demo() -> Array:
	return demo_segurar(_pontos[0]["p"], 0.9)
