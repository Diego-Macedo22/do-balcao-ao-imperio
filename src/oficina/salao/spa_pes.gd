class_name SpaPes
extends Node3D
## O escalda-pés antes da pedicure: encher a bacia misturando quente e fria, pôr os sais, mergulhar os pés, ligar a hidromassagem,
## tirar no ponto e enxugar. O molho amolece a pele (a lixa rende muito mais) e vira nota; água pelando faz o freguês pular.
## Vive dentro do PalcoUnhas: a bacia fica na mesa dele, os botões na barra dele.

signal acabou

const FERRAMENTAS := ["quente", "fria", "sais", "pes", "hidro", "toalha"]
const QUENTE := 56.0
const FRIA := 18.0
const BOA := [35.5, 39.5]
const PELANDO := 41.5
const VAZAO := 0.24  # bacia por segundo
const CHEIA := 0.80
const MACIO := 0.80  # molho que já basta
const ENRUGA := 1.45
const ESSENCIAS := {"lavanda": "#B79BD6", "menta": "#8FD0AE", "camomila": "#F2CF6B"}
const CENTRO := Vector3(0, 0, 0.065)
const FORA := Vector3(0, 0.27, 0.50)  # onde os pés esperam
const DENTRO := Vector3(0, 0.032, 0.0)

var palco: Control  # o PalcoUnhas
var nivel := 0.0
var temp := 24.0
var hidro := false
var essencia := ""
var sal := 0.0  # quanto do sal já caiu
var molho := 0.0
var agua_no_pe := 0.0  # gotas pra enxugar (0 a 1)
var dentro := false
var ferramenta := "quente"
var gota_t := 0.0
var tempo := 0.0
var _mergulho := 0.0
var _mao_dele: MaoViva
var _agua: MeshInstance3D
var _mat: ShaderMaterial
var _jorro: MeshInstance3D
var _vapor: CPUParticles3D
var _bolhas: Array[CPUParticles3D] = []
var _petalas: MultiMeshInstance3D
var _visor: Label3D
var _mat_hidro: StandardMaterial3D
var _gotas: MultiMeshInstance3D
var _pingos: Array = []  # {p, n, q}
var _potes := {}
var _barra: HBoxContainer
var _ops: HBoxContainer
var _bts := {}
var _bt_fim: Button
var _medidor: Control
var _segura := ""
var _queimou := false
var _reclamou_frio := false
var _enrugou := false
var _tw: Tween
var _som_t := 0.0
var _fechando := false


func iniciar(p_palco: Control, mao_dele: MaoViva) -> void:
	palco = p_palco
	_mao_dele = mao_dele
	name = "SpaPes"
	position = CENTRO
	var m := Visuais.modelo("oficina", "spa_bacia", "", Vector3(0.88, 0.3, 0.62), {"cru": true})
	add_child(m)
	_mat_hidro = CabineLuz._luminoso(Color("#8A8F98"), Color("#5CE0C8"))
	for mi in CabineLuz._malhas(m, "luz_hidro"):
		mi.material_override = _mat_hidro
	_visor = CabineLuz._escrito("--", 56, Color("#8CF0C8"), 0.00050)
	_visor.rotation.x = -PI / 2.0
	add_child(_visor)
	_visor.position = Vector3(0, 0.2250, -0.317)
	_agua = MeshInstance3D.new()
	_agua.mesh = _oval(0.392, 0.262)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://src/oficina/salao/agua_spa.gdshader")
	_agua.material_override = _mat
	_agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_agua)
	_jorro = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.0125
	c.bottom_radius = 0.0165
	c.height = 1.0
	c.radial_segments = 14
	_jorro.mesh = c
	_jorro.material_override = _mat
	_jorro.visible = false
	add_child(_jorro)
	_vapor = _nuvem(18, 1.5, Color(1, 1, 1, 0.13), 0.030, Vector3(0.28, 0.01, 0.17), Vector3(0, 0.10, 0))
	for p: Vector3 in [Vector3(-0.30, 0, 0.05), Vector3(0.30, 0, 0.05), Vector3(-0.12, 0, -0.19), Vector3(0.12, 0, -0.19)]:
		var b := _nuvem(22, 0.55, Color("#F4FDFF"), 0.0052, Vector3(0.045, 0.004, 0.035), Vector3(0, 0.07, 0))
		b.position = p
		b.emitting = false
		_bolhas.append(b)
	_petalas = MultiMeshInstance3D.new()
	_petalas.multimesh = MultiMesh.new()
	_petalas.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var pet := SphereMesh.new()
	pet.radius = 0.011
	pet.height = 0.005
	pet.radial_segments = 12
	pet.rings = 5
	_petalas.multimesh.mesh = pet
	_petalas.multimesh.instance_count = 16
	_petalas.visible = false
	_petalas.material_override = StandardMaterial3D.new()
	add_child(_petalas)
	var i := 0
	for e: String in ESSENCIAS:
		var pote := Forma.peca("spa_sais", Color(ESSENCIAS[e]), Color.WHITE)
		palco._mundo.add_child(pote)
		pote.scale = Vector3.ONE * 1.25
		pote.position = Vector3(0.535, -0.012, -0.10 + 0.115 * i)
		_potes[e] = pote
		i += 1
	_mao_dele.position = FORA
	_sortear_pingos()
	_montar_ui()
	_pintar_agua()
	escolher("quente")


func _nuvem(n: int, vida: float, cor: Color, r: float, caixa: Vector3, vel: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = vida
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = caixa
	p.direction = vel.normalized()
	p.initial_velocity_min = vel.length() * 0.6
	p.initial_velocity_max = vel.length()
	p.gravity = Vector3.ZERO
	p.spread = 14.0
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 10
	s.rings = 5
	p.mesh = s
	var cu := Curve.new()
	cu.add_point(Vector2(0, 0.3))
	cu.add_point(Vector2(0.4, 1.0))
	cu.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = cu
	p.material_override = Forma.material(cor, 0.1, cor.a < 1.0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	return p


static func _oval(rx: float, rz: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	const LADOS := 48
	const ANEIS := 7
	for j in ANEIS + 1:
		var r := float(j) / ANEIS
		for i in LADOS:
			var a := TAU * i / LADOS
			var c := cos(a)
			var s := sin(a)
			v.append(Vector3(signf(c) * pow(absf(c), 2.0 / 2.6) * rx * r, 0, signf(s) * pow(absf(s), 2.0 / 2.6) * rz * r))
			n.append(Vector3.UP)
			uv.append(Vector2(r, 0))
	for j in ANEIS:
		for i in LADOS:
			var a := j * LADOS + i
			var b := j * LADOS + (i + 1) % LADOS
			ix.append_array([a, a + LADOS, b + LADOS, a, b + LADOS, b])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_NORMAL] = n
	ar[Mesh.ARRAY_TEX_UV] = uv
	ar[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	return m


## Onde as gotas ficam quando o pé sai da água.
func _sortear_pingos() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var lugares := MaoViva.sortear_manchas("pes", rng, 30, 0)
	for m: Dictionary in _mao_dele.pousar(lugares):
		_pingos.append({"p": m["p"], "n": m["n"], "e": rng.randf_range(0.0024, 0.0044), "q": 0.0})
	_gotas = MultiMeshInstance3D.new()
	_gotas.multimesh = MultiMesh.new()
	_gotas.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 12
	s.rings = 6
	_gotas.multimesh.mesh = s
	_gotas.multimesh.instance_count = _pingos.size()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.96, 1.0, 0.62)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.03
	mat.metallic_specular = 0.9
	_gotas.material_override = mat
	_gotas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mao_dele.add_child(_gotas)
	_desenhar_pingos()


func _desenhar_pingos() -> void:
	var s := 0.0
	for k in _pingos.size():
		var g: Dictionary = _pingos[k]
		var n: Vector3 = g["n"]
		var x := n.cross(Vector3(0, 0, 1)).normalized()
		var e: float = float(g["e"]) * maxf(float(g["q"]), 0.0001)
		_gotas.multimesh.set_instance_transform(k, Transform3D(Basis(x * e, n * e * 0.55, x.cross(n) * e), g["p"]))
		s += float(g["q"])
	agua_no_pe = s / maxi(_pingos.size(), 1)


# --- A barra ----------------------------------------------------------------------------------------------

func _montar_ui() -> void:
	_barra = HBoxContainer.new()
	_barra.name = "FerramentasSpa"
	_barra.add_theme_constant_override("separation", 10)
	_barra.alignment = BoxContainer.ALIGNMENT_CENTER
	_barra.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_barra.offset_left = 10
	_barra.offset_right = -230
	_barra.offset_bottom = -12
	_barra.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	palco._ui.add_child(_barra)
	for f: String in FERRAMENTAS:
		var b: Button = palco._botao_icone("spa_" + f, escolher.bind(f), 92.0)
		b.name = "S_" + f
		b.tooltip_text = Dados.t("spa_f_" + f)
		_barra.add_child(b)
		_bts[f] = b
		if f in ["quente", "fria"]:  # torneira: enquanto segura, corre
			b.button_down.connect(func(): _segura = f)
			b.button_up.connect(func(): _segura = "")
	_ops = HBoxContainer.new()
	_ops.name = "OpcoesSpa"
	_ops.add_theme_constant_override("separation", 8)
	_ops.alignment = BoxContainer.ALIGNMENT_CENTER
	_ops.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_ops.offset_left = 10
	_ops.offset_right = -230
	_ops.offset_bottom = -116
	_ops.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ops.mouse_filter = Control.MOUSE_FILTER_IGNORE
	palco._ui.add_child(_ops)
	_bt_fim = Tema.botao(Dados.t("spa_bt_unhas"), fechar, Vector2(206, 84))
	_bt_fim.name = "IrPrasUnhas"
	_bt_fim.focus_mode = Control.FOCUS_NONE
	_bt_fim.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Tema.letra(_bt_fim, 21)
	Tema.pintar_botao(_bt_fim, Tema.SUCESSO)
	palco._ui.add_child(_bt_fim)
	_medidor = Control.new()
	_medidor.name = "Medidor"
	_medidor.custom_minimum_size = Vector2(66, 250)
	_medidor.size = _medidor.custom_minimum_size
	_medidor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_medidor.draw.connect(_desenhar_medidor)
	palco._ui.add_child(_medidor)


## O termômetro: azul embaixo, verde no ponto, vermelho em cima.
func _desenhar_medidor() -> void:
	var t := _medidor.size
	var r := Rect2(22, 10, 22, t.y - 60)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color("#FFF8EC")
	fundo.set_corner_radius_all(16)
	fundo.border_color = Color(Tema.TEXTO, 0.35)
	fundo.set_border_width_all(3)
	_medidor.draw_style_box(fundo, Rect2(4, 0, t.x - 8, t.y))
	var y := func(g: float) -> float: return lerpf(r.end.y, r.position.y, clampf(inverse_lerp(18.0, 52.0, g), 0.0, 1.0))
	_medidor.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, r.size.y), Color("#E9DFD0"))
	_medidor.draw_rect(Rect2(r.position.x, y.call(52.0), r.size.x, y.call(PELANDO) - y.call(52.0)), Color("#E8897C"))
	_medidor.draw_rect(Rect2(r.position.x, y.call(BOA[1]), r.size.x, y.call(BOA[0]) - y.call(BOA[1])), Color("#8CCB8F"))
	_medidor.draw_rect(Rect2(r.position.x, y.call(32.0), r.size.x, r.end.y - y.call(32.0)), Color("#9CC4E4"))
	if nivel > 0.02:
		var yy: float = y.call(temp)
		_medidor.draw_colored_polygon(PackedVector2Array([Vector2(r.end.x + 3, yy), Vector2(r.end.x + 17, yy - 9), Vector2(r.end.x + 17, yy + 9)]), Tema.TEXTO)
		_medidor.draw_rect(Rect2(r.position.x - 3, yy - 2, r.size.x + 6, 4), Tema.TEXTO)
	var f := Tema.fonte(true)
	_medidor.draw_string(f, Vector2(4, t.y - 18), "%d°" % roundi(temp) if nivel > 0.02 else "--", HORIZONTAL_ALIGNMENT_CENTER, t.x - 8, 24, Tema.TEXTO)


func arrumar(a: Vector2, area: Rect2) -> void:
	if _fechando:
		return
	_bt_fim.position = a - _bt_fim.size - Vector2(14, 12)
	_medidor.position = Vector2(area.position.x + 14.0, area.position.y + 10.0)


func escolher(f: String) -> void:
	if _fechando:
		return
	match f:
		"pes":
			mergulhar(not dentro)
			return
		"hidro":
			if nivel < 0.4:
				palco.dizer(Dados.t("spa_sem_agua"))
				return
			hidro = not hidro
			Visuais.tocar("bip_caixa", -10.0, 1.4)
			_mat_hidro.emission_energy_multiplier = 1.8 if hidro else 0.0
			return
	ferramenta = f
	if f in ["quente", "fria"]:
		Visuais.tocar("pop_ui", -12.0)
	_mostrar_ops()
	_trocar_mao()


func _mostrar_ops() -> void:
	Forma.remover_filhos(_ops)
	if ferramenta != "sais":
		return
	for e: String in ESSENCIAS:
		var b := Tema.botao(Dados.t("spa_sal_" + e), pegar_sal.bind(e), Vector2(0, 58))
		b.name = "Sal_" + e
		b.focus_mode = Control.FOCUS_NONE
		Tema.letra(b, 19)
		Tema.pintar_botao(b, Color(ESSENCIAS[e]))
		_ops.add_child(b)


func pegar_sal(e: String) -> void:
	if sal > 0.05 and e != essencia:
		palco.dizer(Dados.t("spa_ja_tem_sal"))
		return
	essencia = e
	Visuais.tocar("pegar", -8.0)
	_trocar_mao()


func _trocar_mao() -> void:
	Forma.remover_filhos(palco._mao)
	match ferramenta:
		"sais":
			if essencia != "" and sal < 1.0:
				var c := Forma.peca("spa_colher", Color(ESSENCIAS[essencia]), Color.WHITE)
				c.scale = Vector3.ONE * 1.6
				palco._mao.add_child(c)
		"toalha":
			var t := Visuais.modelo("oficina", "spa_toalha", "", Vector3(0.17, 0.03, 0.12), {"cru": true})
			palco._mao.add_child(t)


## Entra ou sai da água.
func mergulhar(entra: bool) -> void:
	if entra and nivel < 0.5:
		palco.dizer(Dados.t("spa_sem_agua"))
		Visuais.tocar("encaixe_torto", -8.0)
		return
	dentro = entra
	if _tw != null:
		_tw.kill()
	_tw = create_tween()
	var meio := (_mao_dele.position + (DENTRO if entra else FORA)) * 0.5 + Vector3(0, 0.16, 0)
	var de := _mao_dele.position
	var ate := DENTRO if entra else FORA
	_tw.tween_method(func(t: float): _mao_dele.position = de.lerp(meio, t).lerp(meio.lerp(ate, t), t), 0.0, 1.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw.parallel().tween_callback(_respingar.bind(entra)).set_delay(0.62 if entra else 0.18)


func _respingar(entra: bool) -> void:
	Visuais.tocar("agua_pia", -6.0, 0.8 if entra else 1.1)
	if nivel > 0.3:
		for lado in [-1.0, 1.0]:
			var p := Efeitos.rajada(palco._mundo, global_position + Vector3(lado * 0.17, _alto() + 0.01, -0.02), Color("#DDF6FF"), 18, 0.008, 0.45, -1.4, 0.6)
			if p != null:
				p.spread = 50.0
	if not entra and molho > 0.05:
		for g: Dictionary in _pingos:
			g["q"] = 1.0
		_desenhar_pingos()
	if entra:
		if temp > PELANDO:
			_queimou = true
			palco.pedido["sustos"] = int(palco.pedido["sustos"]) + 1
			palco.dizer(Dados.t("spa_pelando"), 3.0, "bravo")
			mergulhar.call_deferred(false)
		elif temp < 32.0:
			_reclamou_frio = true
			palco.dizer(Dados.t("spa_gelada"), 2.6, "medio")
		else:
			palco.dizer(Dados.t("spa_que_delicia"), 2.6, "feliz")


func _alto() -> float:  # a altura da água agora
	return lerpf(0.022, 0.158, nivel)


# --- Quadro a quadro ------------------------------------------------------------------------------------------

func andar(delta: float, ponta: Vector2, apertado: bool, andou: float) -> void:
	tempo += delta
	if _fechando:
		_jorro.visible = false
		_pintar_agua()
		return
	_som_t -= delta
	var abre := _segura if _segura != "" else (ferramenta if apertado and ferramenta in ["quente", "fria"] else "")
	_jorro.visible = abre != "" and not _fechando
	if _jorro.visible:
		var v := VAZAO * delta
		temp = (nivel * temp + v * (QUENTE if abre == "quente" else FRIA)) / maxf(nivel + v, 0.001)
		nivel = minf(nivel + v, 1.0)
		var h := 0.318 - _alto()
		_jorro.scale = Vector3(1, h, 1)
		_jorro.position = Vector3(-0.1265, _alto() + h / 2.0, -0.178)
		if _som_t <= 0.0:
			_som_t = 0.42
			Visuais.tocar("agua_pia", -9.0, 1.15 if abre == "fria" else 0.95)
		if dentro and temp > PELANDO and not _tw.is_running():
			_respingar(true)
	elif nivel > 0.0:  # esfria devagarinho
		temp = move_toward(temp, 25.0, delta * 0.045)
	if dentro and not _tw.is_running():
		_de_molho(delta)
	if apertado and ferramenta == "sais" and essencia != "" and sal < 1.0 and _sobre_a_agua(ponta):
		if nivel < 0.3:
			palco.dizer(Dados.t("spa_sem_agua"))
		else:
			var antes := sal
			sal = minf(sal + andou * 0.0016 + delta * 0.10, 1.0)
			if _som_t <= 0.0:
				_som_t = 0.30
				Visuais.tocar("sal_polvilha", -6.0)
				Efeitos.rajada(palco._mundo, palco._mao.global_position, Color(ESSENCIAS[essencia]), 8, 0.005, 0.10, -1.2, 0.5)
			if sal >= 1.0 and antes < 1.0:
				Visuais.tocar("brilho", -6.0)
				_trocar_mao()
	if apertado and ferramenta == "toalha" and agua_no_pe > 0.0 and not dentro:
		_enxugar(ponta, andou, delta)
	if hidro and nivel > 0.4 and _som_t <= 0.0:
		_som_t = 0.50
		Visuais.tocar("agua_pia", -15.0, 0.55)
	_pintar_agua()
	_medidor.queue_redraw()


func _de_molho(delta: float) -> void:
	var antes := molho
	var calor := 1.0 if temp >= BOA[0] and temp <= BOA[1] else (0.72 if temp > 33.0 else 0.45)
	molho += delta * 0.085 * calor * (1.9 if hidro else 1.0) * (1.0 + 0.2 * sal)
	if antes < MACIO and molho >= MACIO:
		Visuais.tocar("estrela_charme", -6.0)
		palco.dizer(Dados.t("spa_macio"), 3.0, "feliz")
	if molho > ENRUGA and not _enrugou:
		_enrugou = true
		palco.dizer(Dados.t("spa_enrugou"), 3.0, "medio")


func _enxugar(ponta: Vector2, andou: float, delta: float) -> void:
	var mudou := false
	for g: Dictionary in _pingos:
		if float(g["q"]) > 0.0 and palco.na_tela(_mao_dele.global_transform * (g["p"] as Vector3)).distance_to(ponta) < 92.0:
			g["q"] = maxf(float(g["q"]) - minf(andou * 0.010, 0.25) - delta * 0.8, 0.0)
			mudou = true
	if mudou:
		_desenhar_pingos()
		if _som_t <= 0.0:
			_som_t = 0.32
			Visuais.tocar("esfregar", -12.0, 0.8)
		if agua_no_pe < 0.06:
			for g: Dictionary in _pingos:
				g["q"] = 0.0
			_desenhar_pingos()
			Visuais.tocar("brilho", -6.0)


func _sobre_a_agua(p: Vector2) -> bool:
	var a: Vector2 = palco.na_tela(global_position + Vector3(0, _alto(), 0))
	var b: Vector2 = palco.na_tela(global_position + Vector3(0.36, _alto(), 0))
	return p.distance_to(a) < a.distance_to(b)


func _pintar_agua() -> void:
	_agua.visible = nivel > 0.01
	_agua.position.y = _alto()
	var e := lerpf(0.84, 1.0, nivel)
	_agua.scale = Vector3(e, 1, e)
	_mat.set_shader_parameter("tempo", tempo)
	_mat.set_shader_parameter("agita", 1.0 if hidro and nivel > 0.4 else (0.35 if _jorro.visible else 0.0))
	_mat.set_shader_parameter("dissolvido", sal)
	if essencia != "":
		_mat.set_shader_parameter("sal", Color(ESSENCIAS[essencia]))
	_vapor.emitting = nivel > 0.25 and temp > 34.0
	_vapor.position.y = _alto() + 0.03
	for b in _bolhas:
		b.emitting = hidro and nivel > 0.4
		b.position.y = _alto() - 0.015
	_petalas.visible = sal > 0.5
	if _petalas.visible:
		(_petalas.material_override as StandardMaterial3D).albedo_color = Color(ESSENCIAS[essencia]).lightened(0.25)
		for k in 16:
			var g := k * 2.4 + tempo * (0.25 if hidro else 0.07)
			var r := 0.45 + 0.50 * fposmod(k * 0.618, 1.0)
			_petalas.multimesh.set_instance_transform(k, Transform3D(Basis(Vector3.UP, g * 2.0 + k), Vector3(cos(g) * 0.36 * r, _alto() + 0.004 + 0.003 * sin(tempo * 3.0 + k), sin(g) * 0.235 * r)))
	_visor.text = "%d°" % roundi(temp) if nivel > 0.02 else "--"
	_visor.modulate = Color("#8CF0C8") if temp >= BOA[0] and temp <= BOA[1] else (Color("#FF9C8A") if temp > BOA[1] else Color("#9CD0FF"))


## A colher e a toalha na mão de quem joga. Devolve se tem o que mostrar.
func segurar(mao: Node3D, p: Vector3, x: Vector3, y: Vector3, z: Vector3, apertado: bool) -> bool:
	if mao.get_child_count() == 0:
		return false
	var treme := sin(tempo * 24.0) if apertado and not Acesso.calma else 0.0
	if ferramenta == "sais":
		mao.global_transform = Transform3D(Basis(x, z, -y).rotated(z, 0.9 + treme * 0.12), p + Vector3(0, 0.09, 0) - (x * 0.05))
	else:
		mao.global_transform = Transform3D(Basis(x, z, -y).rotated(z, treme * 0.10), p + z * 0.015)
	return true


# --- O fim -----------------------------------------------------------------------------------------------------

func nota() -> float:
	var s := 0.40 * smoothstep(0.15, MACIO, molho) * (0.72 if _enrugou else 1.0)
	s += 0.30 * (1.0 if not _queimou and not _reclamou_frio else 0.35) * float(molho > 0.05)
	var quer := str(palco.pedido["spa"]["essencia"])
	var do_sal := 1.0 if quer == "" or essencia == quer else 0.5
	s += 0.30 * (do_sal * smoothstep(0.1, 0.8, sal) if quer != "" else 1.0)
	return clampf(s * (1.0 - 0.35 * agua_no_pe), 0.0, 1.0)


## Os pés vão pra toalha e a bacia sai da mesa.
func fechar() -> void:
	if _fechando:
		return
	if dentro:
		mergulhar(false)
		return
	_fechando = true
	_segura = ""
	hidro = false
	var spa: Dictionary = palco.pedido["spa"]
	spa["nota"] = nota()
	spa["maciez"] = clampf(molho / MACIO, 0.0, 1.0)
	spa["feito"] = true
	for c: Control in [_barra, _ops, _bt_fim, _medidor]:
		c.queue_free()
	Forma.remover_filhos(palco._mao)
	Visuais.tocar("whoosh", -8.0, 0.8)
	_pintar_agua()
	var tw := create_tween()
	tw.tween_property(self, "position", CENTRO + Vector3(0, 0, -1.7), 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_mao_dele, "position", Vector3.ZERO, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT).set_delay(0.25)
	tw.tween_callback(func():
		for e in _potes:
			_potes[e].queue_free()
		if is_instance_valid(_gotas):
			_gotas.visible = agua_no_pe > 0.06
		acabou.emit()
		queue_free())


## O que falta fazer na bacia: {passo, botao?}. Dele saem a dica, a mãozinha e o robô.
func proximo() -> Dictionary:
	if _fechando:
		return {"passo": ""}
	var quer := str(palco.pedido["spa"]["essencia"])
	if molho < MACIO:
		if not dentro or temp > PELANDO or temp < 33.0:
			if nivel < CHEIA or temp < BOA[0] or temp > BOA[1]:
				return {"passo": "agua", "botao": "fria" if temp > 37.5 and nivel > 0.02 else "quente"}
		if quer != "" and sal < 0.95:
			return {"passo": "sais", "botao": "sais", "sal": quer if sal <= 0.05 else essencia}
		if not dentro:
			return {"passo": "pes", "botao": "pes"}
		if not hidro:
			return {"passo": "hidro", "botao": "hidro"}
		return {"passo": "espera"}
	if dentro:
		return {"passo": "tirar", "botao": "pes"}
	if agua_no_pe > 0.05:
		return {"passo": "toalha", "botao": "toalha"}
	return {"passo": "fim", "botao": "_fim"}


## Ajuda: contorno branco no botão certo e a mãozinha. `guia`: a figura da mão (ou null).
func guiar(acesa: bool, pulsa: float, guia: TextureRect) -> void:
	if _fechando:
		if guia != null:
			guia.visible = false
		return
	var f := proximo() if acesa else {"passo": ""}
	for k: String in _bts:
		PalcoCabelo.contornar(_bts[k], f.get("botao", "") == k and (k != ferramenta or k in ["quente", "fria"]), pulsa, k == ferramenta or (k == "hidro" and hidro))
	PalcoCabelo.contornar(_bt_fim, f.get("botao", "") == "_fim", pulsa, false)
	for b: Control in _ops.get_children():
		PalcoCabelo.contornar(b, f.get("passo", "") == "sais" and b.name == "Sal_" + str(f["sal"]) and essencia != f["sal"], pulsa, b.name == "Sal_" + essencia)
	if guia == null or not guia.visible:
		return
	var alvo: Control = null
	match str(f["passo"]):
		"sais":
			if ferramenta != "sais":
				alvo = _bts["sais"]
			elif essencia != f["sal"]:
				alvo = _ops.get_node("Sal_" + str(f["sal"]))
		"toalha":
			if ferramenta != "toalha":
				alvo = _bts["toalha"]
		"espera", "":
			guia.visible = false
			return
		"fim": alvo = _bt_fim
		_: alvo = _bts[f["botao"]]
	if alvo != null:
		palco._apontar(alvo, pulsa)
	else:
		guia.position = ponto(str(f["passo"]), sin(tempo * 2.6)) - Vector2(34, 8)


## Por onde passar a ferramenta (v de -1 a 1).
func ponto(passo: String, v: float) -> Vector2:
	if passo == "toalha":
		# em volta da primeira gota que sobrou: a média dos dois pés cairia no vão entre eles
		var daqui := Vector2.INF
		var s := Vector2.ZERO
		var n := 0
		for g: Dictionary in _pingos:
			if float(g["q"]) <= 0.0:
				continue
			var q: Vector2 = palco.na_tela(_mao_dele.global_transform * (g["p"] as Vector3))
			if daqui == Vector2.INF:
				daqui = q
			if q.distance_to(daqui) < 80.0:
				s += q
				n += 1
		return s / maxi(n, 1) + Vector2(60.0 * v, 0)
	return palco.na_tela(global_position + Vector3(0.16 * v, _alto(), 0.02))


## A dica escrita do passo de agora.
func dica() -> String:
	var f := proximo()
	var p := str(f["passo"])
	return Dados.t("spa_passo_" + p, {"sal": Dados.t("spa_sal_" + str(f.get("sal", "lavanda")))}) if p != "" else ""
