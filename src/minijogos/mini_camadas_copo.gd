class_name MiniCamadasCopo
extends MiniMundo
## Drink em camadas: segura pra virar a garrafa, solta pra segurar o fio. Fio fino faz a camada assentar no fundo e o copo
## fica com o pôr do sol; fio grosso mistura tudo.

const FINO := Vector2(0.28, 0.58)

var _fio := 0.0
var _cheio := 0.0
var _bom := 0.0
var _garrafa: Node3D
var _filete: MeshInstance3D
var _camada: Node3D


func plano() -> float:
	return centro().y + 0.16


func largura() -> float:
	return 0.4


func vista() -> Array:
	return [centro() + Vector3(0, 0.26, 0.42), centro() + Vector3(0, 0.09, 0), 38.0]


func teclas(_v: Vector2, _d: float) -> bool:
	return true


func progresso() -> float:
	return _fio


func faixa_boa() -> Vector2:
	return FINO


func demo() -> Array:
	return demo_segurar(centro() + Vector3(0, 0.14, 0), 0.8)


func comecar() -> void:
	gastar(str(cfg["ing"]))
	var copo := PratosMundo.peca(str(cfg["copo"]))
	copo.position = centro()
	add_child(copo)
	var fundo := PratosMundo.peca("liq:%s:%s%s" % [cfg["cor2"], cfg["cor2"], ":t" if cfg["copo"] == "copo_tropical" else ""])
	fundo.position = centro() + Vector3(0, 0.012, 0)
	add_child(fundo)
	_camada = Node3D.new()
	_camada.position = centro() + Vector3(0, 0.0125, 0)
	add_child(_camada)
	var c := CylinderMesh.new()
	if cfg["copo"] == "copo_tropical":
		_camada.position.y += 0.0325
		c.top_radius = 0.0335
		c.bottom_radius = 0.0095
		c.height = 0.042
	else:
		c.top_radius = 0.0292
		c.bottom_radius = 0.0262
		c.height = 0.05
	_camada.add_child(LojaQuiosque._parte(c, Color(str(cfg["cor"])), Vector3(0, c.height / 2.0, 0)))
	_camada.scale.y = 0.01
	_garrafa = Node3D.new()
	var g := PratosMundo.modelo_do_ingrediente(rid(), str(cfg["ing"]))
	g.position = Vector3(0, -0.14, 0)
	_garrafa.add_child(g)
	_garrafa.position = centro() + Vector3(0.05, 0.2, 0)
	add_child(_garrafa)
	var f := CylinderMesh.new()
	f.top_radius = 0.002
	f.bottom_radius = 0.0014
	f.height = 0.14
	_filete = LojaQuiosque._parte(f, Color(str(cfg["cor"])), centro() + Vector3(0.012, 0.11, 0))
	add_child(_filete)


func andar(delta: float) -> void:
	_garrafa.rotation.z = lerpf(_garrafa.rotation.z, 0.5 + 1.5 * _fio if not terminou else 0.0, 0.25)
	_filete.visible = _fio > 0.06 and not terminou
	_filete.scale = Vector3(0.4 + 2.6 * _fio, 1, 0.4 + 2.6 * _fio)
	if terminou:
		return
	_fio = clampf(_fio + delta * (0.75 if apertado else -1.1), 0.0, 1.0)
	if _fio < 0.06:
		return
	var passo_agora := delta * (0.12 + 0.5 * _fio)
	_cheio += passo_agora
	if _fio >= FINO.x and _fio <= FINO.y:
		_bom += passo_agora
	elif _fio < FINO.x:
		_bom += passo_agora * 0.7
	_camada.scale.y = clampf(_cheio, 0.01, 1.0)
	if _cheio >= 1.0:
		_fio = 0.0
		arte()["camadas"] = [clampf(_bom, 0.0, 1.0)]
		nota_final(nota_de(_bom + 0.05))
