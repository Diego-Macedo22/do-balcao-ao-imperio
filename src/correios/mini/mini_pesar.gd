class_name MiniPesar
extends MiniCorreio
## Pôr a coisa no prato da balança. Com a balança digital o número aparece sozinho; na de braço, é correr o peso pela régua
## até o fiel ficar deitado.

const PRATO := Vector3(-0.2, 0.0, -0.06)
const REGUA := [-0.32, 0.32]
const KG_MAX := 8.0

var _no: Node3D
var _prato: Node3D
var _braco: Node3D
var _cursor_peso: Node3D
var _visor: Label3D
var _pegou := ""
var _em_cima := false
var _x := 0.0
var _certo_t := 0.0
var _balanco := 0.0
var _vel := 0.0


func digital() -> bool:
	return Correio.tem_equip("digital")


func _kg() -> float:
	return remap(_x, REGUA[0], REGUA[1], 0.0, KG_MAX)


func comecar() -> void:
	arrasta = true
	var c := centro()
	add_child(Forma.caixa(Vector3(0.26, 0.05, 0.22), Color("#159A8C"), c + PRATO + Vector3(0, 0.025, 0)))
	add_child(Forma.caixa(Vector3(0.05, 0.03, 0.05), Color("#C9CDD2"), c + PRATO + Vector3(0, 0.062, 0), 0.7))
	_prato = Node3D.new()
	_prato.position = c + PRATO + Vector3(0, 0.08, 0)
	_prato.add_child(Forma.cilindro(0.115, 0.012, Color("#E3E7EA"), Vector3.ZERO, 0.8))
	add_child(_prato)
	_visor = placa("— kg", c + PRATO + Vector3(0, 0.04, 0.135), 58, Color("#8CFFB8"))
	add_child(Forma.caixa(Vector3(0.15, 0.045, 0.012), Color("#20312E"), c + PRATO + Vector3(0, 0.032, 0.112), 0.2))
	_x = REGUA[0]
	if not digital():
		_braco = Node3D.new()
		_braco.position = c + Vector3(0, 0.02, 0.2)
		_braco.add_child(Forma.caixa(Vector3(0.7, 0.01, 0.022), Color("#D9B45A"), Vector3.ZERO, 0.6))
		for k in 9:
			_braco.add_child(Forma.caixa(Vector3(0.003, 0.012, 0.022 if k % 2 == 0 else 0.013), Color("#5B4320"), Vector3(lerpf(REGUA[0], REGUA[1], k / 8.0), 0.001, 0)))
		add_child(Forma.cilindro(0.01, 0.03, Color("#8A6B2F"), c + Vector3(0, 0.005, 0.2)))
		_cursor_peso = Node3D.new()
		_cursor_peso.add_child(Forma.cilindro(0.026, 0.04, Color("#E4572E"), Vector3(0, 0.024, 0), 0.5))
		_braco.add_child(_cursor_peso)
		add_child(_braco)
	_no = coisa(0.19)
	_no.position = c + Vector3(0.24, 0, -0.03)
	add_child(_no)


func texto_dica() -> String:
	return texto("_dica" if not _em_cima or digital() else "_dica2")


func apertar() -> void:
	if not _em_cima and perto(_no.position, 0.13):
		_pegou = "coisa"
		Visuais.tocar("pegar", -8.0)
	elif _em_cima and not digital() and absf(ponta.z - (centro().z + 0.2)) < 0.11 and absf(ponta.x - _x) < 0.1:
		_pegou = "peso"


func soltar() -> void:
	if _pegou == "coisa":
		if Vector2(ponta.x - PRATO.x, ponta.z - centro().z - PRATO.z).length() < 0.15:
			_em_cima = true
			remove_child(_no)
			_prato.add_child(_no)
			_no.position = Vector3(0, 0.006, 0)
			_vel = -0.5
			Visuais.tocar("caixa_batendo", -10.0, 1.2)
		else:
			_no.create_tween().tween_property(_no, "position", centro() + Vector3(0.24, 0, -0.03), 0.16)
	_pegou = ""


func andar(delta: float) -> void:
	if _pegou == "coisa":
		seguir(_no, delta, 0.1)
	if terminou or not _em_cima:
		return
	var peso := float(pacote["peso"])
	_balanco += _vel * delta
	_vel += (-_balanco * 180.0 - _vel * 9.0) * delta
	_prato.position.y = centro().y + 0.08 + _balanco * 0.05
	if digital():
		_certo_t += delta
		_visor.text = "%.1f kg" % (peso * minf(_certo_t / 0.7, 1.0))
		if _certo_t > 0.9:
			_pesou()
		return
	if _pegou == "peso":
		_x = clampf(ponta.x, REGUA[0], REGUA[1])
	_cursor_peso.position.x = _x
	var erro := _kg() - peso
	_braco.rotation.z = lerp_angle(_braco.rotation.z, clampf(-erro * 0.09, -0.22, 0.22), minf(delta * 9.0, 1.0))
	_visor.text = "%.1f kg" % _kg()
	_visor.modulate = Color("#8CFFB8") if absf(erro) < 0.3 else Color("#FFC36B")
	_certo_t = _certo_t + delta if absf(erro) < 0.3 else 0.0
	if _certo_t > 0.35:
		_pesou()


func _pesou() -> void:
	_visor.text = "%.1f kg" % float(pacote["peso"])
	fez["peso"] = pacote["peso"]
	Visuais.tocar("bip_caixa", -6.0)
	recado("%.1f kg" % float(pacote["peso"]), centro() + PRATO + Vector3(0, 0.3, 0), cor_nota("perfeito"), 54)
	fim(nota_por(12.0), 0.7)


func demo() -> Array:
	if not _em_cima:
		return demo_arrastar(centro() + Vector3(0.24, 0, -0.03), centro() + PRATO, 0.8)
	return demo_arrastar(centro() + Vector3(_x, 0, 0.2), centro() + Vector3(remap(float(pacote["peso"]), 0.0, KG_MAX, REGUA[0], REGUA[1]), 0, 0.2), 0.9) if not digital() else []


## O gesto que falta agora ([de, até]): serve pro teste jogar com o ponteiro de verdade.
func gesto() -> Array:
	var d := demo()
	return [d[1][1], d[3][1]] if not d.is_empty() else []
