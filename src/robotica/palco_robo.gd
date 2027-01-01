class_name PalcoRobo
extends Control
## A pista dos robôs na tela inteira: desenha uma ProvaRobo num mundinho próprio (SubViewport) e leva o controle do jogador até ela.
## Teclado: WASD/setas andam pra onde apontam, E/Espaço usa a ferramenta. Mouse: segura o botão e o robô vai atrás do cursor; o
## direito usa a ferramenta. Toque: o dedo em qualquer lugar vira um direcional; o botão redondo usa a ferramenta.

signal acabou(prova: ProvaRobo)

const VISTA := {"pista": 1.0, "casa": 1.0, "entrega": 1.0, "corrida": 0.66, "sumo": 0.88}  # quanto da área cabe na tela
const SEGUE := {"corrida": 0.72}
const CHAO := {"pista": "#CFE0D8", "casa": "#D9B48A", "entrega": "#B9C6D6", "corrida": "#8CBF6B", "sumo": "#2B2A3A"}
const COR_MEU := Color("#2FA7FF")
const COR_DELE := Color("#FF5A4D")
const MORTO := 24.0  # px: o dedo precisa andar isso pra contar
const CURSO := 90.0

static var aberto := false

var tela: TelaBase
var prova: ProvaRobo
var meu: Dictionary
var rival: Dictionary  # {quem, robo, astucia} ou {}
var secreto := false  # arena do clube: luz roxa e plateia no escuro
var piloto_teste := -1.0  # os testes põem o robô do jogador no piloto com esta astúcia

var _vp: SubViewport
var _quadro: TextureRect
var _mundo: Node3D
var _cam: Camera3D
var _modelos: Array[ModeloRobo] = []
var _caixas: Array = []
var _migalhas: Array = []
var _alvo: MeshInstance3D  # o anel da caixa que a garra alcança
var _setas: Array = []
var _torcida: Array = []
var _faisca: CPUParticles3D
var _poeira: CPUParticles3D
var _ui: Control
var _placar: Label
var _relogio: Label
var _tarefas: Label
var _grande: Label
var _dica: Label
var _barras: Control
var _treme := 0.0
var _dica_t := 9.0
var _dedo := -2  # quem dirige (-1 = mouse)
var _dedo_ini := Vector2.ZERO
var _dedo_p := Vector2.ZERO
var _dedo_acao := -2
var _mouse_acao := false
var _toque := false
var _motor: AudioStreamPlayer
var _saindo := false
var _conta := 4


func iniciar(p_tela: TelaBase, p_prova: String, p_meu: Dictionary, p_rival := {}, p_secreto := false, semente := 0) -> void:
	tela = p_tela
	meu = p_meu
	rival = p_rival
	secreto = p_secreto
	prova = ProvaRobo.new(p_prova, Robotica.atributos(meu), Robotica.atributos(rival["robo"]) if not rival.is_empty() else {}, semente if semente > 0 else randi() % 99999 + 1)
	name = "PalcoRobo"
	aberto = true
	add_to_group("palco_mini")
	Eventos.avisos_visiveis.emit(false)
	tela.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	grab_focus()
	_toque = Jogo.usar_toque()
	_montar_cena()
	_montar_ui()
	_topo(false)
	_motor = Som.criar_laco("moto_motor", "Motor")
	add_child(_motor)
	_camera(99.0)


func _topo(sim: bool) -> void:
	if is_instance_valid(tela) and is_instance_valid(tela.loja) and tela.loja.hud != null and tela.loja.hud.has_method("mostrar_topo"):
		tela.loja.hud.mostrar_topo(sim)


# --- A cena ---------------------------------------------------------------------------------------

func _montar_cena() -> void:
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = mini(Viewport.MSAA_4X, Graficos.msaa()) as Viewport.MSAA
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_quadro = TextureRect.new()
	_quadro.texture = _vp.get_texture()
	_quadro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_quadro)
	_quadro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mundo = Node3D.new()
	_vp.add_child(_mundo)
	_luzes()
	_cam = Camera3D.new()
	_cam.fov = 34.0
	_cam.near = 0.2
	_cam.far = 60.0
	_mundo.add_child(_cam)
	_cenario()
	for k in prova.robos.size():
		var m := ModeloRobo.criar(meu if k == 0 else rival["robo"])
		_mundo.add_child(m)
		_modelos.append(m)
		var aro := MiniJogo.anel(SimRobo.RAIO + 0.10, 0.035, COR_MEU if k == 0 else COR_DELE, 0)
		aro.position.y = 0.012
		m.add_child(aro)
	for x: Dictionary in prova.caixas:
		var c := _caixa(x)
		_mundo.add_child(c)
		_caixas.append(c)
	_alvo = MiniJogo.anel(0.26, 0.03, Color("#FFD23F"), 0)
	_alvo.visible = false
	_mundo.add_child(_alvo)
	_faisca = _particulas(Color("#FFD23F"), 18, 0.45, 0.022)
	_poeira = _particulas(Color("#F5E9D0"), 12, 0.5, 0.035)
	get_viewport().disable_3d = true  # a loja não precisa ser desenhada por baixo


func _luzes() -> void:
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-1.05, -0.5, 0)
	sol.light_color = Color("#FFF2DE") if not secreto else Color("#C9B6FF")
	sol.light_energy = 0.46 if not secreto else 0.45
	sol.shadow_enabled = bool(Graficos.perfil()["sombra"])
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 24.0
	sol.shadow_blur = 1.6
	_mundo.add_child(sol)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#BFE3EE") if not secreto else Color("#120E22")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFF1E4") if not secreto else Color("#8A7BD0")
	amb.environment.ambient_light_energy = 0.33 if not secreto else 0.55
	_mundo.add_child(amb)
	if secreto:
		for x: float in [-1.0, 1.0]:
			var l := OmniLight3D.new()
			l.position = Vector3(x * 2.6, 2.6, 0.5)
			l.light_color = Color("#FF5AC8") if x < 0.0 else Color("#4BE0FF")
			l.omni_range = 7.0
			l.light_energy = 1.1
			_mundo.add_child(l)


static func _p3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


func _chapa(t: Vector2, cor: Color, p: Vector2, y := 0.004) -> MeshInstance3D:
	var c := Forma.caixa(Vector3(t.x, 0.008, t.y), cor, _p3(p, y), 0.15)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mundo.add_child(c)
	return c


func _disco(r: float, cor: Color, p: Vector2, y := 0.006) -> MeshInstance3D:
	var c := Forma.cilindro(r, 0.008, cor, _p3(p, y), 0.2)
	(c.mesh as CylinderMesh).radial_segments = 56
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mundo.add_child(c)
	return c


func _cenario() -> void:
	var m := prova.meia()
	var modo := prova.modo
	var chao := Color(str(CHAO[modo])) if not secreto or modo == "sumo" else Color("#3A3552")
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	(piso.mesh as PlaneMesh).size = Vector2(40, 30)
	piso.material_override = Forma.material(chao.darkened(0.12 if modo != "corrida" else 0.0), 0.05)
	piso.position.y = -0.01
	_mundo.add_child(piso)
	match modo:
		"sumo":
			_disco(ProvaRobo.SUMO_RAIO + 0.30, Color("#4A4560"), Vector2.ZERO, -0.004)
			_disco(ProvaRobo.SUMO_RAIO, Color("#FFF6E0"), Vector2.ZERO, 0.0)
			_disco(ProvaRobo.SUMO_RAIO - 0.07, Color("#E2B46B") if not secreto else Color("#5A4C93"), Vector2.ZERO, 0.004)
			for x: float in [-0.55, 0.55]:
				_chapa(Vector2(0.06, 0.5), Color("#FFF6E0"), Vector2(x, 0), 0.008)
		"corrida":
			_pista()
		"entrega", "pista":
			_chapa(m * 2.0, chao, Vector2.ZERO, 0.0)
			for k in range(1, int(m.x * 2.0)):
				_chapa(Vector2(0.015, m.y * 2.0), chao.darkened(0.06), Vector2(-m.x + k, 0), 0.0045)
			for k in range(1, int(m.y * 2.0)):
				_chapa(Vector2(m.x * 2.0, 0.015), chao.darkened(0.06), Vector2(0, -m.y + k), 0.0045)
		"casa":
			for k in int(m.y * 2.0 / 0.36) + 1:  # tábuas
				var larga := minf(0.35, m.y * 2.0 - k * 0.36)
				if larga > 0.03:
					_chapa(Vector2(m.x * 2.0, larga), chao.darkened(0.05 * (k % 3)), Vector2(0, -m.y + k * 0.36 + larga / 2.0), 0.0)
			_disco(0.95, Color("#C9607F"), Vector2(-0.9, 0.25), 0.007)
			_disco(0.78, Color("#F0B8C6"), Vector2(-0.9, 0.25), 0.010)
			_disco(0.35, Color("#C9607F"), Vector2(-0.9, 0.25), 0.013)
	if modo == "pista":
		_chapa(Vector2(m.x * 2.0, 1.16), Color("#5A6472"), Vector2(0, -m.y + 0.62), 0.006)
		for k in 8:
			_chapa(Vector2(0.5, 0.05), Color("#F5F5F5"), Vector2(-m.x + 0.8 + k, -m.y + 0.62), 0.010)
		_seta_de_chao(Vector2(-0.6, 1.55), 0.0)
		_seta_de_chao(Vector2(0.6, 1.55), 0.0)
	if modo != "sumo" and modo != "corrida":
		_muros(m)
	for b in prova.bases.size():
		var cor := COR_MEU if b == 0 else COR_DELE
		var r := float(prova.bases[b]["r"])
		_disco(r, cor, prova.bases[b]["p"], 0.008)
		_disco(r - 0.08, cor.lightened(0.55), prova.bases[b]["p"], 0.011)
	for x: Rect2 in prova.moveis:
		_movel(x, prova.moveis.find(x))
	for x: Dictionary in prova.pocas:
		_disco(float(x["r"]), Color("#3B4A66"), x["p"], 0.016)
		_disco(float(x["r"]) * 0.55, Color("#7C8FB8"), (x["p"] as Vector2) + Vector2(-0.08, -0.08), 0.019)
	for x: Dictionary in prova.pinos:
		_mundo.add_child(_pino(x, modo))
	for x: Dictionary in prova.migalhas:
		var no: MeshInstance3D
		if prova.patrulha:
			no = MiniJogo.anel(0.24, 0.05, Color("#FFD23F"), 0)
			no.position = _p3(x["p"], 0.03)
		else:
			no = Forma.esfera(0.032, [Color("#7A6A58"), Color("#A08C72"), Color("#F2E3C6")][prova.migalhas.find(x) % 3], _p3(x["p"], 0.018), 0.0)
			no.scale = Vector3(1.3, 0.6, 1.0)
		_mundo.add_child(no)
		_migalhas.append(no)
	if not rival.is_empty():
		_arquibancada(m)


func _muros(m: Vector2) -> void:
	var cor := Color("#E8643C") if prova.modo != "casa" else Color("#F4EBDD")
	if secreto:
		cor = Color("#7B4BB7")
	for s: float in [-1.0, 1.0]:
		_mundo.add_child(ModeloRobo.macia(Vector3(m.x * 2.0 + 0.24, 0.16, 0.12), 0.03, cor, Vector3(0, 0.08, s * (m.y + 0.06))))
		_mundo.add_child(ModeloRobo.macia(Vector3(0.12, 0.16, m.y * 2.0 + 0.24), 0.03, cor, Vector3(s * (m.x + 0.06), 0.08, 0)))


## A fita de asfalto da corrida, com zebra nas beiras e quadriculado na largada.
func _pista() -> void:
	var r := prova.rota
	var n := r.size()
	for faixa: Array in [[ProvaRobo.PISTA_LARGA + 0.07, Color("#F5F5F5"), 0.004], [ProvaRobo.PISTA_LARGA, Color("#565D6B") if not secreto else Color("#232030"), 0.010], [0.018, Color("#FFD23F"), 0.014]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		st.set_normal(Vector3.UP)
		for k in n + 1:
			var i := k % n
			var d := (r[(i + 2) % n] - r[(i + n - 2) % n]).normalized().orthogonal()
			st.add_vertex(_p3(r[i] - d * float(faixa[0]), faixa[2]))
			st.add_vertex(_p3(r[i] + d * float(faixa[0]), faixa[2]))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var mat := (Forma.material(faixa[1], 0.15) as StandardMaterial3D).duplicate() as StandardMaterial3D
		mi.material_override = mat  # só a face de cima: por dentro da curva a fita se dobra e o avesso não pode aparecer
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mundo.add_child(mi)
	# a zebra acompanha a beira: um gomo vermelho, um branco, medidos na própria beira (por dentro da curva ela é mais curta)
	var zebra := SurfaceTool.new()
	zebra.begin(Mesh.PRIMITIVE_TRIANGLES)
	zebra.set_normal(Vector3.UP)
	for s: float in [-1.0, 1.0]:
		var andou := 0.0
		var beira := func(k: int, l: float) -> Vector2:
			var i := k % n
			return r[i] + (r[(i + 2) % n] - r[(i + n - 2) % n]).normalized().orthogonal() * s * l
		for k in n:
			var p0: Vector2 = beira.call(k, ProvaRobo.PISTA_LARGA)
			var p1: Vector2 = beira.call(k + 1, ProvaRobo.PISTA_LARGA)
			if (p1 - p0).dot(r[(k + 1) % n] - r[k]) <= 0.0 or Array(r).any(func(q: Vector2): return q.distance_to(p0) < ProvaRobo.PISTA_LARGA - 0.02):
				continue  # por dentro da curva fechada a beira se cruza
			andou += p0.distance_to(p1)
			if int(andou / 0.3) % 2 == 0:
				var q0: Vector2 = beira.call(k, ProvaRobo.PISTA_LARGA + 0.07)
				var q1: Vector2 = beira.call(k + 1, ProvaRobo.PISTA_LARGA + 0.07)
				for v: Vector2 in ([p0, p1, q0, p1, q1, q0] if s < 0.0 else [p0, q0, p1, p1, q0, q1]):  # a face de cima, dos dois lados
					zebra.add_vertex(_p3(v, 0.0085))
	var zm := MeshInstance3D.new()
	zm.mesh = zebra.commit()
	var vermelho := (Forma.material(Color("#D9382E"), 0.15) as StandardMaterial3D).duplicate() as StandardMaterial3D
	vermelho.cull_mode = BaseMaterial3D.CULL_DISABLED
	zm.material_override = vermelho
	zm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mundo.add_child(zm)
	var d0 := (r[3] - r[1]).normalized()
	for a in 2:
		for b in 8:
			var q := _chapa(Vector2(0.15, 0.15), Color("#F5F5F5") if (a + b) % 2 == 0 else Color("#22242B"), r[4] + d0 * (a * 0.15) + d0.orthogonal() * (b - 3.5) * 0.155, 0.017)
			q.rotation.y = -d0.angle()
	for x: Array in [[0.9, 1.75, 0.3], [-3.0, 0.15, 0.34], [3.0, -0.55, 0.28], [-4.6, 2.6, 0.4], [4.6, 2.5, 0.42], [4.5, -2.6, 0.36], [-0.4, -2.6, 0.3], [1.35, -0.15, 0.22]]:
		var p := Vector2(x[0], x[1])
		if prova.fora_da_pista(p):
			_mundo.add_child(Forma.cilindro(0.05, 0.3, Color("#8F6038"), _p3(p, 0.15)))
			_mundo.add_child(Forma.esfera(float(x[2]), Color("#4E8F3A") if not secreto else Color("#5B3FA0"), _p3(p, 0.3 + float(x[2]) * 0.6), 0.05))


func _seta_de_chao(p: Vector2, ang: float) -> void:
	for s: float in [-1.0, 1.0]:
		var c := _chapa(Vector2(0.24, 0.06), Color("#FFD23F"), p + Vector2(-0.07, s * 0.07).rotated(ang), 0.012)
		c.rotation.y = s * 0.75 - ang


func _pino(x: Dictionary, modo: String) -> Node3D:
	var n := Node3D.new()
	n.position = _p3(x["p"])
	var r := float(x["r"])
	if modo == "casa":  # vaso de planta
		n.add_child(Forma.cilindro(r * 0.75, 0.22, Color("#C9724A"), Vector3(0, 0.11, 0), 0.2, r))
		for k in 5:
			var f := Forma.esfera(r * 0.62, Color("#4E8F3A").lightened(0.06 * k), Vector3(cos(k * 1.26) * r * 0.5, 0.32 + 0.03 * (k % 2), sin(k * 1.26) * r * 0.5), 0.1)
			n.add_child(f)
		return n
	n.add_child(macio_cone(r))
	return n


static func macio_cone(r: float) -> Node3D:
	var n := Node3D.new()
	n.add_child(ModeloRobo.macia(Vector3(r * 2.2, 0.03, r * 2.2), 0.01, Color("#E8541E"), Vector3(0, 0.015, 0)))
	n.add_child(Forma.cilindro(r * 0.85, 0.26, Color("#FF6A2B"), Vector3(0, 0.15, 0), 0.3, r * 0.16))
	n.add_child(Forma.cilindro(r * 0.66, 0.07, Color("#FFFFFF"), Vector3(0, 0.15, 0), 0.3, r * 0.48))
	return n


func _movel(x: Rect2, k: int) -> void:
	var c := x.get_center()
	match k:
		0:  # sofá
			_mundo.add_child(ModeloRobo.macia(Vector3(x.size.x, 0.24, x.size.y), 0.06, Color("#3FA7C9"), _p3(c, 0.13)))
			_mundo.add_child(ModeloRobo.macia(Vector3(x.size.x, 0.46, 0.20), 0.08, Color("#338DAB"), _p3(Vector2(c.x, x.position.y + 0.12), 0.25)))
			for s: float in [-0.42, 0.42]:
				_mundo.add_child(ModeloRobo.macia(Vector3(0.66, 0.12, 0.46), 0.05, Color("#7CCBE2"), _p3(c + Vector2(s, 0.08), 0.28)))
		1:  # mesinha
			_mundo.add_child(ModeloRobo.macia(Vector3(x.size.x, 0.06, x.size.y), 0.025, Color("#C08A55"), _p3(c, 0.30)))
			_mundo.add_child(ModeloRobo.macia(Vector3(x.size.x * 0.8, 0.28, x.size.y * 0.8), 0.02, Color("#8F6038"), _p3(c, 0.14)))
			_mundo.add_child(Forma.cilindro(0.07, 0.10, Color("#F5F5F5"), _p3(c + Vector2(0.18, -0.1), 0.38), 0.6, 0.08))
		_:  # estante
			_mundo.add_child(ModeloRobo.macia(Vector3(x.size.x, 0.56, x.size.y), 0.02, Color("#8F6038"), _p3(c, 0.28)))
			for j in 6:
				_mundo.add_child(Forma.caixa(Vector3(0.20, 0.16, 0.10), [Color("#D9382E"), Color("#F2B33D"), Color("#2F6FD6")][j % 3], _p3(c + Vector2(0.10, -0.42 + 0.17 * j), 0.63)))


func _arquibancada(m: Vector2) -> void:
	var cores := [Color("#E8643C"), Color("#F7C548"), Color("#2F6FD6"), Color("#7B4BB7"), Color("#4C956C"), Color("#E07A9A")]
	for k in 15:
		var x := lerpf(-m.x - 0.3, m.x + 0.3, k / 14.0)
		for fila in 2:
			var n := Node3D.new()
			n.position = Vector3(x + fila * 0.16, 0.14 * fila, -m.y - 0.75 - fila * 0.45)
			var cor: Color = cores[(k * 5 + fila * 2) % 6]
			n.add_child(Forma.cilindro(0.11, 0.24, cor if not secreto else cor.darkened(0.3), Vector3(0, 0.12, 0), 0.1, 0.07))
			n.add_child(Forma.esfera(0.12, [Color("#F0C8A0"), Color("#8D5A3A"), Color("#C98F66")][(k + fila) % 3], Vector3(0, 0.33, 0), 0.1))
			if secreto:  # no clube todo mundo vai de máscara
				n.add_child(Forma.caixa(Vector3(0.20, 0.06, 0.05), Color("#22182F"), Vector3(0, 0.35, 0.10)))
			else:
				n.add_child(Forma.esfera(0.10, [Color("#3A2A1E"), Color("#1F1A18"), Color("#A8552A")][(k * 2 + fila) % 3], Vector3(0, 0.38, -0.03), 0.1))
			_mundo.add_child(n)
			_torcida.append([n, n.position.y, randf() * TAU])


func _caixa(x: Dictionary) -> Node3D:
	var n := Node3D.new()
	var l := float(x["r"]) * 1.75
	if int(x["vale"]) == 3:
		n.add_child(ModeloRobo.macia(Vector3.ONE * l, 0.03, Color("#FFC93C"), Vector3(0, l / 2.0, 0), 0.8))
		n.add_child(ModeloRobo.macia(Vector3(l * 1.04, l * 0.2, l * 1.04), 0.01, Color("#D9382E"), Vector3(0, l / 2.0, 0)))
		n.add_child(ModeloRobo.macia(Vector3(l * 0.2, l * 1.04, l * 1.04), 0.01, Color("#D9382E"), Vector3(0, l / 2.0, 0)))
	elif float(x["m"]) > 2.0:
		n.add_child(ModeloRobo.macia(Vector3(l, l * 0.85, l), 0.02, Color("#8E5A34"), Vector3(0, l * 0.43, 0)))
		for s: float in [-1.0, 1.0]:
			n.add_child(ModeloRobo.macia(Vector3(l * 1.05, l * 0.14, l * 0.14), 0.006, Color("#C98F5A"), Vector3(0, l * 0.86, s * l * 0.38)))
			n.add_child(ModeloRobo.macia(Vector3(l * 0.14, l * 0.14, l * 1.05), 0.006, Color("#C98F5A"), Vector3(s * l * 0.38, l * 0.87, 0)))
	else:
		n.add_child(ModeloRobo.macia(Vector3(l, l * 0.8, l), 0.02, Color("#D9AE78"), Vector3(0, l * 0.4, 0), 0.05))
		n.add_child(Forma.caixa(Vector3(l * 0.2, 0.006, l * 1.0), Color("#F2DFB4"), Vector3(0, l * 0.805, 0)))
	return n


func _particulas(cor: Color, quantas: int, dura: float, r: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = quantas
	p.lifetime = dura
	p.mesh = SphereMesh.new()
	(p.mesh as SphereMesh).radius = r
	(p.mesh as SphereMesh).height = r * 2.0
	(p.mesh as SphereMesh).radial_segments = 8
	(p.mesh as SphereMesh).rings = 4
	p.material_override = ModeloRobo.brilhante(MeshInstance3D.new(), cor).material_override
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0, -5.0, 0)
	_mundo.add_child(p)
	return p


# --- A tela ---------------------------------------------------------------------------------------

func _montar_ui() -> void:
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	var alto := PanelContainer.new()
	alto.add_theme_stylebox_override("panel", Tema.cartao(12.0))
	alto.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	alto.grow_horizontal = Control.GROW_DIRECTION_BOTH
	alto.position.y = 12
	alto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(alto)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	alto.add_child(v)
	_placar = Tema.rotulo("", 26, Tema.DESTAQUE)
	_placar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_placar.autowrap_mode = TextServer.AUTOWRAP_OFF
	_placar.custom_minimum_size.x = 380
	v.add_child(_placar)
	_relogio = Tema.rotulo("", 22, Tema.TEXTO)
	_relogio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_relogio)
	_barras = Control.new()
	_barras.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_barras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barras.draw.connect(_desenhar)
	_ui.add_child(_barras)
	if prova.modo == "pista":
		var c := PanelContainer.new()
		c.add_theme_stylebox_override("panel", Tema.cartao(12.0))
		c.position = Vector2(14, 130)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(c)
		_tarefas = Tema.rotulo("", 19, Tema.TEXTO)
		_tarefas.autowrap_mode = TextServer.AUTOWRAP_OFF
		c.add_child(_tarefas)
	_grande = Tema.titulo("", 92, Color("#FFF8EE"))
	_grande.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_grande.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_grande.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grande.offset_bottom = -120
	_grande.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grande.add_theme_color_override("font_outline_color", Color("#3A2418"))
	_grande.add_theme_constant_override("outline_size", 18)
	_ui.add_child(_grande)
	_dica = Tema.rotulo("", 21, Color("#FFF8EE"))
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.add_theme_color_override("font_outline_color", Color("#3A2418"))
	_dica.add_theme_constant_override("outline_size", 9)
	_dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dica.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_dica.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dica.offset_left = 230
	_dica.offset_right = -230
	_dica.offset_bottom = -14
	_ui.add_child(_dica)
	var acao := str(prova.robos[0].a["acao"])
	_dica.text = Dados.t("rob_dica_" + ("vigia" if prova.modo == "casa" and prova.patrulha else prova.modo)) + "\n" + Dados.t("rob_dica_toque" if _toque else "rob_dica_teclas") \
		+ ("  " + Dados.t("rob_dica_acao_" + acao) if _tem_acao() and not _toque else "")


func _centro_acao() -> Vector2:
	return size - Vector2(130, 140)


func _tem_acao() -> bool:
	var a := str(prova.robos[0].a["acao"])
	return a in ["empurra", "mola"] or (a == "pega" and not prova.caixas.is_empty())  # garra sem caixa não tem o que fazer


func _desenhar() -> void:
	var c := _barras
	var fonte := Tema.fonte()
	for k in prova.robos.size():
		var r := prova.robos[k]
		var x := 16.0 if k == 0 else size.x - 286.0
		var y := 14.0 if k == 0 or size.x > 1000.0 else 130.0
		if k == 1:
			x -= 92.0  # o ✕ mora no canto
		_caixa_ui(Rect2(x, y, 270, 100), Color("#FFFAF1"), COR_MEU if k == 0 else COR_DELE)
		c.draw_string(fonte, Vector2(x + 14, y + 29), str((meu if k == 0 else rival["robo"])["nome"]), HORIZONTAL_ALIGNMENT_LEFT, 242, Tema.tamanho(20), Tema.TEXTO)
		for b: Array in [["rob_bateria", r.bateria(), Color("#6FAE5E") if r.bateria() > 0.25 else Color("#D64541"), 46.0], ["rob_inteiro", 1.0 - r.dano, Color("#3FA7D6") if r.dano < 0.6 else Color("#E8643C"), 72.0]]:
			c.draw_string(fonte, Vector2(x + 14, y + float(b[3]) + 13), Dados.t(b[0]), HORIZONTAL_ALIGNMENT_LEFT, 92, 15, Tema.fraco(0.85))
			_barra(Rect2(x + 106, y + float(b[3]), 150, 16), b[1], b[2])
	if _dedo >= 0 and not prova.acabou:
		c.draw_circle(_dedo_ini, CURSO, Color(1, 1, 1, 0.16))
		c.draw_arc(_dedo_ini, CURSO, 0, TAU, 40, Color(1, 1, 1, 0.5), 3.0, true)
		c.draw_circle(_dedo_ini + (_dedo_p - _dedo_ini).limit_length(CURSO), 38.0, Color(1, 1, 1, 0.6))
	if _toque and _tem_acao():
		var r := prova.robos[0]
		var p := _centro_acao()
		var pronto := r.espera <= 0.0
		c.draw_circle(p, 72.0, Color("#E4572E") if pronto else Color("#8A7F78"))
		c.draw_arc(p, 72.0, 0, TAU, 48, Color(1, 1, 1, 0.8), 5.0, true)
		if not pronto:
			c.draw_arc(p, 62.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - r.espera / maxf(float(r.a["espera"]), 0.1)), 40, Color("#FFD23F"), 9.0, true)
		var t := Dados.t("rob_bt_" + ("solta" if not r.leva.is_empty() and prova.ao_alcance(0).is_empty() else str(r.a["acao"])))
		c.draw_string(fonte, p + Vector2(-66, 8), t, HORIZONTAL_ALIGNMENT_CENTER, 132, 22, Color.WHITE)


func _caixa_ui(r: Rect2, cor: Color, borda: Color) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(16)
	s.set_border_width_all(4)
	s.border_color = borda
	_barras.draw_style_box(s, r)


func _barra(r: Rect2, v: float, cor: Color) -> void:
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(8)
	s.bg_color = Color(0.3, 0.2, 0.15, 0.18)
	_barras.draw_style_box(s, r)
	if v > 0.01:
		var t := s.duplicate() as StyleBoxFlat
		t.bg_color = cor
		_barras.draw_style_box(t, Rect2(r.position, Vector2(maxf(r.size.x * clampf(v, 0.0, 1.0), 12.0), r.size.y)))


# --- Controle -------------------------------------------------------------------------------------

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		_toque = true
		if ev.pressed:
			if _tem_acao() and ev.position.distance_to(_centro_acao()) < 100.0:
				_dedo_acao = ev.index
			elif _dedo < 0:
				_dedo = ev.index
				_dedo_ini = ev.position
				_dedo_p = ev.position
		else:
			if ev.index == _dedo:
				_dedo = -2
			if ev.index == _dedo_acao:
				_dedo_acao = -2
		accept_event()
	elif ev is InputEventScreenDrag and ev.index == _dedo:
		_dedo_p = ev.position
		if _dedo_ini.distance_to(_dedo_p) > CURSO * 1.5:  # o centro vem atrás: virar pro outro lado não pede um arrasto enorme
			_dedo_ini = _dedo_p + (_dedo_ini - _dedo_p).limit_length(CURSO * 1.5)
		accept_event()
	elif ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			_dedo = -1 if ev.pressed else -2
			_dedo_p = ev.position
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			_mouse_acao = ev.pressed
		accept_event()
	elif ev is InputEventMouseMotion and _dedo == -1:
		_dedo_p = ev.position


func _input(ev: InputEvent) -> void:
	if is_visible_in_tree() and (ev.is_action("mover_frente") or ev.is_action("mover_tras") or ev.is_action("mover_esquerda") or ev.is_action("mover_direita") or ev.is_action("interagir_tecla") or ev.is_action("ui_accept")):
		get_viewport().set_input_as_handled()  # as setas não passeiam pelos botões


func comando() -> Dictionary:
	var d := Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
	if _dedo == -1:
		var q := _no_chao(_dedo_p) - prova.robos[0].p
		d = q.normalized() * clampf((q.length() - 0.12) * 2.2, 0.0, 1.0)
	elif _dedo >= 0:
		var q := _dedo_p - _dedo_ini
		d = q.normalized() * clampf((q.length() - MORTO) / (CURSO - MORTO), 0.0, 1.0)
	return {"dir": d, "acao": Input.is_action_pressed("interagir_tecla") or Input.is_action_pressed("ui_accept") or _mouse_acao or _dedo_acao >= 0}


func _no_chao(p: Vector2) -> Vector2:
	var q := p * Vector2(_vp.size) / size
	var de := _cam.project_ray_origin(q)
	var dir := _cam.project_ray_normal(q)
	var x := de - dir * (de.y / dir.y)
	return Vector2(x.x, x.z)


func _process(delta: float) -> void:
	if _saindo or _vp == null:
		return
	var esc := clampf(get_viewport().get_final_transform().get_scale().x, 0.5, 1.0 if Graficos.qualidade == "desempenho" else 2.0)
	var quer := Vector2i((size * esc).round().max(Vector2(64, 64)))
	if _vp.size != quer:
		_vp.size = quer
	var dt := minf(delta, 0.05)
	if not prova.acabou:
		var c := [prova.piloto(0, piloto_teste, dt) if piloto_teste >= 0.0 else comando()]
		if prova.robos.size() > 1:
			c.append(prova.piloto(1, float(rival["astucia"]), dt))
		prova.andar(dt, c)
		_contar()
		_ouvir()
		if prova.acabou:
			_terminar()
	_pintar(dt)
	_camera(dt)
	var v := prova.robos[0].v.length() / maxf(float(prova.robos[0].a["vel"]), 0.1)
	Som.levar(_motor, lerpf(-26.0, -15.0, clampf(v, 0.0, 1.0)) if not prova.acabou else Som.MUDO, delta, 60.0)
	_motor.pitch_scale = lerpf(_motor.pitch_scale, 1.5 + v * 0.9, minf(1.0, delta * 8.0))


func _contar() -> void:
	var n := ceili(prova.contagem / 0.5) if prova.contagem > 0.0 else 0
	if n != _conta:
		_conta = n
		if n > 0 and n <= 3:
			_grande.text = str(n)
			Visuais.tocar("bip_caixa", -10.0)
		elif n == 0:
			_grande.text = Dados.t("rob_ja")
			Visuais.tocar("apito_pronto", -10.0)
	if _conta == 0 and _grande.text != "":
		_grande.modulate.a -= 0.03
		if _grande.modulate.a <= 0.0:
			_grande.text = ""
	else:
		_grande.modulate.a = 1.0


func _ouvir() -> void:
	for a: Array in prova.avisos:
		var q := _p3(a[1], 0.2)
		match str(a[0]):
			"bate":
				_solta(_faisca, q)
				Visuais.tocar("pancada_oca", -8.0, randf_range(0.9, 1.25))
				if not Acesso.calma:
					_treme = 0.16
			"mola", "empurra":
				_modelos[a[2]].bater()
				Visuais.tocar("mola" if a[0] == "mola" else "whoosh", -8.0)
				_solta(_poeira, _p3(a[1], 0.05))
			"pega": Visuais.tocar("pegar", -6.0)
			"solta": Visuais.tocar("prato_colocado", -8.0)
			"po": Visuais.tocar("pop_ui", -16.0, randf_range(0.9, 1.3))
			"ponto":
				_solta(_faisca, q)
				Visuais.tocar("encaixe_bom" if int(a[2]) == 0 else "encaixe_torto", -6.0)
			"volta": Visuais.tocar("sino_bancada", -8.0)
			"caiu":
				_solta(_poeira, q)
				Visuais.tocar("torcida_curta", -6.0)
				_grande.modulate.a = 1.0
				_conta = -1
				_grande.text = "%d x %d" % [prova.pontos[0], prova.pontos[1]]
	prova.avisos.clear()


func _solta(p: CPUParticles3D, onde: Vector3) -> void:
	p.position = onde
	p.restart()


func _pintar(dt: float) -> void:
	for k in _modelos.size():
		var r := prova.robos[k]
		var m := _modelos[k]
		m.position = _p3(r.p, m.position.y)
		m.rotation.y = PI / 2.0 - r.ang
		m.andar(dt, r.v.dot(r.frente()), r.dano, r.leva.size())
		if prova.modo == "sumo" and r.p.length() > ProvaRobo.SUMO_RAIO:
			m.position.y = maxf(m.position.y - dt * 0.4, -0.05)
			m.rotation.x = 0.3
		else:
			m.position.y = 0.0
			m.rotation.x = 0.0
	for k in _caixas.size():
		var x: Dictionary = prova.caixas[k]
		var no: Node3D = _caixas[k]
		no.position = no.position.lerp(_p3(x["p"], 0.10 if int(x["com"]) >= 0 else 0.008), minf(1.0, dt * 26.0))
		if int(x["com"]) >= 0:
			no.rotation.y = _modelos[x["com"]].rotation.y
	for k in _migalhas.size():
		var no: Node3D = _migalhas[k]
		if prova.migalhas[k]["foi"] and no.visible:
			no.scale = no.scale.move_toward(Vector3.ZERO, dt * 7.0)
			no.visible = no.scale.x > 0.05
	var perto := prova.ao_alcance(0)
	_alvo.visible = not perto.is_empty()
	if _alvo.visible:
		_alvo.position = _p3(perto["p"], 0.02)
	if not Acesso.calma:
		for t: Array in _torcida:
			(t[0] as Node3D).position.y = float(t[1]) + absf(sin(Time.get_ticks_msec() * 0.005 + float(t[2]))) * (0.05 if not prova.acabou else 0.14)
	_dica_t -= dt if prova.contagem <= 0.0 else 0.0
	_dica.modulate.a = clampf(_dica_t, 0.0, 1.0)
	_placar.text = _texto_placar()
	_relogio.text = "%02d s" % ceili(maxf(prova.tempo, 0.0))
	_relogio.add_theme_color_override("font_color", Tema.ALERTA if prova.tempo < 10.0 else Tema.TEXTO)
	if _tarefas != null:
		var m := prova.marcas
		_tarefas.text = "\n".join([["reta", m["reta"] >= float(prova.robos[0].a["vel"]) * 0.88, "%.1f m/s" % m["reta"]], ["cones", m["cones"] >= 4, "%d/4" % m["cones"]], ["caixa", m["caixa"], ""], ["bateria", prova.robos[0].bateria() > 0.6, "%d%%" % roundi(prova.robos[0].bateria() * 100.0)]] \
			.map(func(x): return "%s %s  %s" % ["✔" if x[1] else "○", Dados.t("rob_tarefa_" + str(x[0])), x[2]]))
	_barras.queue_redraw()


func _texto_placar() -> String:
	match prova.modo:
		"sumo": return Dados.t("rob_placar_sumo", {"a": prova.pontos[0], "b": prova.pontos[1], "n": prova.rodada})
		"corrida":
			if prova.robos.size() > 1:
				return Dados.t("rob_placar_corrida", {"n": mini(prova.volta[0] + 1, ProvaRobo.VOLTAS), "t": ProvaRobo.VOLTAS, "p": 1 if prova.andou(0) >= prova.andou(1) else 2})
			return Dados.t("rob_placar_volta", {"n": mini(prova.volta[0] + 1, ProvaRobo.VOLTAS), "t": ProvaRobo.VOLTAS})
		"entrega": return Dados.t("rob_placar_entrega", {"a": prova.pontos[0], "b": prova.pontos[1]}) if prova.robos.size() > 1 else Dados.t("rob_placar_caixas", {"n": prova.caixas.filter(func(x): return int(x["feita"]) >= 0).size(), "t": prova.caixas.size()})
		"casa": return Dados.t("rob_placar_ronda" if prova.patrulha else "rob_placar_casa", {"n": prova.pontos[0], "t": prova.migalhas.size()})
	return Dados.t("rob_placar_pista")


func _camera(dt: float) -> void:
	var tam := size if size.x > 1.0 else Vector2(1280, 720)
	var area: Vector2 = ProvaRobo.AREA[prova.modo] * float(VISTA[prova.modo])
	var aspecto := tam.x / tam.y
	var inclina := deg_to_rad(60.0)
	var meia_v := tan(deg_to_rad(_cam.fov) / 2.0)
	var dist := maxf((area.y * sin(inclina) + 0.9) / 2.0 / meia_v, (area.x + 0.5) / 2.0 / (meia_v * aspecto)) + area.y * 0.5 * cos(inclina)
	var alvo := Vector2(0, -0.12)
	if SEGUE.has(prova.modo):
		alvo = prova.robos[0].p * float(SEGUE[prova.modo])
	_treme = maxf(_treme - dt, 0.0)
	var q := _p3(alvo) + Vector3(0, sin(inclina), cos(inclina)) * dist
	if _treme > 0.0:
		q += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _treme * 0.25
	_cam.position = _cam.position.lerp(q, minf(1.0, dt * 5.0))
	_cam.rotation = Vector3(-inclina, 0, 0)


func _terminar() -> void:
	_grande.modulate.a = 1.0
	_grande.text = Dados.t("rob_venceu" if prova.venceu else "rob_perdeu") if not rival.is_empty() else Dados.t("rob_fim_teste", {"n": prova.resultado()})
	_conta = -1
	Visuais.tocar("comemoracao" if prova.venceu else "encaixe_torto", -6.0)
	if prova.venceu and not rival.is_empty():
		Efeitos.confete_tela(self)
	var tw := create_tween()
	tw.tween_interval(1.9)
	tw.tween_callback(func(): acabou.emit(prova))


func sair() -> void:
	if _saindo:
		return
	_saindo = true
	aberto = false
	remove_from_group("palco_mini")
	if is_inside_tree():
		get_viewport().disable_3d = false
		if get_tree().get_nodes_in_group("palco_mini").is_empty():
			Eventos.avisos_visiveis.emit(true)
	_topo(true)
	queue_free()


func _exit_tree() -> void:
	sair()
