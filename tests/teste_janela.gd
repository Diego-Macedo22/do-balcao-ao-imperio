extends Node
## A janelinha entre a cozinha e o salão: colisão só onde tem parede, e o atalho de quem cozinha pra quem atende.
## Uso: godot --headless --fixed-fps 60 res://tests/teste_janela.tscn [-- <pasta das fotos>]

var loja: Loja
var janela: JanelaEntrega
var _ok := 0
var _falhas := 0
var _fotos := ""


func checar(certo: bool, nome: String) -> void:
	_ok += int(certo)
	_falhas += int(not certo)
	print("  ok  " if certo else "  FALHOU  ", nome)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_fotos = args[0] if args.size() > 0 else ""
	if _fotos != "":
		RenderingServer.render_loop_enabled = false  # precisa de --fixed-fps; as fotos ligam de volta
	Jogo.caminho_save = "user://teste_janela.json"
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	await _colisao()
	await _passar("garcom", false)
	await _passar("atendente", false)
	await _passar("garcom", true)
	await _dos_dois_lados()
	print("%d/%d testes passaram" % [_ok, _ok + _falhas])
	get_tree().quit(1 if _falhas > 0 else 0)


func _montar(equipe: Array) -> void:
	if is_instance_valid(loja):
		loja.free()
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.nivel = 10
	loja = Loja.new()
	add_child(loja)
	for f in equipe:
		Jogo.contratar({"nome": f, "trait": "lento_caprichoso", "funcao": f, "salario": 30.0})
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	janela = loja.janela_entrega()
	await _segundos(0.3)


func _raio(de: Vector3, ate: Vector3) -> Dictionary:
	return loja.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(janela.to_global(de), janela.to_global(ate), 1))


func _colisao() -> void:
	await _montar([])
	loja.jogador.global_position = Vector3(0, 0.05, 12.0)
	await _segundos(0.1)
	for x in [-0.25, 0.0, 0.25]:
		for y in [1.15, 1.55, 2.0]:
			checar(_raio(Vector3(x, y, -0.8), Vector3(x, y, 0.8)).is_empty(), "o vão é livre em x %.2f y %.2f" % [x, y])
	for p in [Vector2(0, 0.5), Vector2(0, 2.5), Vector2(-0.42, 1.5), Vector2(0.42, 1.5)]:
		checar(_raio(Vector3(p.x, p.y, -0.8), Vector3(p.x, p.y, 0.8)).get("collider") == janela, "em volta é parede em x %.2f y %.2f" % [p.x, p.y])
	var tampo := _raio(Vector3(0, 1.6, 0.15), Vector3(0, 0.2, 0.15))
	checar(not tampo.is_empty() and absf(janela.to_local(tampo["position"]).y - 1.03) < 0.02, "o que cai no balcãozinho fica nele")
	var j := loja.jogador
	for lado in [-1.0, 1.0]:
		j.global_position = janela.to_global(Vector3(0, 0.05, 0.9 * lado))
		for i in 60:
			j.move_and_collide(janela.global_basis * Vector3(0, 0, -0.04 * lado))
		checar(janela.to_local(j.global_position).z * lado > 0.25, "ninguém atravessa andando")


## Põe o jogador olhando a janela, do lado da cozinha (-1) ou do salão (1).
func _mirar(lado: float, x := 0.0) -> void:
	var j := loja.jogador
	j.global_position = janela.to_global(Vector3(x, 0.05, 1.0 * lado))
	j.rotation.y = janela.global_rotation.y + (0.0 if lado > 0.0 else PI)
	var d := janela.to_global(Vector3(x, 1.15, 0.1)) - j.camera.global_position
	j._pitch = atan2(d.y, Vector2(d.x, d.z).length())
	j.camera.rotation.x = j._pitch


func _pedido(receita: String, quem := "jogador") -> Cliente:
	var p := Pedido.new()
	p.receita = receita
	loja._numero_cliente += 1
	var c := loja._entrar(p, "normal", {})
	loja.anotar_pedido(c, quem)
	return c


func _lanche(c: Cliente) -> Dictionary:
	return {"tipo": "lanche", "ingredientes": c.pedido.esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"], "fritas": ""}


## Você cozinha e passa pela janela; `quem` leva até o freguês certo sem você dar a volta.
func _passar(quem: String, bandeja: bool) -> void:
	await _montar([quem])
	var a := _pedido("x_salada")
	var b := _pedido("x_burger")
	var j := loja.jogador
	_mirar(-1.0)
	await _segundos(0.2)
	checar(not j.alvo is JanelaEntrega, "de mão vazia a janela não atrapalha a mira")
	if bandeja:
		j.segurar({"tipo": "bandeja", "itens": [_lanche(b), _lanche(a)]})
	else:
		j.segurar(_lanche(b))
	await _segundos(0.2)
	checar(j.alvo is JanelaEntrega and str(b.numero) in j.acao_atual, "%s: da cozinha oferece passar o pedido certo (%s)" % [quem, j.acao_atual])
	if _fotos != "" and quem == "garcom" and not bandeja:
		await _foto("cozinha")
	j.interagir()
	if bandeja:
		await _segundos(0.2)
		j.interagir()
		checar(loja.lanches_prontos.size() == 2 and loja.lanches_prontos[0].global_position.distance_to(loja.lanches_prontos[1].global_position) > 0.3, "da bandeja vão os dois, um do lado do outro")
	else:
		checar(j.mao_vazia() and loja.lanches_prontos.size() == 1, "saiu da mão e está na janela")
	if _fotos != "" and bandeja:
		var c := _lanche(b)
		c["numero"] = 99  # o terceiro lugar, com combo
		c["fritas"] = "ponto"
		c["bebida"] = "refrigerante"
		loja.deixar_lanche_pronto(c)
		_mirar(1.0)
		await _segundos(0.4)
		await _foto("salao")
	var t := 0.0
	while t < 60.0 and (is_instance_valid(b) and b.estado == "esperando" or bandeja and is_instance_valid(a) and a.estado == "esperando"):
		await _segundos(0.25)
		t += 0.25
	checar(t < 25.0, "%s levou sozinho, sem ficar esperando (%.0f s)" % [quem, t])
	checar(bandeja or a.estado == "esperando", "e o outro pedido segue esperando o dele")


## Dá pra pôr e pegar dos dois lados; sem ninguém esperando aquele prato, ele fica na mão.
func _dos_dois_lados() -> void:
	await _montar([])
	var j := loja.jogador
	j.segurar({"tipo": "lanche", "ingredientes": ["pao", "carne"], "pontos_carne": ["ponto"], "fritas": ""})
	_mirar(1.0)
	await _segundos(0.2)
	checar(j.acao_atual.begins_with("!"), "sem pedido, avisa: " + j.acao_atual)
	j.interagir()
	checar(j.segura("lanche"), "e o prato fica na mão")
	j.esvaziar_mao()
	var c := _pedido("x_burger")
	for lado in [-1.0, 1.0]:
		j.segurar(_lanche(c))
		_mirar(lado)
		await _segundos(0.2)
		j.interagir()
		checar(loja.lanches_prontos.size() == 1, "põe de um lado")
		_mirar(-lado, janela.to_local(loja.lanches_prontos[0].global_position).x)
		await _segundos(0.4)
		checar(j.alvo is LanchePronto, "e do outro lado a mira acha o prato")
		j.interagir()
		checar(j.segura("lanche") and loja.lanches_prontos.is_empty(), "e pega")
		j.esvaziar_mao()


func _segundos(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()


func _foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_png(_fotos.path_join(nome + ".png"))
