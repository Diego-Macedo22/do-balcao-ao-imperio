extends "res://tests/teste_volumes.gd"
## Fotos do fluxo das encomendas grandes: cada trabalho de mão, o carrinho, o baú arrumado, a direção (de fora e da cabine) e a entrega.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --fixed-fps 60 --rendering-method gl_compatibility res://tests/prints_negocios.tscn -- <pasta> [prova]

var pasta := "/tmp"


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	Jogo.caminho_save = "user://prints_neg_%d.json" % OS.get_process_id()
	Dados.arquivo_opcoes = "user://prints_neg_%d.cfg" % OS.get_process_id()
	Dados.definir_idioma("pt", false)
	Dados.config["tutorial"] = false
	VidaCidade.semente = 7
	RenderingServer.render_loop_enabled = false
	for f: Callable in [_minis, _novas, _rua, _casa, _festa, _mesa]:
		if a.size() < 2 or str(f.get_method()) in a:
			await f.call()
	get_tree().quit()


func _foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true  # só desenha na hora da foto: aqui é por software
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	RenderingServer.render_loop_enabled = false


func _ate(k: float) -> void:
	var m: MiniVolume = loja._tela_aberta.palco.mini
	while is_instance_valid(m) and m.progresso() < k and not m.terminou:
		await robo._jogada(m)
		await get_tree().process_frame


## Joga até o passo `passo` e fotografa no meio dele.
func _fotografa(cont: String, passo: String, k := 0.5, antes := {}) -> void:
	var p := _nova(cont)
	p.merge(antes, true)
	await esperar(0.1)
	loja.preparar_volume(p)
	var t := loja._tela_aberta as TelaCorreio
	robo.tela = t
	if passo != "avaliar":
		t.fez.merge({"avaliado": true}.merged(antes), true)
		t.palco.sair()
		t.palco = null
		t.passos = [passo]
		t._seguir()
	await esperar(0.7)
	await _ate(k)
	await esperar(0.15)
	await _foto("mini_%s_%s" % [passo, cont])
	loja.fechar_tela()
	Correio.tirar(p)
	await esperar(0.3)


func _minis() -> void:
	await _abrir(true)
	await _fotografa("geladeira", "avaliar", 0.5)
	await _fotografa("mesa", "desmontar", 0.6)
	await _fotografa("bicicleta", "desmontar", 0.4)
	await _fotografa("sofa", "proteger", 0.6)
	await _fotografa("piano", "engradado", 0.7, {"postos": [0, 1, 2, 3], "protege": 1.0})
	await _fotografa("televisao", "proteger", 0.5)
	await _fotografa("mesa", "cinta", 0.5, {"solto": true, "postos": [0, 1, 2, 3, 4], "protege": 1.0})


## Os trabalhos que só algumas pedem, e as encomendas novas como ficam.
func _novas() -> void:
	await _abrir(true)
	await _fotografa("lavadora", "escoar", 0.3)
	await _fotografa("aquario", "escoar", 0.3)
	await _fotografa("guarda_roupa", "travar", 0.5)
	await _fotografa("fogao", "travar", 0.3)
	await _fotografa("cama", "desmontar", 0.5)
	await _fotografa("pebolim", "desmontar", 0.5)
	await _fotografa("guarda_roupa", "filme", 0.5, {"postos": [0, 1, 2, 3, 4], "protege": 1.0, "travas": [0, 1, 2, 3]})
	await _fotografa("cama", "filme", 0.4, {"solto": true, "postos": [0, 1, 2, 3, 4], "protege": 1.0})
	await _fotografa("colchao", "vacuo", 0.5, {"postos": [0, 1, 2], "protege": 1.0})
	await _fotografa("contrabaixo", "proteger", 0.5)
	await _fotografa("carrossel", "avaliar", 0.5)
	await _fotografa("lavadora", "proteger", 0.5)
	await _fotografa("guarda_roupa", "proteger", 0.5)
	await _fotografa("carrossel", "engradado", 0.6, {"postos": [0, 1, 2, 3], "protege": 1.0})


func _rua() -> void:
	await _abrir(true)
	var j := loja.jogador
	_nova("sofa")
	_pronta("geladeira")
	_nova("escultura")
	j.global_position = Vector3(6.6, 0.1, 12.6)
	j.rotation.y = 0.0
	await esperar(0.8)
	await _foto("calcada")
	for p in Volume.na_loja():
		Correio.tirar(p)
	var sofa := _pronta("sofa")
	await esperar(0.2)
	loja.pegar_volume(j, sofa)
	j.global_position = Vector3(1.0, 0.1, 11.2)
	j.rotation.y = -PI / 2.0
	await esperar(0.5)
	await _foto("carrinho_olhos")
	loja.van.carregar(j.esvaziar_mao())
	var gel := _pronta("geladeira")
	loja.van.carregar({"tipo": "volume", "id": gel["id"]})
	for i in 5:
		var q := Correio.receber(Correio.sortear(loja._rng, "", "bairro", true))
		Correio.embalar(q, q["tam"], true, "bom", "bairro")
		loja.van.carregar({"tipo": "pacote", "id": q["id"]})
	loja.arrumar_carga(loja.van)
	await esperar(0.8)
	var m := loja._tela_aberta.palco.mini as MiniCarga
	robo.tela = loja._tela_aberta
	while m.progresso() < 1.0:
		var g := m.gesto()
		await robo.arrastar(g[0], g[1], 6)
		await esperar(0.12)
	await _foto("arrumar_carga")
	loja._tela_aberta.palco._confirmar()
	await esperar(1.8)
	await _foto("despacho")
	loja.fechar_tela()
	j.global_position = Vector3(1.4, -0.1, 14.3)
	j.rotation.y = -PI / 2.0
	await esperar(1.6)
	await _foto("bau_aberto")
	loja.van.dirigir(j)
	await esperar(1.0)
	await _foto("cabine")
	Input.action_press("mover_frente")
	await esperar(1.6)
	Input.action_press("mover_direita")
	await esperar(0.4)
	await _foto("cabine_curva")
	Input.action_release("mover_direita")
	loja.camera_jogo.trocar(CameraJogo.INCLINADA)
	await esperar(1.5)
	await _foto("dirigindo_fora")
	Input.action_release("mover_frente")


func _casa() -> void:
	await _abrir(true)
	var j := loja.jogador
	var p := _pronta("mesa")
	loja.van.carregar({"tipo": "volume", "id": p["id"]})
	loja.van.carregar({"tipo": "volume", "id": _pronta("televisao")["id"]})
	loja.van.dirigir(j)
	await esperar(0.7)
	var c := loja.van.caminhao
	var no: Node3D = loja.entrega_local._gente[int(p["id"])]
	j.global_position = no.global_position + no.global_position.direction_to(Vector3.ZERO) * 4.0 + Vector3(0, 0.1, 0)
	await esperar(1.5)
	c.interagir(j)
	await esperar(0.5)
	j.global_position = c.to_global(Vector3(1.2, 0.1, c.comprimento() / 2.0 + 2.4))
	j.look_at(c.global_position * Vector3(1, 0, 1) + Vector3(0, j.global_position.y, 0))
	c.usar_bau.call(j)
	await esperar(1.3)
	await _foto("entrega_bau")
	c.usar_bau.call(j)
	j.global_position = no.global_position + Vector3(1.6, 0.1, 1.4)
	j.look_at(Vector3(no.global_position.x, j.global_position.y, no.global_position.z))
	await esperar(0.6)
	await _foto("entrega_dono")
	loja.entrega_local.entregar(p)
	robo.tela = loja._tela_aberta
	await esperar(0.7)
	await _ate(0.55)
	await _foto("montar_na_casa")
	await _jogar(60)
	await esperar(1.2)
	await _foto("entrega_feita")


## O pedido grande da lanchonete: o mesmo caminhão, com a cor da casa.
func _festa() -> void:
	await _abrir(true)
	loja.queue_free()
	await get_tree().process_frame
	Jogo.novo_jogo("mina", false, "lanchonete", {"preparo": "pronta"})
	Jogo.dia = 12
	Jogo.tutorial_feito = true
	Jogo.fase = "fechada"
	Jogo.iniciar_dia()
	var l := Negocio.nova_loja()
	add_child(l)
	await esperar(1.0)
	var f := l.frete
	f.chamar()
	for i in 6:
		f._pos_mais_um()
	l.jogador.global_position = f.caminhao.to_global(Vector3(1.0, 0.1, f.caminhao.comprimento() / 2.0 + 2.6))
	l.jogador.look_at(f.caminhao.global_position * Vector3(1, 0, 1) + Vector3(0, l.jogador.global_position.y, 0))
	await esperar(1.2)
	await _foto("festa_bau")
	f.caminhao.usar_bau.call(l.jogador)
	f.caminhao.corpo.abrir(0.0)
	l.jogador.global_position = Vector3(1.5, 0.1, 11.5)
	l.jogador.look_at(Vector3(5.6, 0.1, 14.5))
	await esperar(1.0)
	await _foto("festa_caminhao")


## A mesa de negociação do pedido grande.
func _mesa() -> void:
	await _abrir()
	loja.queue_free()
	await get_tree().process_frame
	var id: String = Imperio.terrenos().keys()[1]
	Imperio.meus_terrenos()[id] = {"dia": Jogo.dia, "preco": 1000.0, "obra": {"porte": "geek_bairro", "comecou": Jogo.dia, "pronto": Jogo.dia}}
	Imperio.inaugurar(id)
	Imperio.trocar(id)
	var l := Negocio.nova_loja()
	add_child(l)
	await esperar(0.6)
	for x: String in Mercadoria.produtos().slice(0, 2):
		Mercadoria.por(Mercadoria.chave(x, 0, str((Mercadoria.tamanhos(x).keys() + ["U"])[0])), 40)
	var n := Negociacao.new(400.0, l.frete._rng, true)
	l.frete.pedido = {"tipo": "caixas", "itens": l.frete._escolher_itens(), "postos": 0, "relogio": 0.0, "endereco": {}}
	n = Negociacao.new(l.frete.valor_cheio(), l.frete._rng, true)
	l.frete.pedido["negocio"] = n
	l.frete.set_process(false)
	var t := TelaPedidoGrande.new()
	t.frete = l.frete
	t.loja = l
	l.abrir_tela(t)
	(t.find_child("Negocio", true, false) as PainelNegocio).argumentar(str(Negociacao.dados()["perfis"][n.perfil]["gosta"]))
	await esperar(0.8)
	await _foto("negociacao")
