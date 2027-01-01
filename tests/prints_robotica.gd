extends "res://tests/caso.gd"
## Fotos da oficina de robôs: a tela, as provas, a arena e as coisas da rua.
## xvfb-run -a -s "-screen 0 1600x900x24" godot --fixed-fps 60 --resolution 1280x720 --rendering-method gl_compatibility \
##   res://tests/prints_robotica.tscn -- <pasta> _fotos [montar|pecas|pedidos|provas|liga|clube|convite|sucata|jogo|rua|robos ...] [toque]

var pasta := ""
var _quais: Array = []


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args())
	pasta = a.pop_front()
	a.erase("_fotos")
	_quais = a
	super()


func provas() -> Array:
	return [_fotos]


func _precisa(x: String) -> bool:
	return _quais.is_empty() or _quais.has(x)


func foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	RenderingServer.render_loop_enabled = false  # só desenha na hora da foto


func _q(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _equipe(t: TelaRobotica, ids: Array) -> void:
	for m: String in ids:
		Robotica.encaixar(t.robo, Robotica.guardar(m, 0.9))


func _fotos() -> void:
	if _quais.has("toque"):
		Jogo.controles_toque = 1
	var l := await nova_loja("tecnologia", 25) as LojaVarejo
	var b := l.colocar_peca({"id": Robotica.ESTACAO, "pos": [1.5, 0, 1.0], "giro": 0}) as BancadaServico
	await _q(20)
	l.process_mode = Node.PROCESS_MODE_DISABLED
	if _precisa("rua"):
		await _rua(l)
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	b.interagir(l.jogador)
	var t := l._tela_aberta as TelaRobotica
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	t.robo["nome"] = "Tonho"
	if _precisa("montar"):
		await _q(25)
		await foto("montar_vazio")
	_equipe(t, ["roda_grande", "motor_passo", "eng_simples", "bat_litio", "placa_dupla", "cabo_flex", "car_plastico", "cam_olhao", "braco_garra"])
	for m: String in ["motor_forte", "motor_corrida", "motor_trovao", "bat_solar", "atu_mola", "braco_ima"]:
		Robotica.guardar(m, randf_range(0.5, 1.0))
	Servicos.guardar_usado("sv_pc_usado_item", 420.0)
	for aba: String in ["montar", "pecas", "pedidos", "provas", "liga"]:
		if _precisa(aba):
			t.lugar = "motor"
			t.abrir(aba)
			await _q(70)
			await foto(aba)
	if _precisa("convite"):
		Dados.config["cidade"]["ligada"] = true
		Robotica.clube()["convite"] = true
		t.abrir("clube")
		await _q(10)
		await foto("convite")
	if _precisa("clube"):
		Robotica.achar_clube()
		Robotica.clube()["degrau"] = 2
		t.abrir("clube")
		await _q(10)
		await foto("clube")
	if _precisa("jogo"):
		for x: Array in [["pista", {}], ["casa", {}], ["entrega", Robotica.rivais("entrega")[2]], ["corrida", Robotica.rivais("corrida")[3]], ["sumo", Robotica.rivais("sumo")[2]], ["sumo", Robotica.degraus()[5]], ["corrida", Robotica.degraus()[4]]]:
			if x[0] == "casa":
				Robotica.encaixar(t.robo, Robotica.guardar("atu_aspirador", 1.0))
			elif x[0] == "entrega":
				Robotica.encaixar(t.robo, Robotica.guardar("braco_garra", 1.0))
			t._disputa = {"tipo": "teste", "prova": x[0]}
			t._jogar(x[0], x[1], (x[1] as Dictionary).has("id"))
			t.palco.piloto_teste = 0.9
			if _quais.has("toque"):
				t.palco._dedo = 0
				t.palco._dedo_ini = Vector2(220, 520)
				t.palco._dedo_p = Vector2(270, 480)
			RenderingServer.render_loop_enabled = false
			await _q(60 * 7)
			await foto("jogo_%s%s" % [x[0], "_clube" if (x[1] as Dictionary).has("id") else ""])
			if x[0] == "casa":
				RenderingServer.render_loop_enabled = false
				while t.palco != null:
					await _q(20)
				await _q(20)
				await foto("resultado")
			t._tirar_palco()
			await _q(2)
	l.fechar_tela()
	if _precisa("sucata"):
		var s := TelaSucata.new()
		s.loja = l
		s.chave = "m2"
		s.process_mode = Node.PROCESS_MODE_ALWAYS
		l.abrir_tela(s)
		s.marcar(1)
		s.marcar(3)
		await _q(60)
		await foto("sucata")
		l.fechar_tela()
	if _precisa("robos"):
		await _robos()


func _palquinho() -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	RetratoUnhas.luzes(vp, false)
	return vp


func _tira(vp: SubViewport, nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k in 4:
		await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	vp.queue_free()


func _robos() -> void:
	var vp := _palquinho()
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	(chao.mesh as PlaneMesh).size = Vector2(20, 20)
	chao.material_override = Forma.material(Color("#BFD8D2"), 0.1)
	vp.add_child(chao)
	var lista := Robotica.degraus() + Robotica.rivais("sumo") + Robotica.rivais("corrida") + Robotica.rivais("entrega")
	for k in lista.size():
		var m := ModeloRobo.criar(lista[k]["robo"])
		vp.add_child(m)
		m.position = Vector3(-2.0 + 0.8 * (k % 6), 0, -0.9 + 0.85 * (k / 6))
		m.rotation.y = 0.5
	var c := Camera3D.new()
	c.fov = 30
	vp.add_child(c)
	c.position = Vector3(0, 3.4, 5.0)
	c.look_at(Vector3(0, 0.1, 0.05))
	await _tira(vp, "robos")


func _rua(l: Loja) -> void:
	var vp := _palquinho()
	vp.add_child(Sucatas.monte(1))
	var p := Sucatas.porta()
	p.position.x = 1.6
	vp.add_child(p)
	var e := Visuais.modelo("loja", Robotica.ESTACAO, "tecnologia", Vector3(1.9, 1.5, 0.85), {})
	e.position = Vector3(-1.9, 0, 0)
	vp.add_child(e)
	var r := Forma.peca("robo_brinquedo", Color("#E8643C"), Color("#FFF3DC"))
	r.position = Vector3(-0.3, 0.02, 1.2)
	r.scale = Vector3.ONE * 2.0
	vp.add_child(r)
	var c := Camera3D.new()
	c.fov = 34
	vp.add_child(c)
	c.position = Vector3(0.0, 2.2, 5.6)
	c.look_at(Vector3(-0.2, 0.7, 0))
	await _tira(vp, "rua")
	if l == null:
		return
