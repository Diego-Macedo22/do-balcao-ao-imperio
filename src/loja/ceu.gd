class_name Ceu
extends Node3D
## Céu da Marin: cúpula com degradê, sol na direção da luz do sol e nuvens fofas em alturas e
## tamanhos diferentes, derivando devagar (quando uma sai de um lado, volta do outro).
## O sol marca a hora: nasce no leste (+X) às 6h, passa alto (puxado pro lado da rua, +Z) ao meio-dia e
## se põe no oeste às 18h. Ele move a luz do sol (direção, cor e força), a luz ambiente e o tom do céu.

const RAIO_NUVENS := 48.0
const VENTO := Vector3(0.35, 0, 0.08)  # m/s
const QUANTAS_NUVENS := 0  # decisão do Diego: só as nuvens pintadas na cúpula (sem as nuvens 3D de bolas)
const GIRO_CUPULA := 0.0  # céu antigo da Marin (espelhado): os eixos de simetria ficam nas laterais, longe da fachada

const NASCE := 6.0
const POE := 18.0
const CUPULA_RAIO := 60.0  # a cúpula da Marin é achatada: 60 m de raio, 33 m de altura
const CUPULA_ALTURA := 33.0
const TAMANHO_SOL := 0.075  # escala do sol por metro de distância (mesmo tamanho na tela)
const COR_MEIO_DIA := Color("#FFE9C9")
const COR_BAIXO := Color("#FF9E5E")  # nascer/pôr do sol
const CEU_CREPUSCULO := Color("#6E5A8C")  # depois que o sol se põe

var _nuvens: Array[Node3D] = []
var _luz: DirectionalLight3D
var _ambiente: Environment
var _sol: Node3D
var _cupula: Node3D
var _materiais_ceu: Array[BaseMaterial3D] = []
var _forca_luz := 0.34
var _forca_ambiente := 0.38
var hora := 12.0
var _rng := RandomNumberGenerator.new()


func montar(luz: DirectionalLight3D, ambiente: Environment) -> void:
	name = "Ceu"
	_luz = luz
	_ambiente = ambiente
	_forca_luz = luz.light_energy
	_forca_ambiente = ambiente.ambient_light_energy
	Graficos.mudou.connect(_on_graficos)
	_rng.seed = 7  # o mesmo céu em todo dia (muda devagar com o vento)
	var cupula := Visuais.modelo("ambiente", "ceu", "", Vector3.ONE, {"cru": true})
	if cupula.name == "Placeholder":
		cupula.free()
		cupula = null  # sem a cúpula, fica a cor de fundo do ambiente
	else:
		_sem_luz(cupula, true)
		cupula.rotation.y = GIRO_CUPULA
		add_child(cupula)
		_cupula = cupula
		for mi in cupula.find_children("*", "MeshInstance3D", true, false):
			for i in (mi as MeshInstance3D).mesh.get_surface_count():
				var m := (mi as MeshInstance3D).get_surface_override_material(i) as BaseMaterial3D
				if m != null:
					_materiais_ceu.append(m)
	var sol := Visuais.modelo("ambiente", "sol", "", Vector3.ONE, {"cru": true})
	if sol.name != "Placeholder":
		_sem_luz(sol, false)
		add_child(sol)
		_sol = sol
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


## Onde está o sol (vetor unitário, da loja pro sol) a uma hora do dia. Abaixo do horizonte à noite.
static func direcao_sol(h: float) -> Vector3:
	var a := (h - NASCE) / (POE - NASCE) * PI  # 0 nascendo, PI se pondo
	return Vector3(cos(a), sin(a) * 0.9, 0.42).normalized()


## Altura do sol de 0 (horizonte ou abaixo) a 1 (alto, meio-dia).
static func altura_sol(h: float) -> float:
	return clampf(direcao_sol(h).y / direcao_sol((NASCE + POE) / 2.0).y, 0.0, 1.0)


func _on_graficos(_q: String) -> void:
	definir_hora(hora)


func definir_hora(h: float) -> void:
	hora = h
	var dir := direcao_sol(h)
	var alto := altura_sol(h)
	# luz: vem do sol (nunca de baixo do chão: no crepúsculo fica rasante e fraca)
	var dir_luz := dir
	dir_luz.y = maxf(dir_luz.y, 0.12)
	if _luz != null:
		_luz.look_at_from_position(Vector3.ZERO, -dir_luz.normalized(), Vector3.UP)
		var dia := smoothstep(0.0, 0.35, alto)  # sobe rápido de manhã, cai no fim da tarde
		_luz.light_energy = _forca_luz * lerpf(0.25, 1.0, dia)
		_luz.light_color = COR_BAIXO.lerp(COR_MEIO_DIA, smoothstep(0.1, 0.85, alto))
	if _ambiente != null:
		_ambiente.ambient_light_energy = _forca_ambiente * Graficos.fator_ambiente() * lerpf(0.7, 1.0, smoothstep(0.0, 0.4, alto))
	# o sol no céu (encostado no horizonte depois de se pôr, e some no crepúsculo)
	if _sol != null:
		var visivel := dir
		visivel.y = maxf(visivel.y, 0.03)
		visivel = visivel.normalized()
		# por dentro da cúpula achatada, com folga (senão some atrás do céu)
		var r := 0.85 / sqrt(pow(Vector2(visivel.x, visivel.z).length() / CUPULA_RAIO, 2) + pow(visivel.y / CUPULA_ALTURA, 2))
		_sol.position = visivel * r
		_sol.scale = Vector3.ONE * r * TAMANHO_SOL
		_sol.look_at(Vector3.ZERO, Vector3.UP)
		_sol.rotate_object_local(Vector3.UP, PI)  # a frente do modelo (+Z) olha pra loja
		_sol.visible = dir.y > -0.08
	# céu: mais quente com o sol baixo, arroxeado no crepúsculo
	var tom := Color.WHITE.lerp(Color("#FFC49A"), 1.0 - smoothstep(0.1, 0.75, alto))
	if dir.y < 0.0:
		tom = tom.lerp(CEU_CREPUSCULO, clampf(-dir.y / 0.25, 0.0, 1.0))
	for m in _materiais_ceu:
		m.albedo_color = tom
	# as nuvens pegam a cor do céu (dourada de manhã/tarde, arroxeada no crepúsculo)
	for n in _nuvens:
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			for i in (mi as MeshInstance3D).mesh.get_surface_count():
				var m := (mi as MeshInstance3D).get_surface_override_material(i) as BaseMaterial3D
				if m != null:
					m.albedo_color = Color(tom, m.albedo_color.a)


## Com a cidade em volta, a cúpula cresce (senão vira uma bolha no meio dos prédios) e anda com a câmera.
func aumentar(fator: float) -> void:
	scale = Vector3.ONE * fator


func _process(delta: float) -> void:
	if scale.x > 1.0:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			global_position = Vector3(cam.global_position.x, 0, cam.global_position.z)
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
