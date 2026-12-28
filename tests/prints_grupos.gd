extends Node
## Conferência visual dos grupos, da mesa VIP e dos móveis novos.
## xvfb-run -a godot --audio-driver Dummy --fixed-fps 60 --rendering-method gl_compatibility res://tests/prints_grupos.tscn -- <pasta> modelos,moveis,grupo,vip

var _saida := "user://prints"
var _cam: Camera3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_saida = args[0] if args.size() > 0 else _saida
	var quais: PackedStringArray = (args[1] if args.size() > 1 else "moveis,grupo,vip").split(",")
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://prints_grupos_%d.json" % OS.get_process_id()
	Dados.config["tutorial"] = false
	RenderingServer.render_loop_enabled = false  # só desenha na hora da foto; precisa do --fixed-fps 60 (e tirar se o jogo ganhar partículas de GPU)
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	for q in quais:
		if has_method("_ver_" + q):
			await call("_ver_" + q)
	get_tree().quit()


func _palco() -> Node3D:
	var p := Node3D.new()
	add_child(p)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#CFE3EA")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color.WHITE
	amb.environment.ambient_light_energy = 0.55
	p.add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48, -30, 0)
	sol.light_energy = 1.0
	p.add_child(sol)
	_cam = Camera3D.new()
	p.add_child(_cam)
	_cam.current = true
	return p


## Todos os fregueses comuns, com número e altura: pra escolher adulto, criança e VIP.
func _ver_modelos() -> void:
	var p := _palco()
	var ids := Cliente.modelos_do_tipo("normal") + ["cliente_apressado", "cliente_exigente"]
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 9.6
	_cam.position = Vector3(7.0, -3.6, 12)
	for i in ids.size():
		var m := Visuais.modelo("personagem", ids[i], "", Vector3(0.6, 1.6, 0.6))
		p.add_child(m)
		m.position = Vector3((i % 11) * 1.4, -(i / 11) * 2.9, 0)
		m.rotation.y = PI if m.name != "Placeholder" else 0.0
		m.rotation.y = PI
		var l := Label3D.new()
		l.text = "%s\n%.2f" % [str(ids[i]).trim_prefix("cliente_"), Vitrine.caixa_de(m).end.y]
		l.font_size = 40
		l.position = m.position + Vector3(0, -0.35, 0)
		p.add_child(l)
	await _print("modelos")
	p.queue_free()


func _ver_moveis() -> void:
	var p := _palco()
	_cam.fov = 38
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	(chao.mesh as PlaneMesh).size = Vector2(30, 30)
	chao.material_override = StandardMaterial3D.new()
	(chao.material_override as StandardMaterial3D).albedo_color = Color("#D8B48A")
	p.add_child(chao)
	var x := -4.2
	for d in [["mesa_familia", 6, "cadeira_madeira"], ["mesa_grande", 8, "cadeira_fofa"], ["mesa_vip", 5, "cadeira_vip"]]:
		var t: Array = Dados.peca(d[0])["tamanho"]
		var m := Visuais.modelo("decoracao", d[0], "", Vector3(t[0], t[1], t[2]))
		p.add_child(m)
		x += float(t[0]) / 2.0
		m.position = Vector3(x, 0, 0)
		var lados := int(d[1]) / 2
		for k in int(d[1]):
			var c := Visuais.modelo("decoracao", d[2], "", Vector3(0.48, 1.05, 0.48))
			p.add_child(c)
			var z: float = float(t[2]) / 2.0 + 0.32
			if d[0] == "mesa_vip" and k == 4:
				c.position = m.position + Vector3(float(t[0]) / 2.0 + 0.32, 0, 0)
				c.rotation.y = -PI / 2
				continue
			c.position = m.position + Vector3((k % lados - (lados - 1) / 2.0) * 0.62, 0, z if k < lados else -z)
			c.rotation.y = PI if k < lados else 0.0
		x += float(t[0]) / 2.0 + 1.1
	_cam.position = Vector3(0.2, 3.6, 7.6)
	_cam.look_at(Vector3(0.2, 0.3, 0))
	await _print("moveis")
	_cam.fov = 26
	_cam.position = Vector3(6.4, 1.8, 4.2)
	_cam.look_at(Vector3(3.6, 0.55, 0))
	await _print("moveis_vip")
	p.queue_free()


func _print(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))


func _loja(id_mesa: String, n: int, cadeira: String) -> Array:
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.dia = 6
	Jogo.nivel = 8
	Jogo.reputacao = 4.2
	Jogo.layout = Jogo.layout_ampliado(1)
	for ing in Dados.produtos:
		Jogo.estoque_estacao[ing] = 20
	Jogo.funcionarios = []
	Jogo.contratar({"nome": "Marquinhos", "trait": "cantor", "funcao": "cozinheiro", "salario": 30.0})
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.5).timeout
	loja._rng.seed = 4
	var m: ObjetoLoja = loja.colocar_peca({"id": id_mesa, "pos": [-1.6, 0, 3.2]})
	var lado := n / 2
	for k in lado * 2:
		var t: Vector3 = m.tamanho
		loja.colocar_peca({"id": cadeira, "pos": [-1.6 + (k % lado - (lado - 1) / 2.0) * 0.64, 0, 3.2 + (t.z / 2.0 + 0.3) * (1.0 if k < lado else -1.0)], "giro": 180 if k < lado else 0})
	loja.reconstruir_navegacao()
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	loja.delivery._proximo = 9999.0
	_cam = Camera3D.new()
	_cam.fov = 60
	loja.add_child(_cam)
	return [loja, m]


func _de(p: Vector3, alvo: Vector3) -> void:
	_cam.current = true
	_cam.global_position = p
	_cam.look_at(alvo)


func _ate_fase(g: GrupoMesa, fase: String) -> void:
	Engine.time_scale = 4.0
	for i in 900:
		if g.fase == fase:
			break
		await get_tree().process_frame
	Engine.time_scale = 1.0


func _cena(id_mesa: String, n: int, cadeira: String, nome: String, chega: Callable) -> void:
	var par: Array = await _loja(id_mesa, n, cadeira)
	var loja: Loja = par[0]
	var m: ObjetoLoja = par[1]
	var j := loja.jogador
	j.global_position = Vector3(1.0, 0.1, 3.6)
	var g: GrupoMesa = chega.call(loja)
	await _ate_fase(g, "esperando")
	await get_tree().create_timer(1.0).timeout
	_de(Vector3(-0.6, 2.0, 2.6), loja.porta_entrada + Vector3(-1.6 if g.lider().global_position.x < 0 else 1.6, 0.9, -1.2))
	await _print(nome + "_entrada")
	j.camera.current = true
	loja.camera_jogo.trocar("inclinada")
	loja.recepcao.levar(g)
	j.global_position = m.global_position + Vector3(m.tamanho.x / 2.0 + 0.9, 0.1, 0)
	j.rotation.y = PI / 2
	await get_tree().create_timer(2.6).timeout
	await _print(nome + "_levando")
	loja.recepcao.sentar(g, m)
	await _ate_fase(g, "pedir")
	await get_tree().create_timer(0.6).timeout
	_de(Vector3(1.2, 2.3, 5.6), m.global_position + Vector3(0, 0.7, 0))
	await _print(nome + "_mesa")
	j.camera.current = true
	Dados.config["cartao_receita_nova"] = false
	loja.recepcao.anotar(g, "jogador")
	Engine.time_scale = 4.0
	await get_tree().create_timer(9.0).timeout
	Engine.time_scale = 1.0
	await _print(nome + "_hud")
	loja.queue_free()
	await get_tree().process_frame


func _ver_grupo() -> void:
	await _cena("mesa_familia", 6, "cadeira_madeira", "grupo", func(l: Loja): return l.recepcao.chegar(6, l._rng, "familia"))


func _ver_vip() -> void:
	await _cena("mesa_vip", 4, "cadeira_vip", "vip", func(l: Loja): return l.recepcao.chegar_vip("familia", l._rng))


## O boneco do jogador sem chapéu e com cada um dos bons; e o cozinheiro.
func _ver_chapeus() -> void:
	var p := _palco()
	_cam.fov = 30
	_cam.position = Vector3(0, 1.6, 9.5)
	_cam.look_at(Vector3(0, 1.1, 0))
	var x := -3.6
	for d in [["masculino", 0, ""], ["masculino", 1, ""], ["masculino", 2, ""], ["mina", 0, ""], ["masculino", 1, "chef"], ["masculino", 1, "dourado"], ["masculino", 1, "bone"]]:
		var b := Aparencia.boneco(d[0], {"corpo": d[1]})
		p.add_child(b)
		Acessorios.prender(b)
		Acessorios.por_chapeu(b, d[2])
		b.position.x = x
		b.rotation.y = PI * 0.85
		x += 1.05
	var c := Funcionario.montar_corpo({"nome": "Marquinhos", "funcao": "cozinheiro", "id": "a", "sexo": "m"})
	p.add_child(c)
	c.position.x = x
	c.rotation.y = PI * 0.85
	await _print("chapeus")
	p.queue_free()


# --- Telas de transição -----------------------------------------------------------------------------------

func _dia_vivido() -> Loja:
	Dados.config["cartao_receita_nova"] = false
	var par: Array = await _loja("mesa_familia", 6, "cadeira_madeira")
	var loja: Loja = par[0]
	_cam.queue_free()
	loja.jogador.camera.current = true
	loja.jogador.global_position = Vector3(2.6, 0.1, 6.2)
	loja.jogador.rotation.y = 0.35
	Jogo.receber(412.0, "vendas")
	Jogo.receber(63.5, "gorjetas")
	Jogo.gastar(88.0, "compras")
	for i in 14:
		Jogo.registro["atendidos"] = int(Jogo.registro["atendidos"]) + 1
		(Jogo.registro["notas"] as Array).append([5.0, 4.5, 4.0, 3.5, 2.5][i % 5])
		(Jogo.registro["clientes"] as Array).append({"nome": "#%d" % (i + 1), "receita": ["x_salada", "x_burger", "burger"][i % 3], "nota": [5.0, 4.5, 4.0, 3.5, 2.5][i % 5], "gorjeta": 4.5, "etapas": {"espera": 4.0, "ponto": 5.0, "montagem": 4.5}})
	return loja


func _tempo(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ver_vinhetas() -> void:
	var loja := await _dia_vivido()
	await _tempo(4.0)
	for v in [["abrir", Dados.t("hud_dia", {"dia": 6}), Dados.t("vinheta_abrir_sub"), Tema.LANCHONETE_VERMELHO], ["ultima", Dados.t("vinheta_ultima"), Dados.t("vinheta_ultima_sub"), Color("#C9762B")],
			["fim", Dados.t("vinheta_fim"), Dados.t("vinheta_fim_sub", {"dia": 6, "n": 14}), Color("#3E9B62")]]:
		loja.hud.vinheta(v[0], v[1], v[2], v[3])
		await _tempo(1.1)
		await _print("vinheta_" + v[0])
		await _tempo(3.5)
	loja.queue_free()


func _ver_dia() -> void:
	var loja := await _dia_vivido()
	var t := TransicaoDia.tocar(loja, func(): Jogo.dia = 7, ["Mesa de família (6 lugares)", "Milk-shake"], Callable(), Jogo.nivel)
	await _tempo(0.35)
	await _print("dia_fechando")
	await _tempo(3.2)
	await _print("dia_novo")
	t._sair()
	loja.queue_free()


func _ver_balanco() -> void:
	var loja := await _dia_vivido()
	Jogo.mudar_fase("balanco")
	var tela := TelaBalanco.new()
	tela.sujeira_deixada = 2
	tela.loja = loja
	loja.abrir_tela(tela)
	await _tempo(3.0)
	await _print("balanco")
	loja.queue_free()


func _ver_evento() -> void:
	var loja := await _dia_vivido()
	var ev := TelaEvento.new()
	ev.texto_titulo = Dados.t("evento_dia_titulo")
	ev.texto = Dados.t("evento_dia_critico")
	loja.abrir_tela(ev)
	await _tempo(1.0)
	await _print("evento")
	loja.queue_free()


func _ver_visor() -> void:
	var loja := await _dia_vivido()
	var cx: Node3D = loja.caixa
	loja.hud.visible = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40.0
	cam.current = true
	for d in [["saldo", 0.0, 1.0], ["mais", 20.5, 1.0], ["menos", -1288.0, -1.0]]:
		Jogo.dinheiro += d[1]
		await _tempo(0.3)
		cam.global_position = cx.global_position + Vector3(0.35, 0.95, 1.5 * d[2])
		cam.look_at(cx.global_position + Vector3(0, 0.5, 0))
		cam.current = true
		await _print("visor_" + d[0])
		await _tempo(5.5)
	loja.queue_free()
