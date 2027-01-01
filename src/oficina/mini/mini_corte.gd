class_name MiniCorte
extends MiniCostura
## Cortar o tecido no molde, com ele dobrado ao meio como se faz de verdade: a tesoura anda até onde o dedo leva, na velocidade dela, e
## corta onde passar. O que sai da mesa é o que foi cortado: abriu torto, a roupa nasce torta.
## cfg: roupa (o molde de Tecido), pergunta (o tecido certo).

const VEL := 0.24  # m/s da tesoura
const ESC := 1.0
const DOBRA := -0.11  # x da dobra do pano

var _alvo := PackedVector2Array()  # o risco do molde, de 1 em 1 cm
var _corte := PackedVector2Array()
var _p := Vector2.ZERO
var _ang := 0.0
var _i := 0
var _soma := 0.0
var _tes: Node3D
var _a: Node3D
var _b: Node3D
var _abre := 0.0
var _som := 0.0
var _anda := false
var _sobra: Node3D
var _pegou := false


func _preparar() -> void:
	var m: Array = Tecido.PECAS[str(cfg.get("roupa", "camiseta"))]["molde"]
	var pts := [Vector2(0, m[0][1])]
	for q: Array in m:
		pts.append(Vector2(q[0], q[1]))
	pts.append(Vector2(0, m[-1][1]))
	for k in pts.size() - 1:
		var a: Vector2 = pts[k] * ESC
		var b: Vector2 = pts[k + 1] * ESC
		var q := maxi(int(a.distance_to(b) / 0.010), 1)
		for j in q:
			_alvo.append(a.lerp(b, j / float(q)))
	_alvo.append(pts[-1] * ESC)
	_p = _alvo[0]
	_ang = (_alvo[1] - _alvo[0]).angle()
	_corte.append(_p)
	# o pano dobrado: a dobra à esquerda é redonda, as duas camadas aparecem na beirada
	_sobra = trabalho(Node3D.new())
	var alto := float(m[-1][1]) - float(m[0][1])
	var larg := 0.0
	for q: Array in m:
		larg = maxf(larg, q[0])
	var meio := Vector3((larg + 0.05) / 2.0, 0, (float(m[-1][1]) + float(m[0][1])) / 2.0)
	for k in 2:
		_sobra.add_child(Forma.caixa(Vector3(larg + 0.05, 0.004, alto + 0.07), cor_pano().darkened(0.10 * (1 - k)), _p3(Vector2(meio.x + 0.006 * (1 - k), meio.z + 0.006 * (1 - k)), -0.002 + k * 0.004), 0.1))
	var dobra := Forma.cilindro(0.005, alto + 0.07, cor_pano().lightened(0.08), _p3(Vector2(0, meio.z), 0.0), 0.1)
	dobra.rotation.x = PI / 2.0
	_sobra.add_child(dobra)
	# o molde de papel por cima, com o risco
	var papel := PackedVector2Array(pts.map(func(v): return v * ESC * 0.985))
	var mol := Tecido.new()
	mol._por(papel, 0, false)
	var mi := MeshInstance3D.new()
	mi.mesh = Tecido.malha(mol.pedacos, Color("#F7E9C4"), Color("#F7E9C4"))
	mi.material_override = Tecido.material()
	mi.position = _p3(Vector2.ZERO, 0.0046)
	_sobra.add_child(mi)
	for k in range(0, _alvo.size() - 1, 2):
		_sobra.add_child(fio(_p3(_alvo[k], 0.006), _p3(_alvo[mini(k + 1, _alvo.size() - 1)], 0.006), Color("#3A2B24"), 0.004))
	for q in [Vector2(0.03, meio.z - alto * 0.2), Vector2(0.03, meio.z + alto * 0.25)]:  # os alfinetes que seguram o papel
		var al := Forma.peca("cost_alfinete", Color("#D9382E"))
		al.position = _p3(q, 0.010)
		al.rotation = Vector3(0, 0.5, 1.45)
		_sobra.add_child(al)
	_tes = trabalho(viva("cost_tesoura", Color("#D9382E"), Color("#2A2D33")))
	_a = _tes.find_child("LaminaA", true, false)
	_b = _tes.find_child("LaminaB", true, false)
	_por_tesoura(0.0)


func _p3(v: Vector2, y := 0.008) -> Vector3:
	return centro() + Vector3(DOBRA + v.x, y, v.y)


func plano() -> float:
	return centro().y + 0.012


func progresso() -> float:
	return float(_i) / maxf(_alvo.size() - 1, 1.0) if _fase != "escolha" else -1.0


func _por_tesoura(delta: float) -> void:
	var d := Vector2.from_angle(_ang)
	_tes.position = _p3(_p - d * 0.008, 0.014)
	_tes.rotation.y = -_ang
	_abre = lerpf(_abre, 0.30 + 0.24 * sin(tempo * 17.0) if _anda else 0.34, clampf(delta * 20.0, 0.0, 1.0))
	if _a != null and _b != null:
		_a.rotation.y = _abre
		_b.rotation.y = -_abre


func andar(delta: float) -> void:
	if _fase == "escolha" or terminou:
		return
	_anda = false
	var v := Vector2(ponta.x - centro().x - DOBRA, ponta.z - centro().z)
	if apertado and (_pegou or v.distance_to(_p) < 0.07):
		_pegou = true
		var d := v - _p
		if d.length() > 0.003:
			_anda = true
			_ang = rotate_toward(_ang, d.angle(), delta * 9.0)
			var passo_m := minf(VEL * lerpf(1.0, 1.25, dif()) * delta, d.length())
			_p += Vector2.from_angle(_ang) * passo_m
			if _p.distance_to(_corte[-1]) > 0.004:
				_cortou()
	elif not apertado:
		_pegou = false
	_por_tesoura(delta)


func _cortou() -> void:
	add_child(trabalho_fio(_corte[-1], _p))
	_corte.append(_p)
	_som -= 1.0
	if _som <= 0.0:
		_som = 7.0
		Visuais.tocar("faca_corte_unico", -12.0, 1.3)
	# até onde do risco já chegou: o ponto mais perto, só pra frente
	var melhor := _i
	for k in range(_i, mini(_i + 7, _alvo.size())):
		if _alvo[k].distance_to(_p) <= _alvo[melhor].distance_to(_p):
			melhor = k
	_i = melhor
	var fora := _alvo[_i].distance_to(_p)
	_soma += fora
	if fora > lerpf(0.040, 0.030, dif()):
		errou(_p3(_p), "cst_saiu_risco")
		_p = _alvo[_i]
		_ang = (_alvo[mini(_i + 1, _alvo.size() - 1)] - _p).angle() if _i < _alvo.size() - 1 else _ang
		_corte.append(_p)
		_pegou = false
		apertado = false
	if _i >= _alvo.size() - 2:
		_abrir()


func trabalho_fio(a: Vector2, b: Vector2) -> Node3D:
	var f := fio(_p3(a, 0.0075), _p3(b, 0.0075), Color("#2B211C"), 0.0045)
	f.set_meta("some", true)
	return f


## Cortou tudo: a sobra sai pro lado e a peça abre da dobra, do tamanho e da forma que a tesoura deixou.
func _abrir() -> void:
	terminou = true
	var t := Tecido.new()
	var lado := PackedVector2Array([_alvo[0]])
	for v in _corte:
		if v.distance_to(lado[-1]) > 0.005:
			lado.append(Vector2(maxf(v.x, 0.0), v.y))
	lado.append(Vector2(0, _alvo[-1].y))
	if Geometry2D.triangulate_polygon(lado).is_empty():
		lado = _alvo
	t._por(lado, 0, false)
	var esp := PackedVector2Array()
	for v in lado:
		esp.append(Vector2(-v.x, v.y))
	esp.reverse()
	t._por(esp, 0, false)
	var peca := MeshInstance3D.new()
	peca.mesh = Tecido.malha(t.pedacos, cor_pano(), cor_pano())
	peca.material_override = Tecido.material()
	peca.position = _p3(Vector2.ZERO, 0.012)
	add_child(peca)
	peca.scale.x = 0.45
	var tw := create_tween()
	tw.tween_property(_sobra, "position:x", 0.5, 0.35).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(peca, "scale:x", 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(peca, "position:x", centro().x, 0.4)
	for f in get_children():
		if f.has_meta("some") and f != _sobra:
			(f as Node3D).visible = false
	Visuais.tocar("embrulhar_som", -8.0)
	terminou = false
	var m := _soma / maxf(_corte.size(), 1.0)
	fim(nota_de(1.0 - erros * 0.15 - maxf(m - 0.005, 0.0) * 26.0), 1.3)


func _demo() -> Array:
	var r: Array = []
	for k in range(0, mini(_alvo.size(), 40), 5):
		r.append(_p3(_alvo[k]))
	return demo_passar(r, 2.0)


func _gesto() -> Array:
	return ["seguir", func(): return [_p3(_alvo[mini(_i + 3, _alvo.size() - 1)]), not terminou and is_inside_tree()]]
