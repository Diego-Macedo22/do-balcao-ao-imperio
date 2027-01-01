class_name MiniHigiene
extends MiniOficina
## Base dos passos da esterilização: o campo verde-claro em cima do tampo, os instrumentos de inox e o envelope com um deles dentro.

const INSTRUMENTOS := ["inst_alicate", "inst_espatula", "inst_tesourinha", "inst_pinca"]
const PRONTA := Color("#4A3A33")  # a seta depois do vapor
const CRUA := Color("#F3A9BC")


## Na estação dela o tampo livre fica à direita da máquina; em qualquer outra, no meio.
func centro() -> Vector3:
	return CENTRO + Vector3(0.12 if _na_estacao() else 0.0, 0, 0)


func _na_estacao() -> bool:
	return movel is BancadaServico and (movel as BancadaServico).estacao() == Higiene.ESTACAO


func vista() -> Array:
	return [centro() + Vector3(0, 0.80, 0.46), centro(), 42.0]


func limites() -> Rect2:
	return Rect2(centro().x - 0.44, -0.24, 0.88, 0.58)


func plano() -> float:
	return centro().y + 0.02


func tapete() -> void:
	var c := centro()
	add_child(Forma.caixa(Vector3(0.98, 0.003, 0.60), Color("#6FAE95"), c + Vector3(0, -0.0009, 0.02), 0.1))
	add_child(Forma.caixa(Vector3(0.955, 0.003, 0.575), Color("#9CCFB8"), c + Vector3(0, -0.0004, 0.02), 0.1))


func modelo(id: String, pos: Vector3, escala := 1.0, giro := 0.0) -> Node3D:
	var m := Visuais.modelo("oficina", id, "", Vector3(0.1, 0.05, 0.1), {"cru": true})
	m.position = pos
	m.scale = Vector3.ONE * escala
	m.rotation.y = giro
	add_child(m)
	return m


## Um envelope fechado com o instrumento k dentro. A seta nasce crua.
func envelope(k: int, pos: Vector3, escala := 1.0, giro := 0.0) -> Node3D:
	var e := modelo("hig_envelope", pos, escala, giro)
	var i := Visuais.modelo("oficina", INSTRUMENTOS[k % INSTRUMENTOS.size()], "", Vector3(0.1, 0.05, 0.1), {"cru": true})
	i.scale = Vector3.ONE * 0.70
	i.position = Vector3(0, 0.0022, -0.008)
	e.add_child(i)
	fechar_aba(e, 1.0)
	seta(e, CRUA)
	return e


## A aba dobra por cima do filme: 0 = aberta, 1 = colada.
func fechar_aba(e: Node3D, v: float) -> void:
	var aba := e.find_child("aba", true, false) as Node3D
	if aba != null:
		aba.rotation.x = -PI * 0.985 * v
		aba.position.y = lerpf(0.0012, 0.0042, v)


func seta(e: Node3D, cor: Color) -> void:
	var s := e.find_child("seta", true, false)
	if s is MeshInstance3D:
		(s as MeshInstance3D).material_override = Forma.material(cor, 0.1)


## Uma nuvenzinha de vapor saindo de p.
func vapor(p: Vector3, n := 6, forca := 1.0) -> void:
	for k in (n / 2 if Acesso.calma else n):
		var b := MeshInstance3D.new()
		b.mesh = BonecoSalao.bola_barata(1.0, 12)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1, 1, 1, 0.55)
		b.material_override = mat
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.position = p + Vector3(_rng.randf_range(-0.01, 0.01), 0, _rng.randf_range(-0.01, 0.01))
		b.scale = Vector3.ONE * 0.010
		add_child(b)
		var t := _rng.randf_range(0.5, 0.95)
		var tw := b.create_tween().set_parallel(true)
		tw.tween_property(b, "position", b.position + Vector3(_rng.randf_range(-0.05, 0.05), _rng.randf_range(0.10, 0.19), _rng.randf_range(-0.03, 0.05)) * forca, t).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector3.ONE * _rng.randf_range(0.022, 0.040) * forca, t)
		tw.tween_property(mat, "albedo_color:a", 0.0, t)
		tw.chain().tween_callback(b.queue_free)


func pular_pra(no: Node3D, p: Vector3, giro := 0.0, escala := 1.0, t := 0.32) -> void:
	var tw := no.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	tw.tween_property(no, "position:x", p.x, t)
	tw.tween_property(no, "position:z", p.z, t)
	tw.tween_property(no, "rotation:y", giro, t)
	tw.tween_property(no, "scale", Vector3.ONE * escala, t)
	var alto := maxf(no.position.y, p.y) + 0.05
	tw.tween_property(no, "position:y", alto, t * 0.5).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(no, "position:y", p.y, t * 0.4).set_ease(Tween.EASE_IN)
