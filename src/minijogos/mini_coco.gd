class_name MiniCoco
extends MiniMundo
## Abrir o coco gelado: a mira passeia por cima e o golpe cai onde ela está. Três golpes na marca do topo soltam a tampa;
## golpe torto só lasca a casca (e respinga água). No fim, o canudo.

const GOLPES := 3

var _coco: Node3D
var _tampa: Node3D
var _faca: Node3D
var _mira: MeshInstance3D
var _t := 0.0
var _notas: Array = []
var _batendo := false


func plano() -> float:
	return centro().y + 0.14


func largura() -> float:
	return 0.36


func vista() -> Array:
	return [centro() + Vector3(0, 0.44, 0.34), centro() + Vector3(0, 0.09, 0), 40.0]


func teclas(_v: Vector2, _d: float) -> bool:
	return true


func progresso() -> float:
	return float(_notas.size()) / GOLPES


func demo() -> Array:
	return demo_toque(centro() + Vector3(0, 0.14, 0))


func comecar() -> void:
	_coco = Node3D.new()
	_coco.position = centro()
	add_child(_coco)
	var v := PratosMundo.peca("coco_verde")
	_coco.add_child(v)
	_tampa = v.find_child("tampa", true, false) as Node3D
	var topo := anel(0.026, 0.004, Color("#FFD23F"), 4)
	topo.position = centro() + Vector3(0, 0.145, 0)
	add_child(topo)
	_mira = anel(0.013, 0.006, Color("#FFF8EE"), 6)
	add_child(_mira)
	_faca = Node3D.new()
	var f := PratosMundo.peca("loja:faca_sushi")
	f.rotation = Vector3(0, -PI / 2.0, -0.35)
	f.position = Vector3(0.05, 0.02, 0)
	_faca.add_child(f)
	_faca.position = centro() + Vector3(0.12, 0.26, 0.02)
	add_child(_faca)


func _onde() -> Vector2:
	var pressa := 1.0 + 0.28 * _notas.size()
	return Vector2(sin(_t * 1.9 * pressa) * 0.06, sin(_t * 2.7 * pressa + 0.8) * 0.045)


func apertar() -> void:
	if terminou or _batendo:
		return
	_batendo = true
	var o := _onde()
	var n := "perfeito" if o.length() < 0.017 else ("bom" if o.length() < 0.036 else "torto")
	var alto := _faca.position
	var tw := _faca.create_tween()
	tw.tween_property(_faca, "position", centro() + Vector3(o.x + 0.02, 0.15, o.y), 0.08).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Visuais.tocar("faca_corte_unico", -2.0, 0.7)
		if not Acesso.calma:
			Efeitos.rajada(self, to_global(centro() + Vector3(o.x, 0.15, o.y)), Color("#DDF2E4", 0.8), 10, 0.012, 0.35, 0.7, 0.4)
		_coco.scale = Vector3(1.04, 0.94, 1.04)
		_coco.create_tween().tween_property(_coco, "scale", Vector3.ONE, 0.15)
		_notas.append(n)
		recado(Dados.t("chef_nota_" + n), centro() + Vector3(0, 0.22, 0), cor_nota(n), 32))
	tw.tween_property(_faca, "position", alto, 0.2)
	tw.tween_callback(func():
		_batendo = false
		if _notas.size() >= GOLPES:
			_abrir())


func _abrir() -> void:
	if _tampa != null:
		var tw := _tampa.create_tween()
		tw.tween_property(_tampa, "position", _tampa.position + Vector3(0.13, -0.09, 0.03), 0.3)
		tw.parallel().tween_property(_tampa, "rotation:z", -1.2, 0.3)
	_faca.visible = false
	_mira.visible = false
	var furo := PratosChef._disco(0.024, Color("#F4FBF0"), 0.1)
	furo.position = Vector3(0, 0.134, 0)
	_coco.add_child(furo)
	var c := PratosMundo.peca("canudo_papel")
	c.position = Vector3(0.004, 0.32, 0)
	c.rotation.z = -0.25
	_coco.add_child(c)
	c.create_tween().tween_property(c, "position:y", 0.09, 0.3).set_delay(0.25)
	Visuais.tocar("pegar", -4.0, 1.3)
	nota_final(media(_notas), 1.1)


func andar(delta: float) -> void:
	if not _batendo:
		_t += delta * (0.75 if Acesso.calma else 1.0)
	var o := _onde()
	_mira.position = centro() + Vector3(o.x, 0.15, o.y)
	pintar(_mira, Mira.COR_PERFEITO if o.length() < 0.017 else (Mira.COR_BOM if o.length() < 0.036 else Color("#FFF8EE")))
