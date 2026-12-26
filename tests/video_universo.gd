extends Node
## Vídeos do jogo de verdade, jogados por um robô com mouse e teclado (eventos na janela, como uma pessoa).
## godot --rendering-method gl_compatibility --write-movie <saida.avi> --fixed-fps 30 --resolution 1280x720 res://tests/video_universo.tscn -- <parte> [seco]
## partes: geral esportes tecnologia obra mundo demo cozinha. `seco` não desenha: só confere o roteiro.
## Sem corte nem câmera falsa: o que não funcionar aparece parado no vídeo e sai como "NÃO DEU" no terminal.

var raiz: Node  # a tela do menu (src/main.gd) ou o dono da loja
var loja: Loja
var j: Jogador
var robo: RoboPizza
var mao: TextureRect
var legenda: Label
var _pos := Vector2(640, 400)
var _solta := 0.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	Jogo.caminho_save = "user://video_%s.json" % args[0]
	Laboratorio.save = "user://video_%s_lab.json" % args[0]
	for f in [Jogo.caminho_save, Laboratorio.save]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	Jogo.controles_toque = 0
	seed(11)
	if args.has("seco"):
		RenderingServer.render_loop_enabled = false
	_montar_mao()
	robo = RoboPizza.new()
	robo.ritmo = 0.8
	add_child(robo)
	await call("_" + args[0])
	print("FIM ", args[0], " %.0f s" % (Engine.get_process_frames() / 30.0))
	get_tree().quit()


# --- A mão ----------------------------------------------------------------------------------------

func _montar_mao() -> void:
	var c := CanvasLayer.new()
	c.layer = 120
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(c)
	mao = TextureRect.new()
	mao.texture = Visuais.icone("mao_gesto")
	mao.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mao.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mao.size = Vector2(54, 54)
	mao.pivot_offset = Vector2(20, 6)
	mao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(mao)
	legenda = Label.new()
	legenda.add_theme_font_override("font", Tema.criar().default_font)
	legenda.add_theme_font_size_override("font_size", 22)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.14, 0.09, 0.07, 0.86)
	fundo.set_corner_radius_all(16)
	fundo.content_margin_left = 22
	fundo.content_margin_right = 22
	fundo.content_margin_top = 4
	fundo.content_margin_bottom = 6
	legenda.add_theme_stylebox_override("normal", fundo)
	legenda.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	legenda.grow_horizontal = Control.GROW_DIRECTION_BOTH
	legenda.grow_vertical = Control.GROW_DIRECTION_BEGIN
	legenda.offset_bottom = -6
	legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(legenda)


func _input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_pos = e.position
		if e is InputEventMouseButton:
			mao.scale = Vector2.ONE * (0.8 if e.pressed else 1.0)


func _process(_d: float) -> void:
	mao.position = _pos - Vector2(20, 6)
	mao.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED


func diz(t: String) -> void:
	legenda.text = t
	legenda.size = Vector2.ZERO
	legenda.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 6)


func q(n := 1) -> void:
	for k in n:
		await get_tree().process_frame


func s(t: float) -> void:
	await get_tree().create_timer(t, true).timeout


# --- Mouse ----------------------------------------------------------------------------------------

func levar(p: Vector2, passos := 12) -> void:
	robo._pos = _pos
	var de := _pos
	for k in passos:
		robo._mover_ja(de.lerp(p, smoothstep(0.0, 1.0, (k + 1.0) / passos)))
		await q()


func clicar_em(p: Vector2) -> void:
	await levar(p)
	await q(3)
	robo.botao(true)
	await q(3)
	robo.botao(false)
	await q(4)


## Aperta um botão que está na tela pelo nome. Rola a lista até ele, se precisar.
func clicar(nome: String, onde: Node = null) -> bool:
	var b: Control = null
	for t in 60:
		for x in (onde if onde != null else get_tree().root).find_children(nome, "BaseButton", true, false):
			if (x as Control).is_visible_in_tree() and not (x as Node).is_queued_for_deletion():
				b = x
		if b != null:
			break
		await q()
	if b == null:
		print("NÃO DEU: botão ", nome)
		return false
	var pai := b.get_parent()
	while pai != null:
		if pai is ScrollContainer:
			(pai as ScrollContainer).ensure_control_visible(b)
			await q(6)
		pai = pai.get_parent()
	if (b as BaseButton).disabled:
		print("NÃO DEU: desligado ", nome)
	await clicar_em(b.get_global_transform_with_canvas() * (b.size / 2.0))
	return true


func arrasta_tela(a: Vector2, b: Vector2, passos := 24) -> void:
	await levar(a)
	robo.botao(true)
	await q(3)
	await levar(b, passos)
	await q(4)
	robo.botao(false)
	await q(4)


func escrever(t: String) -> void:
	for c in t:
		for sim in [true, false]:
			var e := InputEventKey.new()
			e.unicode = c.unicode_at(0)
			e.pressed = sim
			get_viewport().push_input(e)
		await q(3)


# --- Andar ----------------------------------------------------------------------------------------

func na_loja(l: Loja) -> void:
	loja = l
	j = l.jogador
	l.camera_jogo.trocar(CameraJogo.PRIMEIRA)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func tecla(acao: String) -> void:
	for sim in [true, false]:
		var e := InputEventAction.new()
		e.action = acao
		e.pressed = sim
		Input.parse_input_event(e)
		await q(2)


func olhar(p: Vector3, passos := 14) -> void:
	for k in passos:
		var d := p - j.camera.global_position
		var yaw := atan2(-d.x, -d.z)
		var pitch := atan2(d.y, Vector2(d.x, d.z).length())
		var f := 1.0 / (passos - k)
		j.rotation.y = lerp_angle(j.rotation.y, yaw, f)
		j._pitch = lerpf(j._pitch, pitch, f)
		j.camera.rotation.x = j._pitch
		await get_tree().physics_frame


func andar(ate: Vector3, perto := 0.35, olhar_em: Variant = null) -> void:
	var pontos: Array = []
	if loja.retangulo_lote().has_point(Vector2(ate.x, ate.z)):
		ate = _livre_perto(ate)
	if loja.nav != null and loja.nav.livre(j.global_position) and loja.nav.livre(ate):
		pontos = Array(loja.nav.caminho(j.global_position, ate))
	pontos.append(ate)
	pontos = _pelas_portas(pontos)
	for i in pontos.size():
		var p: Vector3 = pontos[i]
		var t := 0.0
		var folga := perto if i == pontos.size() - 1 else 0.25
		while t < 12.0:
			var d := Vector3(p.x - j.global_position.x, 0, p.z - j.global_position.z)
			if d.length() < folga:
				break
			var alvo := atan2(-d.x, -d.z)
			var falta := absf(angle_difference(j.rotation.y, alvo))
			j.rotation.y = lerp_angle(j.rotation.y, alvo, 0.2)
			j._pitch = lerpf(j._pitch, -0.12, 0.08)
			j.camera.rotation.x = j._pitch
			if falta < 0.7:
				Input.action_press("mover_frente", 0.8)
			else:
				Input.action_release("mover_frente")
			t += get_physics_process_delta_time()
			await get_tree().physics_frame
		if t >= 12.0:
			print("NÃO DEU: andar até ", p, " parou em ", j.global_position)
			break
	Input.action_release("mover_frente")
	if olhar_em != null:
		await olhar(olhar_em)


## Quem anda passa pelo meio da porta, não raspando no batente.
func _pelas_portas(pontos: Array) -> Array:
	var r: Array = []
	var de := j.global_position
	for p: Vector3 in pontos:
		for o in loja.pecas:
			if o.id_peca != "parede_porta":
				continue
			var a: Vector3 = o.global_transform.affine_inverse() * de
			var b: Vector3 = o.global_transform.affine_inverse() * p
			if a.z * b.z < 0.0 and absf(lerpf(a.x, b.x, a.z / (a.z - b.z))) < 0.8:
				r.append(o.global_transform * Vector3(0, 0, signf(a.z) * 0.6))
				r.append(o.global_transform * Vector3(0, 0, signf(b.z) * 0.6))
		r.append(p)
		de = p
	return r


## O lugar livre mais perto de `p` dentro da loja.
func _livre_perto(p: Vector3) -> Vector3:
	if loja.nav.livre(p) and loja.nav.existe_caminho(j.global_position, p):
		return p
	for raio in [0.3, 0.6, 0.9, 1.2, 1.6]:
		for k in 16:
			var c: Vector3 = p + Vector3(cos(k * TAU / 16.0), 0, sin(k * TAU / 16.0)) * raio
			if loja.nav.livre(c) and loja.nav.existe_caminho(j.global_position, c):
				return c
	return p


## De onde dá pra mexer no objeto: de preferência pela frente dele.
func _posto(o: Node3D, longe: float) -> Vector3:
	var f := o.global_basis.z.normalized()
	for raio in [longe, longe - 0.2, longe + 0.25]:
		for g in [0.0, 25.0, -25.0, 50.0, -50.0, 90.0, -90.0, 180.0]:
			var c: Vector3 = o.global_position + f.rotated(Vector3.UP, deg_to_rad(g)) * raio
			c.y = j.global_position.y
			if loja.nav.livre(c) and loja.nav.existe_caminho(j.global_position, c):
				return c
	print("NÃO DEU: chegar em ", o.name)
	return o.global_position + f * longe


## Chega na frente do objeto, mira nele e aperta E. true se ele era o alvo.
func usar(o: Node3D, longe := 1.15, alto := 0.9) -> bool:
	await andar(_posto(o, longe), 0.25)
	return await apertar(o, alto)


func apertar(o: Node3D, alto := 0.9) -> bool:
	for h: float in [alto, 0.6, 1.1, 0.3, 1.4]:
		await olhar(o.global_position + Vector3(0, h, 0), 10)
		await q(3)
		if _na_mira(o):
			break
	if not _na_mira(o):
		print("NÃO DEU: mirar em ", o.name, " (", j.alvo, ")")
	await s(0.5)
	await tecla("interagir_tecla")
	await q(6)
	return true


func _na_mira(o: Node3D) -> bool:
	return j.alvo == o or (j.alvo != null and is_instance_valid(j.alvo) and o.is_ancestor_of(j.alvo))


# --- Peças do roteiro -----------------------------------------------------------------------------

func menu() -> void:
	raiz = (load("res://src/main.tscn") as PackedScene).instantiate()
	add_child(raiz)
	await s(3.2)


## Do Demo & Testes, pelo menu, até estar dentro da loja do ramo.
func demo(ramo: String) -> void:
	await menu()
	await clicar("Demo")
	await s(1.3)
	await clicar("Lab_" + ramo)
	await esperar_loja()


func esperar_loja() -> void:
	while raiz._loja == null or not is_instance_valid(raiz._loja) or raiz._carregando:
		await q()
	await s(0.8)
	na_loja(raiz._loja)
	if loja.tem_tela_aberta():
		await s(1.5)
		loja.fechar_tela()
	await s(0.6)


func servico(id: String, texto: String) -> void:
	diz(texto)
	var t := loja._tela_aberta as TelaOficina
	if t == null:
		print("NÃO DEU: a bancada não abriu")
		return
	if not Servicos.estado()["encomendas"].get("lista", []).has(id):
		pass
	if not await clicar("Fazer_" + id):
		return
	await jogar(t)


func jogar(t: TelaOficina) -> void:
	robo.tela = t
	robo._pos = _pos
	await s(0.6)
	if not await robo.jogar():
		print("NÃO DEU: ", robo.falhou)
	await s(2.2)


## Atende quem chamar pela loja: chega perto, aperta E e resolve o que abrir.
func dentro(p: Vector3) -> bool:
	return loja.nav.livre(p)


func passeio(pontos: Array, olhar_pra: Array) -> void:
	for i in pontos.size():
		await andar(pontos[i], 0.5, olhar_pra[i] if i < olhar_pra.size() else null)
		await s(0.7)


# --- 1. Visão geral -------------------------------------------------------------------------------

func _geral() -> void:
	diz("Menu inicial")
	await menu()
	await s(0.5)
	await clicar_em(_botao_texto(Dados.t("menu_novo")))
	diz("1. Quem é você: personagem, cores e nome")
	await s(1.6)
	await clicar("Pessoa_masculino")
	await s(1.2)
	var campo := raiz.find_child("NomeJogador", true, false) as LineEdit
	await clicar_em(campo.get_global_transform_with_canvas() * (campo.size / 2.0))
	campo.select_all()
	await escrever("Teo")
	await clicar("Sortear")
	await s(0.9)
	await clicar("Sortear")
	await s(1.2)
	await clicar("Avancar")
	diz("2. Que negócio abrir: cinco ramos")
	await s(1.4)
	for r in ["esportes", "geek", "roupas", "tecnologia"]:
		await clicar("Ramo_" + r)
		await s(1.7)
	await clicar("Avancar")
	diz("3. A cara da loja: nome, letreiro, cores, marca e enfeite")
	await s(1.6)
	await clicar("SugerirNome")
	await s(0.7)
	await clicar("Sortear")
	await s(1.5)
	await clicar("Sortear")
	await s(1.5)
	await clicar("DiaNoite")
	await s(1.8)
	await clicar("Avancar")
	diz("4. Como começar: montar do zero ou loja pronta")
	await s(1.2)
	await clicar("Preparo_pronta")
	await s(1.4)
	await clicar("Avancar")
	diz("Carregamento de verdade: a barra anda pelo que já foi montado")
	await esperar_loja()
	diz("A loja do Teo")
	var r2 := loja.retangulo_lote()
	await passeio([Vector3(0.6, 0, 1.6), Vector3(-1.6, 0, 2.6)], [Vector3(-3, 0.8, -1), Vector3(3, 0.8, 0)])
	loja.abrir_loja()
	diz("Abre a porta e sai pra rua")
	await s(1.6)
	await andar(loja.porta_entrada + Vector3(0, 0, -0.4), 0.4)
	await andar(loja.porta_entrada + Vector3(0, 0, 4.0), 0.6)
	await olhar(Vector3(r2.get_center().x, 1.8, r2.end.y), 40)
	diz("A fachada escolhida, na rua")
	await s(2.5)
	await olhar(j.global_position + Vector3(12, 2, 1), 50)
	diz("A cidade em volta")
	await andar(j.global_position + Vector3(7, 0, 0.0), 0.6)
	await olhar(j.global_position + Vector3(-3, 1.5, 12), 40)
	await s(2.0)


func _botao_texto(t: String) -> Vector2:
	for b: Button in get_tree().root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text == t:
			return b.get_global_transform_with_canvas() * (b.size / 2.0)
	print("NÃO DEU: texto ", t)
	return Vector2(640, 400)


# --- 2 e 3. Lojas com bancada ----------------------------------------------------------------------

func _vitrine() -> void:
	var c := loja.retangulo_lote().get_center()
	await andar(Vector3(c.x, 0, c.y + 1.6), 0.6, Vector3(-4, 0.9, c.y - 2))
	await s(0.9)
	await olhar(Vector3(4, 0.9, c.y - 2), 50)
	await s(0.6)


func _esportes() -> void:
	diz("Loja de esportes, pelo Demo & Testes")
	await demo("esportes")
	await _vitrine()
	loja.abrir_loja()
	diz("Bancada: encomendas do dia")
	var b := (loja as LojaVarejo).bancada_servico()
	Servicos.estado()["encomendas"] = {}
	await _lista(["encher_bolas", "montar_skate", "encordoar"])
	await usar(b)
	await s(1.2)
	await servico("encher_bolas", "Encher bolas: bombeia e para na faixa certa")
	await clicar("Outra")
	await s(0.8)
	await servico("montar_skate", "Montar skate: peças no lugar e parafusos no ponto")
	await clicar("Outra")
	await s(0.8)
	await servico("encordoar", "Encordoar raquete: segue o trançado")
	await clicar("Pronto")
	diz("Os fregueses na loja")
	await _vitrine()
	await _atender()


func _tecnologia() -> void:
	diz("Loja de tecnologia, pelo Demo & Testes")
	await demo("tecnologia")
	await _vitrine()
	loja.abrir_loja()
	var b := (loja as LojaVarejo).bancada_servico()
	await _lista(["testar_jogos", "limpar_pc", "montar_pc"])
	await usar(b)
	await s(1.0)
	await servico("testar_jogos", "Jogo devolvido: confere caixa, encarte e disco, e testa na TV")
	await clicar("Pronto")
	diz("Um cliente traz um console que não liga")
	await _cliente("console_nao_liga", b)
	diz("Outro quer vender um jogo usado: avalia e pechincha")
	await _cliente("jogo_usado", b)


## Encomendas de hoje na bancada (o sorteio do dia, trocado pelas que o vídeo mostra).
func _lista(ids: Array) -> void:
	var e := Servicos.estado()
	e["encomendas"] = {"dia": Jogo.dia, "ramo": Jogo.ramo, "lista": ids.map(func(id): return Servicos.criar(id, 0.0))}
	await q()


## Quem mais o sorteio do dia mandou pra bancada volta outra hora: a legenda fala de um serviço só.
func _so_o_do_video(id: String) -> void:
	for c in loja.clientes:
		if is_instance_valid(c) and c is ClienteServico and c.servico != id and c.estado != "saindo":
			c.sair("vfala_nada")


func _cliente(id: String, b: BancadaServico) -> void:
	_so_o_do_video("")
	CmdOficina.chamar(loja, id)
	var t := 0.0
	while b.esperando() == null and t < 40.0:
		_so_o_do_video(id)
		t += get_process_delta_time()
		if Engine.get_process_frames() % 20 == 0 and not loja.clientes.is_empty():
			var c: Node3D = loja.clientes[-1]
			await olhar(c.global_position + Vector3(0, 1.1, 0), 6)
		await q()
	if b.esperando() == null:
		print("NÃO DEU: cliente de ", id, " não chegou")
		return
	await usar(b)
	await s(1.6)
	await clicar("Aceitar")
	await jogar(loja._tela_aberta as TelaOficina)
	if Servicos.servico(id)["quem"] == "usado":
		await s(1.5)
		var df := loja._tela_aberta.find_child("Defeito", true, false) as Button
		if df != null and not df.disabled:
			await clicar("Defeito")
			await s(1.6)
		for k in 9:
			await clicar("Oferecer")
			await s(1.6)
			if loja._tela_aberta.find_child("Pronto", true, false) != null:
				break
			await clicar_em(_botao_texto("+25"))
			await s(0.4)
	await clicar("Pronto")
	await s(0.8)


func _atender() -> void:
	diz("Fregueses olham, provam, levam ao caixa")
	for k in 3:  # três que sabem o que querem: o vídeo mostra a compra inteira, não a espera
		loja._novo_cliente()
		var c: Node = loja.clientes[-1]
		if c is ClienteVarejo and not c is ClienteServico:
			c.f.merge({"itens": 1, "verba": 5000.0, "ajuda": false}, true)
		await s(1.2)
	var t := 0.0
	while t < 45.0:
		t += 1.0
		var vivos := loja.clientes.filter(func(c): return is_instance_valid(c))
		var no_caixa := vivos.filter(func(c): return c.estado == "caixa" and c.chegou() and c.acao(j) != "")
		if not no_caixa.is_empty():
			await _cobrar(no_caixa[0])
			return
		if not vivos.is_empty():
			await olhar((vivos[int(t) / 5 % vivos.size()] as Node3D).global_position + Vector3(0, 1.0, 0), 12)
		await s(0.6)
	print("NÃO DEU: ninguém chegou no caixa")


func _cobrar(c: ClienteVarejo) -> void:
	diz("No caixa: passa cada peça no leitor e cobra")
	await usar(c, 1.3, 1.0)
	await s(1.2)
	for i in c.sacola.size():
		await clicar("Item_%d" % i)
		await s(0.6)
	await clicar("Cobrar")
	await s(2.0)


# --- 4. Fachada e obra -----------------------------------------------------------------------------

func _obra() -> void:
	diz("Personalizar: a fachada da sua loja")
	await demo("lanchonete")
	var tf := TelaFachada.abrir(loja)
	await s(1.6)
	for k in 3:
		await clicar("Sortear", tf)
		await s(1.5)
	await clicar("ident_let_madeira", tf)
	await s(1.4)
	await clicar("DiaNoite", tf)
	await s(1.8)
	await clicar("Avancar", tf)
	await s(1.0)
	diz("Modo Obra: a planta de cima")
	loja.abrir_obra()
	await s(1.6)
	var m := loja.modo_obra
	diz("Paredes: arrasta no chão e confirma")
	await clicar("F_parede")
	await s(0.6)
	var y := m.altura()
	await arrasta_tela(m.cam.unproject_position(Vector3(-3.5, y, 3)), m.cam.unproject_position(Vector3(-0.5, y, 3)))
	await s(0.9)
	await clicar("ConfirmarPeca")
	await s(1.6)
	diz("Tinta: escolhe a cor e toca na parede")
	await clicar("F_tinta")
	await s(1.2)
	var cor := _primeiro(m._painel, 3)
	if cor != null:
		await clicar_em(cor.get_global_transform_with_canvas() * (cor.size / 2.0))
	await s(0.6)
	for x in [-3.0, -2.0, -1.0]:
		await clicar_em(m.cam.unproject_position(Vector3(x, y + 0.5, 3.06)))
		await s(0.5)
	diz("Comprar: um móvel novo, arrastado pro lugar")
	await clicar("F_comprar")
	await s(1.6)
	var peca := _primeiro(m._painel, 2, "Peca_*")
	if peca != null:
		await clicar_em(peca.get_global_transform_with_canvas() * (peca.size / 2.0))
	await s(1.2)
	if m._sel != null:
		var de := m.cam.unproject_position(m._sel.global_position)
		await arrasta_tela(de, m.cam.unproject_position(Vector3(2.6, y, 4.6)))
		await s(0.8)
		await clicar("ConfirmarPeca")
	else:
		print("NÃO DEU: comprar a peça")
	await s(1.4)
	await clicar("Sair")
	diz("De volta pra dentro da loja")
	na_loja(loja)
	await andar(Vector3(-0.5, 0, 5.0), 0.6, Vector3(-2, 0.8, 3))
	await s(2.0)


func _primeiro(onde: Node, qual: int, filtro := "*") -> Control:
	var v: Array = onde.find_children(filtro, "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled)
	return null if v.is_empty() else v[mini(qual, v.size() - 1)]


# --- 5. Mundo --------------------------------------------------------------------------------------

func _mundo() -> void:
	diz("A cidade: gente que pede ajuda, eventos e figurinhas")
	await demo("lanchonete")
	Jogo.dicas_vistas["mundo_vivo"] = true
	var mv := loja.mundo_vivo
	loja.abrir_loja()
	await s(1.8)
	await andar(loja.porta_entrada + Vector3(0, 0, -0.4), 0.4)
	await andar(loja.porta_entrada + Vector3(0, 0, 3.0), 0.6)
	mv.passo(0.25)
	var c: CoisaMissao = null
	for k: String in mv._coisas:
		if k.begins_with("oferta:") and (c == null or mv._coisas[k].global_position.distance_to(j.global_position) < c.global_position.distance_to(j.global_position)):
			c = mv._coisas[k]
	if c == null:
		print("NÃO DEU: ninguém com missão")
	else:
		await andar(c.global_position + (j.global_position - c.global_position).normalized() * 1.9, 0.4, c.global_position + Vector3(0, 1.3, 0))
		await s(0.9)
		await apertar(c, 1.2)
		await s(1.8)
		await clicar("Aceitar")
		await s(2.0)
	diz("Lista de missões e álbum de figurinhas")
	if loja.tem_tela_aberta():
		loja.fechar_tela()
	await tecla("missoes")
	await s(2.4)
	loja.fechar_tela()
	await s(0.4)
	diz("Mapa da cidade")
	await tecla("pausa")
	await s(0.9)
	await clicar_em(_botao_texto(Dados.t("pausa_mapa")))
	await s(4.0)
	loja.fechar_tela()
	diz("Evento: a feira chegou na calçada")
	mv.comecar_evento("feira")
	await s(2.5)
	var a: Variant = mv.evento.alvo() if mv.evento != null else null
	if a != null:
		await andar(a + Vector3(0.4, 0, 2.6), 0.6, a + Vector3(0, 1.0, 0))
		await s(2.5)
		mv.evento._abrir()
		await s(3.0)
		loja.fechar_tela()
	mv.terminar_evento(false)
	await s(1.0)
	diz("Figurinha escondida")
	var f := Missoes.lugar(Missoes.pontos()["figurinhas"].values()[0])
	var perto := INF
	for id in Missoes.pontos()["figurinhas"]:
		var p: Vector3 = Missoes.lugar(Missoes.pontos()["figurinhas"][id])
		if p.distance_to(j.global_position) < perto:
			perto = p.distance_to(j.global_position)
			f = p
	if perto > 14.0:
		j.global_position = f + (j.global_position - f).normalized() * 9.0 + Vector3(0, 0.2, 0)
	await olhar(f + Vector3(0, 0.7, 0))
	await andar(f, 0.6)
	await s(3.0)


# --- 6. Demo & Testes ------------------------------------------------------------------------------

func _demo() -> void:
	diz("Um botão só no menu: Demo & Testes")
	await demo("geek")
	diz("Mod Menu: só existe aqui, nunca na carreira")
	await s(0.8)
	await clicar("BotaoMods")
	await s(1.6)
	for cat in ["economia", "minigames", "npcs", "eventos"]:
		await clicar("Cat_" + cat)
		await s(1.1)
	await clicar("Cat_economia")
	await s(0.5)
	await clicar("Cmd_cem_mil")
	await s(1.3)
	diz("Buscar um comando")
	var busca := loja._tela_aberta.find_child("Busca", true, false) as LineEdit
	await clicar_em(busca.get_global_transform_with_canvas() * (busca.size / 2.0))
	await escrever("encher")
	await s(1.2)
	await clicar("Cmd_encher")
	await s(1.0)
	if loja.tem_tela_aberta():
		loja.fechar_tela()
	await _vitrine()
	diz("Treinar um minijogo direto do menu")
	await clicar("BotaoMods")
	await s(0.8)
	await clicar("Cat_minigames")
	await s(0.7)
	await clicar("Cmd_servico")
	await s(1.2)
	var op := _primeiro((loja._tela_aberta as TelaMods)._grade, 1)
	await clicar_em(op.get_global_transform_with_canvas() * (op.size / 2.0))
	await s(0.8)
	if loja._tela_aberta is TelaOficina:
		await jogar(loja._tela_aberta)
		await clicar("Pronto")
	else:
		print("NÃO DEU: treinar serviço")
	diz("Trocar de ramo na hora")
	await clicar("BotaoMods")
	await s(0.7)
	await clicar("Cat_negocios")
	await s(0.7)
	await clicar("Cmd_ramo")
	await s(1.0)
	var antiga := loja.get_instance_id()
	await clicar_em(_botao_texto(Negocio.de("roupas").nome()))
	diz("Loja de roupas")
	while is_instance_id_valid(antiga):
		await q()
	var nova: Array = []
	while nova.is_empty() or (nova[0] as Loja).jogador == null or (nova[0] as Loja).jogador.bloqueado or not get_tree().root.find_children("*", "Viagem", false, false).is_empty():
		await q()
		nova = raiz.get_children().filter(func(x): return x is Loja)
	await s(2.0)
	na_loja(nova[0])
	await s(1.0)
	await _vitrine()


# --- 7. Cozinha ------------------------------------------------------------------------------------

func _cozinha() -> void:
	diz("A cozinha: pizza feita à mão")
	await demo("lanchonete")
	var bp := loja.bancada_pizza
	bp.descartar()
	await usar(bp)
	await s(0.8)
	robo.tela = loja._tela_aberta
	robo._pos = _pos
	diz("Abrir a massa: puxa a beirada até o anel")
	await _fez(await robo.por("massa"))
	diz("Espalhar o molho: aparece onde a colher passa")
	await _fez(await robo.por("molho_tomate"))
	diz("Jogar o queijo")
	await _fez(await robo.por("queijo"))
	diz("Coberturas: a faquinha pica sozinha")
	for ing in ["calabresa", "calabresa", "cebola", "azeitona"]:
		await _fez(await robo.por(ing))
	await s(0.6)
	diz("Na pá, direto pro forno")
	await clicar_no((loja._tela_aberta as TelaPizza)._bt_forno)
	await s(0.8)
	if loja.tem_tela_aberta():
		loja.fechar_tela()
	var forno := loja.forno_pizza
	await usar(forno, 1.3, 1.0)
	var t := 0.0
	diz("Assando: tira no ponto")
	while not forno.pizzas.is_empty() and forno.ponto(forno.pizzas[0]) != "pronto" and t < 40.0:
		t += get_process_delta_time()
		await q()
	await s(0.5)
	await apertar(forno, 1.0)
	await s(0.6)
	await usar(bp)
	await s(0.9)
	robo.tela = loja._tela_aberta
	robo._pos = _pos
	diz("Orégano e corte em 8")
	await clicar_no((loja._tela_aberta as TelaPizza)._bt_oregano)
	await s(1.4)
	await robo.cortar(8)
	await s(0.6)
	diz("Leva na pá até o suporte, sem deixar escorregar")
	await robo.servir()
	await s(1.0)
	diz("Pronta pra mesa")
	await olhar(j.global_position + j.global_basis * Vector3(0.5, 1.0, -2.5), 40)
	await s(2.5)


func clicar_no(b: Control) -> void:
	await clicar_em(b.get_global_transform_with_canvas() * (b.size / 2.0))


func _fez(deu: bool) -> void:
	if not deu:
		print("NÃO DEU: ", robo.falhou)
		robo.falhou = ""
	await s(0.5)
