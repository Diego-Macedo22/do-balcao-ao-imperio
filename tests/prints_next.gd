extends Node
## Prints da operação Next Level, por assunto. xvfb-run -a godot --rendering-driver opengl3 res://tests/prints_next.tscn -- <pasta> <assunto...>

var _saida := "user://next"
var loja: Loja


func _ready() -> void:
	var args := Array(OS.get_cmdline_user_args())
	if args.size() > 0:
		_saida = args.pop_front()
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_next_%d.json" % OS.get_process_id()
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	if not "moto" in args:
		Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Jogo.demo = false
	Jogo.novo_jogo("mina")
	Jogo.dia = 3
	Jogo.tutorial_feito = true
	loja = Loja.new()
	add_child(loja)
	await esperar(0.6)
	for a in args:
		if has_method("p_" + a):
			await call("p_" + a)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


func esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))
	print("print ", nome)


func cliente_no_balcao() -> Cliente:
	if Jogo.fase != "aberta":
		loja.abrir_loja()
	loja._novo_cliente()
	loja._proximo_cliente = 999.0
	var c: Cliente = loja.clientes[-1]
	c.global_position = loja.ponto_pedido
	c._rota.clear()
	await esperar(0.3)
	return c


## Atender por cima do balcão, nas três câmeras.
func p_balcao() -> void:
	var c := await cliente_no_balcao()
	var j := loja.jogador
	j.global_position = Vector3(loja.ponto_pedido.x + 0.3, 0.05, -0.95)
	j.rotation.y = PI
	await esperar(0.3)
	print("OLHOS ", j.acao_atual)
	await foto("balcao_olhos")
	for v in ["inclinada", "cima"]:
		loja.camera_jogo.trocar(v)
		await esperar(0.9)
		print(v, " ", j.acao_atual, " alvo ", j.alvo)
		await foto("balcao_" + v)
	c = null
	loja.camera_jogo.trocar("primeira")


## Boné, chapéu, capacete e mochila acompanhando a animação (4 quadros de cada, de perto).
func p_bone() -> void:
	loja.ui.visible = false
	var cam := Camera3D.new()
	loja.add_child(cam)
	cam.current = true
	cam.fov = 48
	cam.global_position = Vector3(0, 1.3, 6.4)
	cam.look_at(Vector3(0, 0.95, 3.0))
	var ids := ["funcionario_atendente", "funcionario_atendente_m", "funcionario_zelador", "funcionario_cozinheiro", "funcionario_cozinheiro_m", "funcionario_entregador", "funcionario_zelador_f"]
	var nos := []
	for i in ids.size():
		var m := Visuais.modelo("personagem", ids[i], "", Vector3(0.6, 1.6, 0.6))
		loja.add_child(m)
		m.position = Vector3(-2.7 + i * 0.9, 0, 3.2)
		m.rotation.y = 0.5
		nos.append(m)
	Acessorios.por_chapeu(nos[1], "chef")
	for anim in ["andando", "sentado", "pegando", "feliz", "correndo"]:
		for m in nos:
			Visuais.animar(m, anim, "parado")
		await esperar(0.37)
		await foto("bone_" + anim)
	for m in nos:
		m.queue_free()
	cam.queue_free()
	loja.ui.visible = true


func camera_livre(de: Vector3, para: Vector3, fov := 55.0) -> Camera3D:
	var cam := Camera3D.new()
	loja.add_child(cam)
	cam.fov = fov
	cam.global_position = de
	cam.look_at(para)
	cam.current = true
	return cam


## O canto da limpeza: onde está e como fica na obra.
func p_limpeza() -> void:
	loja.ui.visible = false
	var cam := camera_livre(Vector3(2.4, 1.7, -3.3), Vector3(4.3, 0.6, -2.0))
	await esperar(0.3)
	await foto("limpeza")
	cam.queue_free()
	loja.ui.visible = true


## Obra com a loja aberta e o canto da limpeza sendo mudado.
func p_obra() -> void:
	var c := await cliente_no_balcao()
	loja.anotar_pedido(c, "jogador")
	loja._novo_cliente()
	loja._proximo_cliente = 999.0
	await esperar(5.0)
	loja.abrir_obra()
	var m := loja.modo_obra
	await esperar(0.4)
	m._selecionar(loja.suporte_vassoura, false)
	m._arrastar_peca(Vector3(-3.5, 0, 6.4))
	await esperar(0.5)
	await foto("obra_limpeza_ok")
	m._arrastar_peca(Vector3(-0.2, 0, 6.4))
	await esperar(0.2)
	await foto("obra_limpeza_nao")
	m.cancelar_selecao()
	var mesa: ObjetoLoja = c.assento.get("mesa")
	if mesa != null:
		m._avisar_ocupado(mesa, "obra_uso_cliente")
		await esperar(0.15)
		await foto("obra_ocupada")
	m.fechar()
