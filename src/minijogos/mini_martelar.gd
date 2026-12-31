class_name MiniMartelar
extends MiniMundo
## Caranguejo toc-toc: a argola fecha em cima da pata e o martelinho bate na hora em que ela encosta. Cedo demais só
## arranha, tarde demais esmigalha. O tempo das batidas aperta a cada pata, no ritmo do nome do prato.

const ESCALA := 1.7
const ALVOS := [Vector3(-0.052, 0.04, 0.07), Vector3(0.052, 0.04, 0.07), Vector3(-0.078, 0.028, -0.004), Vector3(0.078, 0.028, -0.004), Vector3(-0.07, 0.026, -0.04), Vector3(0.07, 0.026, -0.04)]
const ALTO := Vector3(0.075, 0.07, 0.03)  # onde o martelo espera, sem tapar a argola
const CERTO := 0.11
const PERTO := 0.24

var _feitas := 0
var _t := 0.0
var _notas: Array = []
var _bicho: Node3D
var _martelo: Node3D
var _alvo: MeshInstance3D
var _fecha: MeshInstance3D
var _batendo := false


func plano() -> float:
	return centro().y + 0.06


func largura() -> float:
	return 0.42


func vista() -> Array:
	return [centro() + Vector3(0, 0.5, 0.32), centro() + Vector3(0, 0.02, 0.04), 42.0]


func limites() -> Rect2:
	return Rect2(centro().x - 0.17, centro().z - 0.1, 0.34, 0.26)


func progresso() -> float:
	return float(_feitas) / ALVOS.size()


func demo() -> Array:
	return demo_toque(_onde(0))


## Segundos da argola: começa folgada e aperta.
func _ritmo() -> float:
	return lerpf(float(cfg.get("lento", 1.35)), float(cfg.get("rapido", 0.8)), float(_feitas) / (ALVOS.size() - 1))


func _onde(k: int) -> Vector3:
	return centro() + (ALVOS[mini(k, ALVOS.size() - 1)] as Vector3) * ESCALA


func comecar() -> void:
	_bicho = Node3D.new()
	_bicho.position = centro()
	add_child(_bicho)
	var v := PratosMundo.peca(str(cfg["modelo"]))
	v.scale = Vector3.ONE * ESCALA
	_bicho.add_child(v)
	_alvo = anel(0.02, 0.004, Color("#FFD23F"), 5)
	add_child(_alvo)
	_fecha = anel(0.02, 0.0045, Color("#FFF8EE"), 6)
	add_child(_fecha)
	_martelo = Node3D.new()
	var m := PratosMundo.peca("martelo_toc")
	m.rotation = Vector3(-1.15, 0, 0)
	m.position = Vector3(0, -0.04, 0.142)  # a cabeça cai em cima do nó
	_martelo.add_child(m)
	add_child(_martelo)
	_martelo.position = _onde(0) + ALTO


func teclas(_v: Vector2, _d: float) -> bool:
	ponta = _onde(_feitas)
	return true


func apertar() -> void:
	if terminou or _batendo:
		return
	var o := _onde(_feitas)
	if Vector2(ponta.x - o.x, ponta.z - o.z).length() > 0.075:
		return
	var falta := absf(_t - _ritmo())
	_bater("perfeito" if falta <= CERTO else ("bom" if falta <= PERTO else "torto"), _t < _ritmo())


func _bater(n: String, cedo: bool) -> void:
	_batendo = true
	var o := _onde(_feitas)
	var tw := _martelo.create_tween()
	tw.tween_property(_martelo, "position", o + Vector3(0, 0.0, 0.02), 0.05).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Visuais.tocar("faca_corte_unico", -4.0, 1.5 if n != "torto" else 0.8)
		_bicho.scale = Vector3(1.05, 0.88, 1.05)
		_bicho.create_tween().tween_property(_bicho, "scale", Vector3.ONE, 0.14)
		if not Acesso.calma:
			Efeitos.rajada(self, to_global(o), Color("#FBF1E4", 0.95), 8, 0.008, 0.25, 0.5, 0.3)
		var carne := Drinks._parte(ModelosPraia.bola(0.011 * ESCALA, 8, 4), Color("#FBF1E4") if n != "torto" else Color("#E9B79C"), o + Vector3(0, 0.012, 0))
		carne.scale = Vector3(1.3, 0.6, 0.9)
		add_child(carne)
		_notas.append(n)
		recado(Dados.t("chef_nota_" + n) if n != "torto" else texto("_cedo" if cedo else "_tarde"), o + Vector3(0, 0.1, 0), cor_nota(n), 32))
	tw.tween_property(_martelo, "position", o + ALTO, 0.1)
	tw.tween_callback(func():
		_feitas += 1
		_t = 0.0
		_batendo = false
		if _feitas >= ALVOS.size():
			_alvo.visible = false
			_fecha.visible = false
			nota_final(media(_notas)))


func andar(delta: float) -> void:
	if terminou or _batendo or _feitas >= ALVOS.size():
		return
	_t += delta * (0.75 if Acesso.calma else 1.0)
	var o := _onde(_feitas)
	_alvo.position = o + Vector3(0, 0.014, 0)
	_fecha.position = o + Vector3(0, 0.016, 0)
	var f := clampf(1.0 - _t / _ritmo(), 0.0, 1.0)
	_fecha.scale = Vector3(1.0 + 2.6 * f, 0.15, 1.0 + 2.6 * f)
	var falta := absf(_t - _ritmo())
	pintar(_fecha, Mira.COR_PERFEITO if falta <= CERTO else (Mira.COR_BOM if falta <= PERTO else Color("#FFF8EE")))
	_martelo.position = _martelo.position.lerp(o + ALTO, 1.0 - exp(-14.0 * delta))
	if _t > _ritmo() + 0.55:  # passou da hora: a batida sai sozinha, torta
		_bater("torto", false)
