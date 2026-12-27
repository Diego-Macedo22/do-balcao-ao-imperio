class_name MiniMedir
extends MiniCorreio
## Esticar a fita métrica de uma ponta à outra: o comprimento e depois a altura (deitada do lado). Sai o tamanho da caixa.

const CM := {"p": [22, 16], "m": [33, 24], "g": [46, 34]}

var _no: Node3D
var _pontos: Array = []  # [[de, até, cm], ...]
var _i := 0
var _pegou := false
var _fita: MeshInstance3D
var _num: Label3D
var _marcas: Array = []


func comecar() -> void:
	arrasta = true
	var c := centro()
	var l: float = {"p": 0.2, "m": 0.27, "g": 0.35}[pacote["tam"]]
	_no = coisa(l)
	_no.position = c + Vector3(0, 0, -0.05)
	add_child(_no)
	var b := Forma.medida(_no)
	var z := c.z - 0.05 + b.size.z / 2.0 + 0.035
	var x := b.size.x / 2.0 + 0.02
	_pontos = [[Vector3(-x, c.y, z), Vector3(x, c.y, z), CM[pacote["tam"]][0]],
		[Vector3(x + 0.035, c.y, z - 0.02), Vector3(x + 0.035, c.y, c.z - 0.05 - b.size.z / 2.0 - 0.03), CM[pacote["tam"]][1]]]
	_fita = Forma.caixa(Vector3(1, 0.004, 0.02), Color("#FFD23F"), c, 0.2)
	_fita.visible = false
	add_child(_fita)
	_num = placa("", c, 46, Color("#FFE27A"))
	_marcar()


func _marcar() -> void:
	for m in _marcas:
		m.queue_free()
	_marcas = []
	for k in 2:
		var a := anel(0.026, 0.007, Color("#FFD23F") if k == 0 else Color("#FFFFFF"))
		a.position = _pontos[_i][k] + Vector3(0, 0.006, 0)
		add_child(a)
		_marcas.append(a)


func apertar() -> void:
	if perto(_pontos[_i][0], PERTO):
		_pegou = true
		Visuais.tocar("pegar", -10.0, 1.4)


func soltar() -> void:
	if not _pegou:
		return
	_pegou = false
	if not perto(_pontos[_i][1], 0.07):
		_fita.visible = false
		_num.text = ""
		errou(_pontos[_i][1], "cor_fita_curta")
		return
	recado("%d cm" % _pontos[_i][2], _pontos[_i][1] + Vector3(0, 0.05, 0), cor_nota("perfeito"), 44)
	Visuais.tocar("encaixe_bom", -8.0)
	_i += 1
	if _i < _pontos.size():
		_fita.visible = false
		_marcar()
		return
	fez["tam"] = pacote["tam"]
	recado(Dados.t("cor_tam_" + str(pacote["tam"])), centro() + Vector3(0, 0.2, -0.05), Color("#FFE27A"), 60)
	fim(nota_por(9.0), 0.9)


func titulo() -> String:
	return "%s (%d/2)" % [texto(), mini(_i + 1, 2)]


func andar(_delta: float) -> void:
	if not _pegou or terminou:
		return
	var de: Vector3 = _pontos[_i][0]
	var ate := Vector3(ponta.x, de.y, ponta.z)
	var d := ate - de
	_fita.visible = d.length() > 0.01
	_fita.position = (de + ate) / 2.0 + Vector3(0, 0.008, 0)
	_fita.scale.x = maxf(d.length(), 0.01)
	_fita.rotation.y = -atan2(d.z, d.x)
	_num.position = ate + Vector3(0, 0.05, 0.02)
	_num.text = "%d cm" % roundi(d.length() / (_pontos[_i][1] - de).length() * _pontos[_i][2])


func demo() -> Array:
	return demo_arrastar(_pontos[mini(_i, 1)][0], _pontos[mini(_i, 1)][1], 0.8)


func gesto() -> Array:
	return _pontos[mini(_i, 1)].slice(0, 2)
