class_name MiniCamadas
extends MiniMundo
## Tiramisù: as camadas vão e vêm em cima do prato; toca pra soltar uma sobre a outra. Torta demais, escorrega.

var _k := 0
var _x := 0.0
var _t := 0.0
var _desvios: Array = []
var _notas: Array = []
var _no: Node3D
var _sil: MeshInstance3D
var _cai := false


func plano() -> float:
	return centro().y + 0.06


func largura() -> float:
	return 0.46


func vista() -> Array:
	return [centro() + Vector3(0, 0.22, 0.46), centro() + Vector3(0, 0.06, 0.0), 38.0]


func progresso() -> float:
	return float(_k) / cfg["camadas"].size()


func teclas(_v: Vector2, _delta: float) -> bool:
	return true


func _alto(k: int) -> float:
	var y := float(cfg["y"])
	for q in k:
		y += float(cfg["altos"][q])
	return y


func comecar() -> void:
	cena()
	var b := BoxMesh.new()
	b.size = Vector3(0.13, 0.0008, 0.10)
	_sil = marca(b, Color(Mira.COR_PERFEITO, 0.45), 2)
	add_child(_sil)
	_nova()


func _nova() -> void:
	_no = PratosMundo.peca(str(cfg["camadas"][_k]))
	add_child(_no)
	_cai = false
	_t = randf() * TAU
	_sil.position = centro() + Vector3(0 if _desvios.is_empty() else float(_desvios[-1]), _alto(_k) + 0.001, 0)


func apertar() -> void:
	if _cai or terminou:
		return
	_cai = true
	var base := 0.0 if _desvios.is_empty() else float(_desvios[-1])
	var erro := absf(_x - base)
	var n := "perfeito" if erro < 0.009 else ("bom" if erro < 0.024 else "torto")
	if n == "perfeito":
		_x = base
	_x = clampf(_x, base - 0.035, base + 0.035)
	_desvios.append(snappedf(_x, 0.0001))
	_notas.append(n)
	var tw := _no.create_tween()
	tw.tween_property(_no, "position", centro() + Vector3(_x, _alto(_k), 0), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Visuais.tocar("encaixe_" + n, -5.0)
		Efeitos.pulinho(_no, 0.02))
	recado(Dados.t("mira_" + n), centro() + Vector3(_x, _alto(_k) + 0.09, 0), cor_nota(n), 34)
	_k += 1
	if _k >= cfg["camadas"].size():
		_sil.visible = false
		arte()["camadas"] = _desvios.duplicate()
		nota_final(media(_notas), 1.0)
	else:
		get_tree().create_timer(0.35).timeout.connect(func():
			if is_inside_tree() and not terminou:
				_nova())


func andar(delta: float) -> void:
	if _cai or terminou:
		return
	_t += delta * (1.7 + 0.35 * _k)
	_x = sin(_t) * 0.10
	_no.position = centro() + Vector3(_x, _alto(_k) + 0.06, 0)


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	return demo_toque(centro())
