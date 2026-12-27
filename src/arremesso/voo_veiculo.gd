class_name VooVeiculo
extends Node3D
## Um veículo que levou uma vassourada: sobe girando, vira estrelinha no céu e, se for de alguém, volta de paraquedas pra mesma
## vaga. Só o visual voa; o veículo de verdade nunca sai do lugar, então entrega, rota e estacionamento continuam certos.

var _no: Node3D  # o que voa (visual)
var _dono: Node3D  # quem ganha a meta "voando"
var _base := Transform3D()
var _pronto: Callable
var _dir := Vector3.FORWARD
var _longe := 18.0
var _alto := 10.0
var _giro := 6.0
var _volta := 5.0
var _t := 0.0
var _fase := "sobe"
var _pano: Node3D
var _some := false

const SOBE := 1.5


## Vai e volta de paraquedas pro mesmo lugar.
static func e_volta(loja: Node, dono: Node3D, visual: Node3D, dir: Vector3, cfg: Dictionary, pronto: Callable) -> VooVeiculo:
	var v := _novo(loja, visual, dir, cfg)
	v._dono = dono
	v._pronto = pronto
	v._volta = float(cfg.get("volta", 5.0))
	dono.set_meta("voando", true)
	return v


## Vai embora de vez (o caminhão da entrega, que já ia sair da rua): some no céu.
static func embora(loja: Node, no: Node3D, dir: Vector3, cfg: Dictionary) -> VooVeiculo:
	var v := _novo(loja, no, dir, cfg)
	v._dono = no
	v._some = true
	return v


static func _novo(loja: Node, visual: Node3D, dir: Vector3, cfg: Dictionary) -> VooVeiculo:
	var v := VooVeiculo.new()
	v._no = visual
	v._base = visual.transform
	v._dir = dir
	v._longe = randf_range(float(cfg["longe"][0]), float(cfg["longe"][1]))
	v._alto = randf_range(float(cfg["alto"][0]), float(cfg["alto"][1]))
	v._giro = float(cfg["giro"])
	loja.add_child(v)
	Efeitos.poeira(loja, visual.global_position)
	Visuais.tocar_em("buzina", visual.global_position, 0.0, 1.35)
	return v


func _process(delta: float) -> void:
	if not is_instance_valid(_no):
		queue_free()
		return
	_t += delta
	var pai := _no.get_parent() as Node3D
	var inv := pai.global_transform.basis.inverse() if pai != null else Basis()
	match _fase:
		"sobe":
			var f := minf(_t / SOBE, 1.0)
			var g := _dir * _longe * f + Vector3(0, _alto * (1.0 - pow(1.0 - f, 2.0)), 0)
			_no.transform = Transform3D(_base.basis * Basis.from_euler(Vector3(_t * _giro, _t * _giro * 0.4, 0) * (0.35 if Acesso.calma else 1.0)), _base.origin + inv * g)
			_no.scale = Vector3.ONE * lerpf(1.0, 0.12, pow(f, 3.0)) * _base.basis.get_scale()
			if f >= 1.0:
				Efeitos.brilho(get_parent(), _no.global_position)
				Visuais.tocar("brilho", -2.0, 1.4)
				if _some:
					_no.queue_free()
					queue_free()
					return
				_no.visible = false
				_fase = "espera"
				_t = 0.0
		"espera":
			if _t > 1.2:
				_fase = "desce"
				_t = 0.0
				_no.visible = true
				_abrir_pano()
		"desce":
			var f := minf(_t / _volta, 1.0)
			var balanco := sin(_t * 2.2) * 0.18 * (1.0 - f)
			_no.transform = Transform3D(_base.basis * Basis(Vector3.FORWARD, 0.0 if Acesso.calma else balanco), _base.origin + inv * Vector3(balanco * 2.0, 9.0 * (1.0 - f), 0))
			if is_instance_valid(_pano):
				_pano.global_position = _no.global_position + Vector3(0, 2.6, 0)
			if f >= 1.0:
				_pousar()


func _abrir_pano() -> void:
	_pano = Node3D.new()
	add_child(_pano)
	var mi := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = 1.15
	e.height = 1.15
	e.is_hemisphere = true
	e.radial_segments = 16
	e.rings = 5
	mi.mesh = e
	mi.material_override = _tecido()
	_pano.add_child(mi)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		var c := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = 0.012
		cil.bottom_radius = 0.012
		cil.height = 1.75
		cil.radial_segments = 4
		c.mesh = cil
		c.material_override = Visuais.material(Color("#F4EDDC"))
		var topo := Vector3(cos(a), 0, sin(a)) * 1.05
		var base := Vector3(cos(a), 0, sin(a)) * 0.2 + Vector3(0, -1.6, 0)
		c.position = (topo + base) / 2.0
		c.basis = Basis(Quaternion(Vector3.UP, (topo - base).normalized()))
		_pano.add_child(c)
	_pano.scale = Vector3.ONE * 0.1
	_pano.create_tween().tween_property(_pano, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static var _mat: StandardMaterial3D


## Gomos vermelhos e creme.
static func _tecido() -> StandardMaterial3D:
	if _mat == null:
		var img := Image.create(16, 1, false, Image.FORMAT_RGB8)
		for x in 16:
			img.set_pixel(x, 0, Color("#D9482B") if x % 2 == 0 else Color("#FFF3DC"))
		_mat = StandardMaterial3D.new()
		_mat.albedo_texture = ImageTexture.create_from_image(img)
		_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat.roughness = 0.9
	return _mat


func _pousar() -> void:
	_no.transform = _base
	_no.visible = true
	Efeitos.poeira(get_parent(), _no.global_position)
	Visuais.tocar_em("caixa_batendo", _no.global_position, -2.0, 0.8)
	Efeitos.pulinho(_no, 0.08)
	_fim()
	if is_instance_valid(_pano):  # o pano murcha e some
		var tw := create_tween()
		tw.tween_property(_pano, "scale", Vector3(1.3, 0.05, 1.3), 0.5)
		tw.parallel().tween_property(_pano, "position:y", _pano.position.y - 2.2, 0.5)
		tw.tween_callback(queue_free)
		_fase = "fim"
	else:
		queue_free()


func _fim() -> void:
	if is_instance_valid(_dono) and _dono.has_meta("voando"):
		_dono.remove_meta("voando")
	if _pronto.is_valid():
		_pronto.call()
		_pronto = Callable()


## Trocou de dia ou de loja no meio do voo: tudo no lugar.
func _exit_tree() -> void:
	if is_instance_valid(_no) and _fase in ["sobe", "espera", "desce"] and not _some:
		_no.transform = _base
		_no.visible = true
		_fim()
