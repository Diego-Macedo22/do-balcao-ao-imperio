class_name Ceu
extends Node3D
## Céu da Marin: cúpula com degradê, sol na direção da luz do sol e nuvens fofas em alturas e
## tamanhos diferentes, derivando devagar (quando uma sai de um lado, volta do outro).

const RAIO_NUVENS := 48.0
const VENTO := Vector3(0.35, 0, 0.08)  # m/s
const QUANTAS_NUVENS := 7
const GIRO_CUPULA := PI / 2.0  # a emenda da textura fica de lado, longe da porta e da vista da rua

var _nuvens: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()


func montar(direcao_luz: Vector3) -> void:
	name = "Ceu"
	_rng.seed = 7  # o mesmo céu em todo dia (muda devagar com o vento)
	var cupula := Visuais.modelo("ambiente", "ceu", "", Vector3.ONE, {"cru": true})
	if cupula.name == "Placeholder":
		cupula.free()
		return  # sem a cúpula, fica a cor de fundo do ambiente
	_sem_luz(cupula, true)
	cupula.rotation.y = GIRO_CUPULA
	add_child(cupula)
	var sol := Visuais.modelo("ambiente", "sol", "", Vector3.ONE, {"cru": true})
	if sol.name != "Placeholder":
		_sem_luz(sol, false)
		add_child(sol)
		sol.position = -direcao_luz.normalized() * 52.0
		sol.look_at_from_position(sol.position, Vector3.ZERO)
		sol.rotate_object_local(Vector3.UP, PI)  # a frente do modelo (+Z) olha pra loja
		sol.scale = Vector3.ONE * 2.2
	for i in QUANTAS_NUVENS:
		var id := "nuvem_%d" % (i % 4 + 1)
		var n := Visuais.modelo("ambiente", id, "", Vector3.ONE, {"cru": true})
		if n.name == "Placeholder":
			n.free()
			continue
		_sem_luz(n, false)
		add_child(n)
		var ang := _rng.randf() * TAU
		var dist := _rng.randf_range(18.0, RAIO_NUVENS - 6.0)
		n.position = Vector3(cos(ang) * dist, _rng.randf_range(22.0, 32.0), sin(ang) * dist)
		n.rotation.y = _rng.randf_range(-0.4, 0.4)
		n.scale = Vector3.ONE * _rng.randf_range(3.5, 5.5)
		n.set_meta("vel", _rng.randf_range(0.7, 1.3))
		_nuvens.append(n)


func _process(delta: float) -> void:
	for n in _nuvens:
		n.position += VENTO * float(n.get_meta("vel")) * delta
		var plano := Vector2(n.position.x, n.position.z)
		if plano.length() > RAIO_NUVENS:
			# saiu pelo lado do vento: volta do outro lado
			plano = -plano.normalized() * (RAIO_NUVENS - 1.0)
			n.position.x = plano.x
			n.position.z = plano.y


## Céu, sol e nuvens não recebem luz nem fazem sombra (a cúpula é vista por dentro).
func _sem_luz(raiz: Node3D, por_dentro: bool) -> void:
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i) as BaseMaterial3D
			if mat == null:
				continue
			var novo := mat.duplicate() as BaseMaterial3D
			novo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			if mat.emission_enabled and mat.emission_texture != null:
				# a cúpula da Marin guarda o degradê na emissão (albedo preto): sem luz, vira a cor
				novo.albedo_texture = mat.emission_texture
				novo.albedo_color = Color.WHITE
			if por_dentro:
				novo.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.set_surface_override_material(i, novo)
