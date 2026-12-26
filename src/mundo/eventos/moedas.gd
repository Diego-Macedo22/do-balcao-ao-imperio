extends EventoVivo
## O cofrinho pula no meio do salão, estoura e as moedas se espalham: passar por cima pega.

const RAIO := 0.8
var _porco: Node3D
var _moedas: Array[MeshInstance3D] = []
var _t := 0.0


func comecar() -> void:
	var l := pontos_do_salao(meta + 1, 1.1)
	meta = mini(meta, l.size() - 1)
	var meio := l.pop_back() as Vector3
	_porco = Visuais._instanciar("res://assets/modelos/mundo/cofrinho.glb")
	add_child(_porco)
	_porco.position = meio
	var tw := _porco.create_tween()
	for k in 3:
		tw.tween_property(_porco, "position:y", 0.5, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_porco, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_estourar.bind(l))


func _estourar(l: Array[Vector3]) -> void:
	Efeitos.moedas(mundo, _porco.position + Vector3(0, 0.6, 0))
	Visuais.tocar("comemoracao", -8.0)
	var malha := CylinderMesh.new()
	malha.top_radius = 0.17
	malha.bottom_radius = 0.17
	malha.height = 0.045
	malha.radial_segments = 20
	malha.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#FFC83D")
	mat.metallic = 0.3
	mat.roughness = 0.35
	mat.emission_enabled = true
	mat.emission = Color("#E09A00")
	mat.emission_energy_multiplier = 0.4
	malha.material = mat
	for k in meta:
		var m := MeshInstance3D.new()
		m.mesh = malha
		m.rotation = Vector3(PI / 2, randf() * TAU, 0)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		m.position = _porco.position + Vector3(0, 0.5, 0)
		var tw := m.create_tween()
		tw.tween_property(m, "position", l[k] + Vector3(0, 1.1, 0), 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(m, "position", l[k] + Vector3(0, 0.34, 0), 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_moedas.append(m)
	_porco.create_tween().tween_property(_porco, "scale", Vector3.ONE * 0.01, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)


func _process(delta: float) -> void:
	_t += delta
	var eu := loja.jogador.global_position
	for m in _moedas.duplicate():
		m.rotation.y += delta * 3.0
		if _t > 1.7 and Vector2(m.position.x - eu.x, m.position.z - eu.z).length() < RAIO:
			_moedas.erase(m)
			Efeitos.moedas(mundo, m.position)
			Visuais.tocar("dinheiro" if ResourceLoader.exists(Visuais.caminho("sfx", "dinheiro")) else "pop_ui", -4.0, 1.0 + 0.04 * n)
			m.queue_free()
			Jogo.receber(float(Missoes._meta_do_nivel(cfg["moeda"])), "premios")
			somar()
			return


func alvo() -> Variant:
	var melhor: Variant = null
	for m in _moedas:
		if melhor == null or m.position.distance_to(loja.jogador.global_position) < (melhor as Vector3).distance_to(loja.jogador.global_position):
			melhor = m.position
	return melhor
