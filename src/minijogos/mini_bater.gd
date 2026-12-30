class_name MiniBater
extends MiniMundo
## Coqueteleira: segura e chacoalha pra cima e pra baixo no ritmo do drink (cada um tem o seu; os cremosos pedem mais).
## A agulha mostra a sua velocidade: no verde a mistura gela por igual. Teclado: alterna as setas.

var _pote: Node3D
var _base := Vector3.ZERO
var _antes := Vector3.INF
var _vel := 0.0  # vai e vem por segundo, suavizado
var _t := 0.0
var _no_ponto := 0.0
var _total := 0.0
var _lado := 0
var _desde := 9.0
var _tecla := 0


func plano() -> float:
	return centro().y + 0.12


func largura() -> float:
	return 0.5


func vista() -> Array:
	return [centro() + Vector3(0, 0.46, 0.46), centro() + Vector3(0, 0.1, 0), 40.0]


func limites() -> Rect2:
	return Rect2(centro().x - 0.14, centro().z - 0.14, 0.28, 0.28)


func acima_do_dedo() -> float:
	return 30.0


func _alvo() -> float:
	return float(cfg["ritmo"])


## A barra é a velocidade; o verde fica em volta do ritmo do drink.
func progresso() -> float:
	return clampf(_vel / (_alvo() * 2.0), 0.0, 1.0)


func faixa_boa() -> Vector2:
	return Vector2(0.36, 0.68)


func demo() -> Array:
	var c := centro() + Vector3(0, 0.12, 0)
	return demo_passar([c, c + Vector3(0, 0, -0.08), c + Vector3(0, 0, 0.08), c + Vector3(0, 0, -0.08), c + Vector3(0, 0, 0.08), c], 1.6)


func comecar() -> void:
	for ing in cfg["itens"]:
		gastar(str(ing))
	_pote = Node3D.new()
	_pote.add_child(PratosMundo.peca("coqueteleira"))
	_base = centro()
	_pote.position = _base
	add_child(_pote)


func teclas(v: Vector2, _delta: float) -> bool:
	var s := signi(roundi(v.y if absf(v.y) > absf(v.x) else v.x))
	if s != 0 and s != _tecla:
		_tecla = s
		_virou()
	ponta = _base + Vector3(0, 0.12, 0.06 * _tecla)
	return true


func _virou() -> void:
	_vel = lerpf(_vel, 0.5 / clampf(_desde, 0.05, 2.0), 0.5)
	_desde = 0.0
	Visuais.tocar("moedas", -20.0, 1.6)


func andar(delta: float) -> void:
	if terminou:
		return
	_desde += delta
	if _desde > 0.45:
		_vel = lerpf(_vel, 0.0, 1.0 - exp(-4.0 * delta))
	var mexe := apertado or por_tecla
	if mexe and _antes != Vector3.INF and not por_tecla:
		var dz := (ponta.z - _antes.z) + (ponta.x - _antes.x) * 0.5
		if absf(dz) > 0.002 and signi(int(signf(dz))) != _lado:
			_lado = signi(int(signf(dz)))
			_virou()
	_antes = ponta if mexe else Vector3.INF
	var alvo := _base + (Vector3(0, 0.07 + clampf(-(ponta.z - centro().z), -0.05, 0.1), (ponta.z - centro().z) * 0.4) if mexe else Vector3.ZERO)
	_pote.position = _pote.position.lerp(alvo, 1.0 - exp(-24.0 * delta))
	_pote.rotation.x = lerpf(_pote.rotation.x, (ponta.z - centro().z) * 3.0 if mexe else 0.0, 0.3)
	if _vel < _alvo() * 0.35:
		return
	_total += delta
	var bom := progresso() >= faixa_boa().x and progresso() <= faixa_boa().y
	if bom:
		_no_ponto += delta
	_t += delta * (1.0 if bom else 0.45)
	if _t >= float(cfg["segundos"]):
		_pote.create_tween().tween_property(_pote, "position", _base, 0.2)
		nota_final(nota_de(0.25 + _no_ponto / maxf(_total, 0.1)))
