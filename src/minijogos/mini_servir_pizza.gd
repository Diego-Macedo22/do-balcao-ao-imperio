class_name MiniServirPizza
extends MiniJogo
## Da tábua pro suporte, num gesto só: empurra a pá embaixo da pizza, ela levanta, leva até o suporte e solta em cima.
## Levar correndo faz a pizza escorregar na pá.

const FOLGA := 0.13  # mais perto que isso do suporte, soltar vale

var bancada: BancadaPizza
var _pa: Node3D
var _suporte: Node3D
var _alvo: MeshInstance3D
var _fase := 0  # 0 encaixar a pá, 1 levar, 2 caindo
var _pos := Vector3.ZERO  # centro da pá
var _vel := Vector3.ZERO
var _desliza := Vector2.ZERO  # quanto a pizza saiu do meio da pá
var _pegou := Vector3.INF
var _de_onde := Vector3.ZERO
var _alto := 0.0
var _direto := false


func passo_id() -> String:
	return "servir_pizza"


func plano() -> float:
	return BancadaPizza.LUGAR_PIZZA.y


func largura() -> float:
	return 0.98


func limites() -> Rect2:
	return Rect2(-0.25, -0.2, 0.9, 0.7)


func vista() -> Array:
	var c := Vector3(0.17, plano(), 0.10)
	return [c + Vector3(0, 0.78, 0.62), c, 44.0]


func titulo() -> String:
	return Dados.t("servir_titulo")


func dica() -> String:
	return "" if terminou else Dados.t(("servir_dica_0" if _fase == 0 else "servir_dica_1") + ("_teclas" if por_tecla else ""))


func texto_confirmar() -> String:
	return Dados.t("servir_direto")


func pode_confirmar() -> bool:
	return not terminou and _fase < 2


func comecar() -> void:
	arrasta = true
	bancada = movel as BancadaPizza
	_suporte = PizzaVisual.suporte()
	_suporte.position = BancadaPizza.LUGAR_SUPORTE
	add_child(_suporte)
	var cheio := _suporte.scale
	_suporte.scale = cheio * 0.3
	create_tween().tween_property(_suporte, "scale", cheio, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_alvo = anel(0.17, 0.008, Mira.COR_PERFEITO, 5)
	_alvo.position = BancadaPizza.LUGAR_SUPORTE + Vector3(0, PizzaVisual.ALTURA_SUPORTE + 0.004, 0)
	_alvo.visible = false
	add_child(_alvo)
	_pa = FornoPizza.pa()
	add_child(_pa)
	_pos = BancadaPizza.LUGAR_PIZZA + Vector3(0, 0, 0.42)
	_pa.position = _pos
	ponta = _pos


func apertar() -> void:
	if _fase == 0:
		_pegou = ponta
		_de_onde = _pos


func soltar() -> void:
	if _fase == 1:
		var d := _pizza_em() - BancadaPizza.LUGAR_SUPORTE
		if Vector2(d.x, d.z).length() < FOLGA:
			_descer()
		else:
			recado(Dados.t("servir_longe"), _pos + Vector3(0, 0.1, 0), Mira.COR_BOM, 34)
	_pegou = Vector3.INF


func _pizza_em() -> Vector3:
	return _pos + Vector3(_desliza.x, 0, _desliza.y)


func andar(delta: float) -> void:
	var c := BancadaPizza.LUGAR_PIZZA
	if _fase == 0:
		if apertado and _pegou != Vector3.INF:
			_pos.z = clampf(_de_onde.z + ponta.z - _pegou.z, c.z, c.z + 0.46)
			_pos.x = lerpf(_pos.x, c.x, 1.0 - exp(-14.0 * delta))
		_pa.position = _pos + Vector3(0, -0.008, 0)
		if _pos.z <= c.z + 0.02:
			_fase = 1
			_alvo.visible = true
			_pegou = ponta - (_pos - ponta) * 0.0
			_de_onde = _pos
			Visuais.tocar("whoosh", -10.0)
	elif _fase == 1:
		_alto = lerpf(_alto, 0.15, 1.0 - exp(-7.0 * delta))
		var quer := _pos
		if apertado and _pegou != Vector3.INF:
			quer = _de_onde + ponta - _pegou
			quer.x = clampf(quer.x, -0.3, 0.62)
			quer.z = clampf(quer.z, -0.15, 0.4)
			var im := BancadaPizza.LUGAR_SUPORTE  # perto do suporte ela é puxada pro meio
			var perto := Vector2(quer.x - im.x, quer.z - im.z).length()
			if perto < 0.05:
				quer.x = lerpf(quer.x, im.x, 0.5)
				quer.z = lerpf(quer.z, im.z, 0.5)
		elif _pegou == Vector3.INF:
			_de_onde = _pos
		var antes := _pos
		_pos.x = lerpf(_pos.x, quer.x, 1.0 - exp(-9.0 * delta))
		_pos.z = lerpf(_pos.z, quer.z, 1.0 - exp(-9.0 * delta))
		var v := (_pos - antes) / maxf(delta, 0.001)
		var freia := (v - _vel)
		_vel = v
		_desliza = (_desliza - Vector2(freia.x, freia.z) * 0.022).limit_length(0.09)
		_desliza = _desliza.lerp(Vector2.ZERO, 1.0 - exp(-0.7 * delta))
		_pa.position = _pos + Vector3(0, _alto - 0.008, 0)
		_pa.rotation.z = lerpf(_pa.rotation.z, clampf(-v.x * 0.22, -0.2, 0.2), 1.0 - exp(-8.0 * delta))
		var d := _pizza_em() - BancadaPizza.LUGAR_SUPORTE
		var longe := Vector2(d.x, d.z).length()
		pintar(_alvo, Mira.COR_PERFEITO if longe < 0.045 else (Mira.COR_BOM if longe < FOLGA else Mira.COR_LONGE))
		if bancada._visual_pizza != null:
			bancada._visual_pizza.position = _pizza_em() + Vector3(0, _alto, 0)
			bancada._visual_pizza.rotation.z = _pa.rotation.z
		if bancada._vapor != null:
			bancada._vapor.position = _pizza_em() + Vector3(0, _alto + 0.03, 0)


## Pega de novo depois de soltar no meio do caminho.
func _process(_d: float) -> void:
	if _fase == 1 and apertado and _pegou == Vector3.INF:
		_pegou = ponta
		_de_onde = _pos


func _descer() -> void:
	_fase = 2
	_alvo.visible = false
	var s := BancadaPizza.LUGAR_SUPORTE
	var d := _pizza_em() - s
	var longe := Vector2(d.x, d.z).length()
	var nota := "perfeito" if longe < 0.045 else ("bom" if longe < 0.085 else "torto")
	if not _direto:
		bancada.dar_nota(nota)
	var fica := s + Vector3(d.x, 0, d.z).limit_length(0.05) + Vector3(0, PizzaVisual.ALTURA_SUPORTE, 0)
	var pz := bancada._visual_pizza
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_pa, "position", _pa.position + Vector3(0, 0, 0.5), 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if pz != null:
		tw.tween_property(pz, "position", fica, 0.26).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT).set_delay(0.1)
		tw.tween_property(pz, "rotation:z", 0.0, 0.2)
	tw.chain().tween_callback(func():
		Visuais.tocar("prato_colocado", -2.0)
		if nota == "perfeito":
			Efeitos.brilho(self, to_global(fica + Vector3(0, 0.05, 0))))
	recado(Dados.t("servir_nota_" + nota), fica + Vector3(0, 0.12, 0), cor_nota(nota), 44, 0.8)
	fim(nota, 0.75)


## Com pressa: a pizza vai sozinha, sem nota de capricho.
func confirmar() -> void:
	if not pode_confirmar():
		return
	_direto = true
	_pos = BancadaPizza.LUGAR_SUPORTE
	_desliza = Vector2.ZERO
	_descer()


func largar() -> void:
	if is_instance_valid(bancada):
		if bancada._visual_pizza != null and not terminou:
			bancada._visual_pizza.position = BancadaPizza.LUGAR_PIZZA
			bancada._visual_pizza.rotation.z = 0.0
		if bancada._vapor != null:
			bancada._vapor.position = BancadaPizza.LUGAR_PIZZA + Vector3(0, 0.03, 0)


func demo() -> Array:
	var c := BancadaPizza.LUGAR_PIZZA
	if _fase == 0:
		return demo_arrastar(c + Vector3(0, 0, 0.40), c, 0.9)
	return demo_arrastar(c, BancadaPizza.LUGAR_SUPORTE, 1.0)
