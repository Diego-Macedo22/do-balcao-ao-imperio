class_name MiniPecas
extends MiniOficina
## Montar e desmontar: arrasta cada peça pro lugar dela (ou de lá pra bandeja). A que é a vez brilha; com prática, só a sombra do lugar.
## cfg: conjunto, modo "por"/"tirar"/"trocar", so ([ids]; vazio = todas), cores.

const PEGA := 0.09

var _fila: Array = []  # {d, no, casa (Transform no móvel), solta (Vector3), feito}
var _na_mao := -1
var _desvio := Vector3.ZERO
var _notas: Array = []
var _fant: Node3D
var _anel: MeshInstance3D
var _raiz: Node3D
var _nova: Node3D


func _modo() -> String:
	return str(cfg.get("modo", "por"))


func comecar() -> void:
	arrasta = true
	var id := str(cfg["conjunto"])
	var so: Array = cfg.get("so", [])
	var pecas: Array = MontagemOficina.conjunto(id)["pecas"].filter(func(d): return so.is_empty() or so.has(d["id"]))
	if so.is_empty() and cfg.has("ate"):
		pecas = pecas.slice(0, int(cfg["ate"]))
	var fora: Array = pecas.map(func(d): return d["id"])
	_raiz = MontagemOficina.montar({"conjunto": id, "cores": cfg.get("cores", []), "sem": fora + (cfg.get("sem", []) as Array)})
	_raiz.position = centro()
	add_child(_raiz)
	if _modo() == "tirar":
		pecas = pecas.duplicate()
		pecas.reverse()
	var n := pecas.size()
	for k in n:
		var d: Dictionary = pecas[k]
		var no := MontagemOficina.peca(d, cfg.get("cores", []))
		var casa := Transform3D(Basis.IDENTITY, centro()) * MontagemOficina.lugar(d)
		var lado := 1.0 if k % 2 == 0 else -1.0
		var fileira := k / 2
		var solta := centro() + Vector3(lado * (0.33 + 0.02 * (fileira % 2)), 0.0, -0.13 + 0.115 * (fileira % 4))
		add_child(no)
		if _modo() == "por":
			no.position = solta
			no.basis = casa.basis
		else:
			no.transform = casa
		_fila.append({"d": d, "no": no, "casa": casa, "solta": solta, "feito": false, "etapa": 0})
	_anel = anel(0.05, 0.006, Color("#FFD23F"), 5)
	add_child(_anel)
	_mirar()


func _vez() -> int:
	for i in _fila.size():
		if not _fila[i]["feito"]:
			return i
	return -1


## Onde a peça da vez está e pra onde vai.
func _destino(x: Dictionary) -> Vector3:
	if _modo() == "por" or (_modo() == "trocar" and x["etapa"] == 1):
		return x["casa"].origin
	return x["solta"]


func _mirar() -> void:
	if _fant != null:
		_fant.queue_free()
		_fant = null
	var i := _vez()
	if i < 0:
		return
	var x: Dictionary = _fila[i]
	if _destino(x) == x["casa"].origin:
		_fant = MontagemOficina.peca(x["d"], cfg.get("cores", []))
		Forma.fantasma(_fant)
		_fant.transform = x["casa"]
		add_child(_fant)


func titulo() -> String:
	var i := _vez()
	var nome := "" if i < 0 else MontagemOficina.nome(_fila[i]["d"])
	return texto() + ("" if nome == "" else ": " + nome)


func progresso() -> float:
	return float(_fila.filter(func(x): return x["feito"]).size()) / maxf(_fila.size(), 1.0)


func _posto(i: int) -> Vector3:
	return _fila[i]["no"].position


func _meio(i: int) -> Vector3:
	var b := Forma.medida(_fila[i]["no"])
	return _fila[i]["no"].transform * b.get_center()


func apertar() -> void:
	var melhor := -1
	var dist := PEGA
	for i in _fila.size():
		if _fila[i]["feito"]:
			continue
		var m := _meio(i)
		var d := Vector2(ponta.x - m.x, ponta.z - m.z).length() - (0.02 if i == _vez() else 0.0)
		if d < dist:
			dist = d
			melhor = i
	if melhor < 0:
		return
	if melhor != _vez():
		errou(_meio(melhor), "of_outra_antes")
		Efeitos.pulinho(_fila[melhor]["no"])
		return
	_na_mao = melhor
	_desvio = _posto(melhor) - ponta
	_desvio.y = 0.0
	Visuais.tocar("pegar", -6.0)


func soltar() -> void:
	if _na_mao < 0:
		return
	var i := _na_mao
	_na_mao = -1
	var x: Dictionary = _fila[i]
	var no: Node3D = x["no"]
	var alvo := _destino(x)
	# vale onde o dedo soltou: a peça vem atrás dele, e num arrasto rápido (ou celular lento) ainda estava no caminho
	no.position = Vector3(ponta.x + _desvio.x, no.position.y, ponta.z + _desvio.z)
	var d := Vector2(no.position.x - alvo.x, no.position.z - alvo.z).length()
	var encaixe := alvo.is_equal_approx(x["casa"].origin)
	if encaixe and d > 0.085 or (not encaixe and Vector2(no.position.x - x["casa"].origin.x, no.position.z - x["casa"].origin.z).length() < 0.12):
		no.create_tween().tween_property(no, "position", x["solta"] if encaixe else x["casa"].origin, 0.2)
		return
	var tw := no.create_tween()
	if encaixe:
		var n := "perfeito" if d < lerpf(0.032, 0.02, dif()) else ("bom" if d < 0.058 else "torto")
		_notas.append(n)
		recado(Dados.t("mira_" + n), alvo + Vector3(0, 0.10, 0), cor_nota(n), 30)
		Visuais.tocar("obra_confirma", -4.0)
		tw.tween_property(no, "position", alvo + Vector3(0, 0.015, 0), 0.08)
		tw.tween_property(no, "position", alvo, 0.07)
	else:
		_notas.append("perfeito")
		Visuais.tocar("prato_colocado", -8.0)
		tw.tween_property(no, "position", Vector3(no.position.x, centro().y, no.position.z), 0.12)
	if _modo() == "trocar" and x["etapa"] == 0:
		# a estragada foi pra bandeja; agora chega a nova
		x["etapa"] = 1
		for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = Forma.material(Color("#7A2018", 0.45), 0.1, true)
		var nova := MontagemOficina.peca(x["d"], cfg.get("cores", []))
		nova.basis = x["casa"].basis
		x["solta"] = centro() + Vector3(-0.33, 0, 0.06)
		nova.position = x["solta"]
		add_child(nova)
		Efeitos.pulinho(nova)
		x["no"] = nova
	else:
		x["feito"] = true
	_mirar()
	if _vez() < 0:
		var final := media(_notas)
		if erros > 0 and final == "perfeito":
			final = "bom"
		fim(final, 0.8)


func andar(delta: float) -> void:
	var i := _vez()
	_anel.visible = i >= 0 and _na_mao < 0 and (dif() < 0.7 or tempo > 6.0)
	if i >= 0:
		var m := _meio(i)
		_anel.position = Vector3(m.x, centro().y + 0.004 + (0.0 if _modo() == "por" else 0.12), m.z)
		_anel.scale = Vector3(1, 0.15, 1) * (1.0 + 0.08 * sin(tempo * 7.0))
	if _na_mao >= 0:
		var no: Node3D = _fila[_na_mao]["no"]
		var p := ponta + _desvio
		no.position = no.position.lerp(Vector3(p.x, centro().y + 0.10, p.z), minf(delta * 22.0, 1.0))
	if _fant != null:
		_fant.visible = dif() < 0.85 or _na_mao >= 0


func limites() -> Rect2:
	return Rect2(-0.46, -0.24, 0.92, 0.58)


func largura() -> float:
	return 0.95


func demo() -> Array:
	return demo_arrastar(_meio(0), _destino(_fila[0]) + _meio(0) - _posto(0), 0.9)
