extends Node
## Grava as cenas do trailer, do jogo rodando de verdade: cada cena vira uma pasta de quadros, e o corte com a música é fora daqui.
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --fixed-fps 60 --resolution 1920x1080 --rendering-method gl_compatibility \
##   res://tests/trailer.tscn -- <pasta> <cena> [ensaio]
## "ensaio" só tira três fotos de cada tomada, pra acertar a câmera. Quem joga as telas é o mesmo robô dos testes, com mouse de verdade.

const NOITE := 0.97

var pasta := ""
var ensaio := false
var l: Loja
var cam: Camera3D
var mao: TextureRect
var _pos := Vector2(640, 380)
var _mostra_mao := false
var _usados := {}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0]
	ensaio = a.has("ensaio")
	RenderingServer.render_loop_enabled = false
	Jogo.caminho_save = "user://trailer_%d.json" % OS.get_process_id()
	Laboratorio.save = "user://trailer_lab_%d.json" % OS.get_process_id()
	Dados.arquivo_opcoes = "user://trailer_%d.cfg" % OS.get_process_id()
	Dados.definir_idioma("pt", false)
	Dados.config["tutorial"] = false
	VidaCidade.semente = 7
	Graficos.detalhe.ligado = false
	Graficos.definir("ultra", false)
	if a.size() > 2 and not ensaio:  # só os quadros que o corte usa (json: cena -> lista); sem placa de vídeo cada um custa caro
		_usados = JSON.parse_string(FileAccess.get_file_as_string(a[2]))
	seed(7)
	_criar_mao()
	await call("_" + a[1])
	get_tree().quit()


# --- Gravar ---------------------------------------------------------------------------------------

## `dur` segundos de vídeo a 30 quadros. `mexe` recebe de 0 a 1. `salta`: 2 é o tempo normal, mais que isso acelera.
func gravar(nome: String, dur: float, mexe := Callable(), salta := 2) -> void:
	var n := int(dur * 30.0)
	DirAccess.make_dir_recursive_absolute("%s/%s" % [pasta, nome])
	for i in n:
		if i % 10 == 0:
			_sem_pinos()
		var vale: bool = i in [0, n / 2, n - 1] if ensaio else (_usados.is_empty() or _usados.get(nome, []).has(float(i)))
		for k in salta:
			if k == salta - 1 and vale:
				RenderingServer.render_loop_enabled = true
			if l != null and l.mundo_vivo != null:  # sem os pinos de missão
				for c: Node3D in l.mundo_vivo._coisas.values():
					c.visible = false
			if mexe.is_valid():
				mexe.call((i + float(k) / salta) / n)
			await get_tree().process_frame
		if vale:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s/%04d.jpg" % [pasta, nome, i], 0.95)
			RenderingServer.render_loop_enabled = false
	print("TOMADA ", nome, " ", n)


func viver(s: float) -> void:
	for k in int(s * 60.0):
		await get_tree().process_frame


## Câmera que vai de um ponto a outro olhando de um alvo a outro, macia nas pontas.
func voo(de: Vector3, ate: Vector3, olha: Vector3, olha2: Vector3, fov := 50.0, fov2 := -1.0) -> Callable:
	return func(k: float):
		var s := lerpf(k, smoothstep(0.0, 1.0, k), 0.55)
		cam.fov = lerpf(fov, fov2 if fov2 > 0.0 else fov, s)
		cam.look_at_from_position(de.lerp(ate, s), olha.lerp(olha2, s))
		cam.current = true


# --- Preparar -------------------------------------------------------------------------------------

func loja(ramo: String, hora := 0.35, planta := -1, cidade := true, cargos := []) -> void:
	if l != null:
		l.queue_free()
		await viver(0.2)
	Dados.config["cidade"] = {"ligada": cidade, "perto": 170.0}
	Laboratorio.comecar(ramo)
	if planta >= 0:
		Jogo.layout["pecas"] = (Dados.layout_inicial(ramo)["plantas"][planta] as Array).duplicate(true)
		Jogo.layout["ampliacao"] = planta
	Jogo.dia = 5  # nos três primeiros dias entra pouca gente
	if ramo == "lanchonete":  # mais mesas que as da planta de começo: é a loja de quem já cresceu
		for m: Vector2 in [Vector2(-5.9, 3.4), Vector2(-5.9, 5.7), Vector2(-3.1, 5.7), Vector2(6.1, 3.4), Vector2(6.1, 5.7)]:
			for x in [["mesa", 0.0, 0], ["cadeira_madeira", -0.85, 90], ["cadeira_madeira", 0.85, -90]]:
				(Jogo.layout["pecas"] as Array).append({"id": x[0], "pos": [m.x + x[1], 0, m.y], "giro": x[2]})
		for x in [["planta_vaso", 7.0, 0.9, 0], ["planta_grande", -6.8, 1.0, 0], ["tapete_listrado", 0.0, 5.9, 0]]:
			(Jogo.layout["pecas"] as Array).append({"id": x[0], "pos": [x[1], 0, x[2]], "giro": x[3]})
	equipe(cargos)
	l = Negocio.nova_loja()
	add_child(l)
	for k in 900:
		await get_tree().process_frame
		if l.pronta and (not cidade or (l.cidade != null and is_instance_valid(l.cidade))):
			break
	await viver(1.0)
	l.ui.visible = false
	if l.mundo_vivo != null:  # os pinos de missão
		l.mundo_vivo.visible = false
		l.mundo_vivo.process_mode = Node.PROCESS_MODE_DISABLED
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 700
	cam.fov = 50
	l.add_child(cam)
	l.tempo_dia = hora * Ritmo.duracao_dia()


## A equipe do ramo, pra loja andar sozinha.
func equipe(cargos: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for f: String in cargos:
		Jogo.contratar(Jogo.gerar_candidato(rng, f))


## Abre e deixa o povo chegar, com os fregueses vindo mais depressa.
func encher(quantos: int, s := 70.0) -> void:
	l.abrir_loja()
	var t := 0.0
	var hora := l.tempo_dia
	while t < s and l.clientes.size() < quantos:
		l._proximo_cliente = minf(l._proximo_cliente, 1.2)
		l.tempo_dia = hora
		await get_tree().process_frame
		t += 1.0 / 60.0
	await viver(6.0)
	if l.tem_tela_aberta():
		l.fechar_tela()
	l.tempo_dia = hora
	print("fregueses: ", l.clientes.size())


func esconder_jogador() -> void:
	l.camera_jogo.process_mode = Node.PROCESS_MODE_DISABLED
	l.jogador.global_position = Vector3(0, -40, 0)
	l.jogador.process_mode = Node.PROCESS_MODE_DISABLED
	l.jogador.visible = false


func no_mapa(x: float, z: float, y: float) -> Vector3:
	return MapaCidade.para_o_mundo(Vector2(x, z), l, y)


func _criar_mao() -> void:
	var c := CanvasLayer.new()
	c.layer = 120
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(c)
	mao = TextureRect.new()
	mao.texture = Visuais.icone("mao_gesto")
	mao.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mao.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mao.size = Vector2(60, 60)
	mao.pivot_offset = Vector2(22, 7)
	mao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mao.visible = false
	c.add_child(mao)


func _input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_pos = e.position
		if e is InputEventMouseButton:
			mao.scale = Vector2.ONE * (0.82 if e.pressed else 1.0)


func _process(_d: float) -> void:
	mao.visible = _mostra_mao
	mao.position = mao.position.lerp(_pos - Vector2(22, 7), 0.5)


# --- Cenas ----------------------------------------------------------------------------------------

## O bairro de cima, a fachada e o salão cheio.
func _bairro() -> void:
	await loja("lanchonete", 0.06, -1, true, ["cozinheiro", "atendente", "garcom"])
	esconder_jogador()
	await viver(8.0)
	await gravar("bairro", 4.6, voo(Vector3(62, 46, 96), Vector3(26, 20, 52), Vector3(-30, 0, 0), Vector3(-4, 1, 6), 46))
	l.tempo_dia = 0.1 * Ritmo.duracao_dia()
	var p := l.porta_entrada
	var anda := voo(p + Vector3(9, 2.4, 13), p + Vector3(1.2, 2.7, 6.0), p + Vector3(-1, 2.0, -2), p + Vector3(-0.2, 1.7, -3), 46)
	await gravar("fachada", 4.6, func(k: float):
		anda.call(k)
		if k > 0.45 and Jogo.fase != "aberta":
			l.abrir_loja())  # a porta de enrolar sobe na frente da câmera
	await encher(9, 150.0)
	for x in l.clientes:
		print("  ", x.modelo_id(), " ", x.global_position, " ", x.estado if "estado" in x else "")
	print("  lote ", l.retangulo_lote(), " chapa ", l.chapa.global_position, " porta ", l.porta_entrada, " pedido ", l.ponto_pedido, " frente ", l.frente_balcao)
	await gravar("cheia", 4.6, voo(Vector3(-0.2, 2.75, 6.6), Vector3(1.6, 2.6, 6.6), Vector3(-4.0, 0.5, 1.8), Vector3(-1.6, 0.7, 0.6), 66))
	await gravar("balcao", 2.4, voo(Vector3(-4.6, 1.75, 3.0), Vector3(-4.2, 1.6, 2.8), Vector3(-1.6, 1.0, 0), Vector3(-1.2, 1.05, 0), 48))
	var ch := l.chapa.global_position
	await gravar("cozinha", 2.4, voo(ch + Vector3(1.9, 1.9, 2.5), ch + Vector3(1.3, 1.6, 2.1), ch + Vector3(-0.3, 0.8, 0), ch + Vector3(-0.3, 0.85, 0), 48))
	for x in l.clientes:  # alguém sozinho na mesa, de frente
		if not (x is Cliente and x.sentado):
			continue
		var m: Vector3 = x.global_position
		var so: bool = not l.clientes.any(func(y) -> bool: return y != x and y.global_position.distance_to(m) < 2.0)
		for tx: float in [-5.9, -3.1, 3.3, 6.1]:
			if so and absf(tx - m.x) < 1.0:
				var d := signf(tx - m.x)
				await gravar("fregues", 2.4, voo(m + Vector3(d * 2.3, 1.45, 0.9), m + Vector3(d * 2.0, 1.3, 0.5), m + Vector3(0, 0.95, 0), m + Vector3(0, 1.0, 0), 44))
				return


## A pizza na mão, do começo ao corte.
func _pizza() -> void:
	await loja("lanchonete", 0.35, -1, false)
	var robo := RoboPizza.new()
	robo.ritmo = 0.8
	add_child(robo)
	l.ui.visible = true
	l.hud.visible = true
	l.bancada_pizza.descartar()
	l.bancada_pizza.interagir(l.jogador)
	await viver(1.0)
	robo.tela = l._tela_aberta
	_mostra_mao = true
	var vez := [0]
	var jogar := func():
		await robo.por("massa")
		vez[0] = 1
		await robo.por("molho_tomate")
		vez[0] = 2
		for i in ["queijo", "calabresa", "calabresa", "cebola", "azeitona"]:
			await robo.por(i)
		vez[0] = 3
	jogar.call()
	for n in ["massa", "molho", "recheio"]:
		await gravar("pizza_" + n, 7.5 if n == "molho" else 4.4, Callable(), 3)
		var i: int = ["massa", "molho", "recheio"].find(n)
		while vez[0] <= i:
			await get_tree().process_frame


## A moto: de lado na avenida, no grau e por trás.
func _moto() -> void:
	await loja("lanchonete", 0.72)
	var j := l.jogador
	var m: MotoJogador = l.moto
	l.camera_jogo.trocar("inclinada")
	j.global_position = m.global_position + Vector3(0.8, 0.1, 0)
	m.interagir(j)
	await viver(1.2)
	l.camera_jogo.process_mode = Node.PROCESS_MODE_DISABLED
	cam.current = true
	var largada := func():
		m._zerar()
		j.global_position = Vector3(-34.0, 0.1, 14.8)
		j.rotation.y = -PI / 2.0
		Input.action_press("mover_frente")
	largada.call()
	await viver(0.7)
	await gravar("moto_lado", 2.6, func(k):
		cam.fov = 44
		cam.look_at_from_position(j.global_transform * Vector3(lerpf(-3.4, -2.6, k), lerpf(0.7, 1.2, k), lerpf(-1.8, 1.2, k)), j.global_transform * Vector3(0, 0.8, -0.1)))
	largada.call()
	await viver(0.9)
	await gravar("moto_grau", 2.6, func(k):
		m.grau.ativo = k > 0.08 and k < 0.95
		m.grau.caindo = false
		m.grau._vel = 0.0
		m.grau.angulo = deg_to_rad(44.0) * smoothstep(0.08, 0.35, k)
		cam.fov = 42
		cam.look_at_from_position(j.global_transform * Vector3(lerpf(2.6, 3.4, k), 0.55, lerpf(-2.2, -0.4, k)), j.global_transform * Vector3(0, 0.95, 0)))
	largada.call()
	await viver(0.5)
	await gravar("moto_tras", 2.6, func(k):
		cam.fov = lerpf(50, 62, k)
		cam.look_at_from_position(j.global_transform * Vector3(0.5, 1.9, 4.2), j.global_transform * Vector3(0, 0.9, -4)))
	Input.action_release("mover_frente")


## A praia: o quiosque, o pôr do sol e os fogos.
func _praia() -> void:
	await loja("quiosque", 0.4)
	esconder_jogador()
	await encher(6)
	await gravar("praia", 4.6, voo(Vector3(9.5, 3.6, 13.5), Vector3(4.0, 2.6, 9.5), Vector3(-0.5, 1.0, 0), Vector3(-0.3, 1.1, 0), 50))
	await gravar("mar", 4.6, voo(Vector3(4.5, 2.0, 3.5), Vector3(3.0, 3.6, 8.0), Vector3(-6, 0.6, 40), Vector3(-8, 0.4, 60), 56))
	l.tempo_dia = 0.86 * Ritmo.duracao_dia()
	await viver(3.0)
	await gravar("por_do_sol", 5.0, voo(Vector3(11, 1.7, -2.0), Vector3(9, 2.6, -4.0), Vector3(-3, 1.4, 11), Vector3(-3, 2.2, 12), 54))
	l.set_process(false)
	l.tempo_dia = Ritmo.duracao_dia() * NOITE
	l.ceu.definir_hora(l.hora_atual())
	var f := l.find_child("QueimaFogos", true, false) as QueimaFogos
	if f != null:
		f.set_process(false)
		f.ano = 2027
	var ceu := voo(Vector3(4, 1.8, 7), Vector3(2, 2.4, 11), Vector3(32, 38, 150), Vector3(32, 46, 150), 58)
	var o: Vector3 = (l.cidade as Node3D).global_transform.affine_inverse().origin
	var ja := [-1]
	await gravar("fogos", 5.0, func(k: float):
		ceu.call(k)
		if f != null:
			f._espera = 99.0
			f._process(1.0 / 60.0)
		var n := int(k * 6.0)
		if f != null and n > ja[0]:
			ja[0] = n
			for i in 3:
				var q := (n * 2 + i) % 5
				f._soltar(f._bocas[(n * 3 + i) % f._bocas.size()], QueimaFogos.figura(["bola", "anel", "bola", "coracao", "bola"][q]),
						Vector3(o.x + (i - 1) * 55.0 + n * 9.0 - 25.0, 52.0 + (q * 37 + n * 11) % 34, -170), 32.0, 2.6, q == 3, i * 0.18))

func _cabelo() -> void:
	await loja("salao", 0.4, 2)
	var robo := RoboOficina.new()
	add_child(robo)
	await _servico_cabelo(robo, "corte_cabelo", "cliente_normal_4", 4, "corte", 4.6, 5)
	await _servico_cabelo(robo, "coloracao", "cliente_normal_9", 2, "tinta", 4.6, 6)


func _servico_cabelo(robo: RoboOficina, id: String, modelo: String, semente: int, nome: String, dur: float, salta: int) -> void:
	Servicos.estado()["feitos"] = {"corte_cabelo": 30}
	var b: BancadaServico = (l as LojaVarejo).bancada_servico(id)
	var corpo := Visuais.modelo("personagem", modelo, "", Vector3(0.6, 1.6, 0.6))
	var ped := PedidoCabelo.novo(id, corpo, modelo, semente)
	corpo.free()
	l.ui.visible = true
	l.hud.visible = true
	var t := b.abrir(null, Servicos.criar(id))
	await robo.q(2)
	t.cabelo.sair()
	t.trabalho["cabelo"] = ped
	t.cabelo = PalcoCabelo.new()
	t.cabelo.iniciar(t, b, ped, t._camera, null)
	robo.tela = t
	await robo.espera(1.2)
	var r := RoboCabelo.new(robo, t.cabelo)
	_mostra_mao = true
	var vivo := [true]
	var jogar := func():
		while vivo[0] and r.vivo():
			var f := PedidoCabelo.falta(t.cabelo.cabelo, ped)
			if f.is_empty():
				break
			if f["ferramenta"] != t.cabelo.ferramenta:
				await r.clicar(t.cabelo._botoes[f["ferramenta"]])
			await r.passo()
		vivo[0] = false
	jogar.call()
	while vivo[0] and t.cabelo.ferramenta == "pente":  # desembaraçar fica de fora
		await get_tree().process_frame
	await gravar("cabelo_" + nome, dur, Callable(), salta)
	vivo[0] = false
	await robo.espera(0.5)
	l.fechar_tela()
	await robo.q(10)


## O caminhão dos Correios: a encomenda grande no carrinho, a cabine e a avenida.
func _caminhao() -> void:
	await loja("correios", 0.45)
	var j := l.jogador
	var van: VanCorreio = l.van
	for id in ["geladeira", "sofa", "piano"]:
		var v := Correio.receber(Correio.sortear(l._rng, id, "bairro"))
		l.por_no_balcao(v, null)
		v.merge({"etapa": "pronto", "selo": "bairro", "protege": 1.0, "cinta": 1.0, "engradado": Volume.engrada(v), "solto": Volume.desmonta(v),
			"postos": range((Volume.item(v)["pontos"] as Array).size())}, true)
		if id != "piano":
			van.carregar({"tipo": "volume", "id": v["id"]})
	await viver(0.5)
	van.dirigir(j)
	await viver(1.2)
	var c: MotoJogador = van.caminhao
	l.camera_jogo.process_mode = Node.PROCESS_MODE_DISABLED
	var largada := func():
		j.global_position = Vector3(-38.0, 0.1, 14.8)
		j.rotation.y = -PI / 2.0
		Input.action_press("mover_frente")
	largada.call()
	await viver(1.2)
	await gravar("caminhao_lado", 3.0, func(k: float):
		cam.fov = 48
		cam.current = true
		cam.look_at_from_position(j.global_transform * Vector3(lerpf(6.4, 5.0, k), lerpf(1.2, 2.2, k), lerpf(-6.5, -1.5, k)), j.global_transform * Vector3(0, 1.3, 0.4)))
	largada.call()
	await viver(0.8)
	await gravar("caminhao_tras", 3.0, func(k: float):
		cam.fov = 58
		cam.look_at_from_position(j.global_transform * Vector3(1.4, 3.6, 9.0), j.global_transform * Vector3(0, 1.2, -6)))
	Input.action_release("mover_frente")


## Proteger o sofá e engradar o piano, na calçada dos Correios.
func _volumes() -> void:
	await loja("correios", 0.4)
	var robo := RoboOficina.new()
	add_child(robo)
	_mostra_mao = true
	for caso in [["sofa", "proteger", {}], ["piano", "engradado", {"postos": [0, 1, 2, 3], "protege": 1.0}]]:
		var v := Correio.receber(Correio.sortear(l._rng, caso[0], "bairro"))
		l.por_no_balcao(v, null)
		v.merge(caso[2], true)
		await viver(0.2)
		l.ui.visible = true
		l.preparar_volume(v)
		var t := l._tela_aberta as TelaCorreio
		robo.tela = t
		t.fez.merge({"avaliado": true}.merged(caso[2]), true)
		t.palco.sair()
		t.palco = null
		t.passos = [caso[1]]
		t._seguir()
		await viver(0.8)
		var vivo := [true]
		var jogar := func():
			var m: MiniVolume = t.palco.mini
			while vivo[0] and is_instance_valid(m) and not m.terminou:
				await robo._jogada(m)
				await get_tree().process_frame
		jogar.call()
		await gravar("volume_" + caso[0], 4.4, Callable(), 2 if caso[0] == "sofa" else 3)
		vivo[0] = false
		await viver(0.5)
		l.fechar_tela()
		Correio.tirar(v)
		await viver(0.5)


## Unha por unha: a francesinha e a decorada, com o robô da manicure.
func _unhas() -> void:
	await loja("salao", 0.4, -1, false)
	var robo := RoboOficina.new()
	add_child(robo)
	for caso in [["unha_gel", 3, "gel"], ["unha_de_noiva", 2, "noiva"]]:
		Servicos.estado()["feitos"] = {"manicure": 0}
		var t := Servicos.criar(caso[0], 0.0)
		t["unhas"] = PedidoUnhas.avulso(caso[0], caso[1])
		var b: BancadaServico = (l as LojaVarejo).bancada_servico("corte_cabelo")
		l.ui.visible = true
		var tela := b.abrir(null, t)
		robo.tela = tela
		var p := tela.unhas
		var r := RoboUnhas.new(robo, p)
		await robo.q(60)
		_mostra_mao = true
		var vivo := [true]
		var jogar := func():
			while vivo[0] and r.vivo():
				if r.falta().is_empty():
					break
				await r.passo()
			vivo[0] = false
		jogar.call()
		await gravar("unhas_%s" % caso[2], 9.0, Callable(), 5)
		vivo[0] = false
		await robo.q(40)
		l.fechar_tela()
		await robo.q(10)


## Uma volta em cada loja de prateleira, com gente dentro.
func _vitrines() -> void:
	for r in ["esportes", "tecnologia", "geek", "roupas", "salao", "correios"]:
		await loja(r, 0.4, 2 if r == "salao" else -1, false, ["vendedor", "caixa", "repositor"])
		esconder_jogador()
		await encher(6, 60.0)
		var q := l.retangulo_lote()
		var p := l.porta_entrada
		print("  ", r, " lote ", q, " porta ", p)
		await gravar("loja_" + r, 2.6, voo(p + Vector3(1.9, 2.75, -0.5), p + Vector3(-0.6, 2.6, -0.5), Vector3(q.position.x + q.size.x * 0.35, -0.7, q.position.y + 2.0), Vector3(q.position.x + q.size.x * 0.5, -0.5, q.position.y + 2.0), 60))


## O bairro de noite, pra fechar.
func _noite() -> void:
	await loja("lanchonete", NOITE)
	esconder_jogador()
	await viver(6.0)
	var p := l.porta_entrada
	await gravar("noite", 9.0, voo(p + Vector3(1.6, 1.8, 6.5), p + Vector3(9, 11.0, 27), p + Vector3(-0.6, 1.8, -2), p + Vector3(-3, 1.0, -4), 48))


## Os pinos do mapa (missão, casa, guia) são do jogo, não da paisagem.
func _sem_pinos() -> void:
	for s: Sprite3D in get_tree().root.find_children("*", "Sprite3D", true, false):
		if s.texture != null and (s.no_depth_test or s.fixed_size or "pino" in s.texture.resource_path):
			s.modulate.a = 0.0
