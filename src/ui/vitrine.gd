class_name Vitrine
extends SubViewport
## Palquinho 3D de catálogo (estilo Sims/House Flipper): mostra uma peça na diagonal, de frente,
## de lado e um pouco de cima. Serve pras miniaturas dos cards (foto tirada uma vez e guardada) e pro
## painel de detalhe (a peça girando; arrastar com o mouse/dedo gira na mão).

## Fotos já tiradas: id -> Texture2D. Fica entre aberturas do computador (tirar foto custa).
static var fotos: Dictionary = {}
const LIMITE_FOTOS := 192  # cerca de 64 MiB em RGBA8 com mipmaps de 256²


static func guardar(id: String, tex: Texture2D) -> void:
	# Os cartões abertos continuam donos das suas texturas até a tela fechar.
	if fotos.size() >= LIMITE_FOTOS and not fotos.has(id):
		fotos.erase(fotos.keys()[0])
	fotos[id] = tex

const DIRECAO := Vector3(0.95, 0.75, 1.25)  # de frente-direita, um pouco de cima (frente da peça = +z)
const FOV := 24.0

var direcao := DIRECAO
var folga := 1.02
var girando := false
var velocidade_giro := 0.6
var _palco: Node3D
var _camera: Camera3D
var _peca: Node3D
var _id := ""
var _arrastando := false
var _fila: Array[String] = []
var _tirando := false


func _init(tamanho_px := Vector2i(256, 256)) -> void:
	size = tamanho_px
	own_world_3d = true
	transparent_bg = true
	msaa_3d = mini(Viewport.MSAA_4X, Graficos.msaa()) as Viewport.MSAA
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_palco = Node3D.new()
	add_child(_palco)
	_camera = Camera3D.new()
	_camera.fov = FOV
	add_child(_camera)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FFF1DE")
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	amb.environment = env
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.light_energy = 1.1
	sol.light_color = Color("#FFF4E2")
	add_child(sol)
	sol.rotation_degrees = Vector3(-50, 35, 0)
	var contra := DirectionalLight3D.new()  # luz de recorte por trás, pra peça escura não sumir
	contra.light_energy = 0.35
	contra.light_color = Color("#BFD4FF")
	add_child(contra)
	contra.rotation_degrees = Vector3(-25, 200, 0)


## Foto de roupa: quase de frente, mais perto e com menos luz (branco não estoura no cartão claro).
func de_perto() -> void:
	direcao = Vector3(0.38, 0.30, 1.25)
	folga = 0.80
	for n in get_children():
		if n is DirectionalLight3D:
			(n as DirectionalLight3D).light_energy *= 0.72
		elif n is WorldEnvironment:
			(n as WorldEnvironment).environment.ambient_light_energy = 0.52


## O mesmo visual que a peça tem na loja (modelo, escala, ladrilho), sem colisão nem luz.
static func modelo_peca(id: String) -> Node3D:
	if id.begins_with("prod:"):  # produto de loja de prateleira, na cor pedida
		return ModeloMercadoria.da_foto(id)
	if id.begins_with("roupa:"):  # peça do guarda-roupa
		return GuardaRoupa.da_foto(id.trim_prefix("roupa:"))
	if id.begins_with("traje:"):  # peça do provador: "traje:<id>:<tom>"
		var q := id.split(":")
		return Traje.solta(q[1], int(q[2]))
	if id.begins_with("mentor:"):
		return MentorLoja.da_foto(id.trim_prefix("mentor:"))
	if id.begins_with("rob:"):  # peça de robô
		return ModeloRobo.so_a_peca(id.trim_prefix("rob:"))
	if Televisao.eh(id):
		return Televisao.desenho(id)
	if id == "cabideiro":
		return Cabideiro.desenho()
	if Ferramentas.MEDIDA.has(id):
		return Ferramentas.modelo(id)  # foto das ferramentas na aba Melhorias
	if DecoracaoImperio.eh_daqui(id):
		return DecoracaoImperio.desenho(id)
	if PecaSeguranca.eh_daqui(id):
		return PecaSeguranca.desenho(id)
	if EstacaoEmbalagem.eh_daqui(id):
		return EstacaoEmbalagem.desenho(id)
	var cat := Dados.peca(id)
	var t: Array = cat.get("tamanho", [1, 1, 1])
	var tamanho := Vector3(float(t[0]), float(t[1]), float(t[2]))
	match id:
		"escada": return Escada._desenho(tamanho.x, tamanho.y, tamanho.z, atan2(tamanho.y, tamanho.z), Vector2(tamanho.y, tamanho.z).length())
		"elevador": return Elevador.previa(tamanho)
		"placa_funcionamento": return PlacaFuncionamento.desenho()
		"lixeira_praia": return ModelosPraia.peca(id)
	var opcoes := {}
	if cat.has("cor"):
		opcoes["cor"] = Color(str(cat["cor"]))
	if cat.has("escala"):
		var e: Array = cat["escala"]
		opcoes["escala"] = Vector3(e[0], e[1], e[2])
	if cat.has("esconder"):
		opcoes["esconder"] = cat["esconder"]
	var v: Node3D = null
	if cat.has("porta"):
		return PortaParede.desenhar(id, {"ladrilho": str(cat.get("ladrilho", ""))}, tamanho)
	if cat.has("ladrilho"):
		v = Visuais.ladrilhar("construcao", str(cat["ladrilho"]), tamanho)
	if v == null:
		v = Visuais.modelo(str(cat.get("categoria", "loja")), str(cat.get("modelo", id)), Jogo.ramo, tamanho, opcoes)
		if v.name != "Placeholder" and opcoes.has("escala"):
			v.scale = opcoes["escala"]
	return v


## Caixa que envolve tudo que aparece do nó (em coordenadas do nó).
static func caixa_de(no: Node3D) -> AABB:
	if no.has_meta("enquadra"):
		return no.get_meta("enquadra")
	var total := AABB()
	var achou := false
	for g in no.find_children("*", "VisualInstance3D", true, false):
		var vi := g as VisualInstance3D
		var caixa := _xf_relativo(vi, no) * vi.get_aabb()
		total = total.merge(caixa) if achou else caixa
		achou = true
	return total if achou else AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)


static func _xf_relativo(filho: Node3D, raiz: Node3D) -> Transform3D:
	var xf := Transform3D()
	var n: Node = filho
	while n != null and n != raiz:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


## Põe a peça no palco, centrada, e afasta a câmera até caber inteira.
func mostrar(id: String) -> void:
	if _peca != null:
		_peca.queue_free()
		_peca = null
	_id = id
	_palco.rotation = Vector3.ZERO
	if id == "":
		return
	mostrar_no(Vitrine.modelo_peca(id))


## Mesma coisa, com um modelo qualquer já montado (a vitrine passa a ser dona dele).
func mostrar_no(no: Node3D) -> void:
	if _peca != null and _peca != no:
		_peca.queue_free()
	_peca = no
	_palco.rotation = Vector3.ZERO
	_palco.add_child(_peca)
	var caixa := Vitrine.caixa_de(_peca)
	_peca.position = -caixa.get_center()
	var porta := bool(Dados.peca(_id).get("obra", false)) and _id != ""
	# porta e janela: quase de frente (é uma chapa: de lado não se vê o modelo) e o quadro só da altura dela
	var raio := maxf(caixa.size.y * 0.5 if porta else caixa.size.length() * 0.5, 0.15)
	var dist := raio / sin(deg_to_rad(FOV * 0.5)) * folga
	_camera.position = (Vector3(0.42, 0.18, 1.5) if porta else direcao).normalized() * dist
	_camera.near = maxf(dist - raio * 2.0, 0.02)
	_camera.far = dist + raio * 2.0
	_camera.look_at(Vector3.ZERO)


func _process(delta: float) -> void:
	if girando and not _arrastando:
		_palco.rotation.y += velocidade_giro * delta


## Arrastar na horizontal gira a peça (chamado pelo controle que mostra a vitrine).
func arrastar(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		_arrastando = evento.pressed
	elif evento is InputEventScreenTouch:
		_arrastando = evento.pressed
	elif (evento is InputEventMouseMotion and _arrastando) or evento is InputEventScreenDrag:
		_palco.rotation.y += evento.relative.x * 0.012


# --- Miniaturas ------------------------------------------------------------------

signal foto_pronta(id: String, textura: Texture2D)


## Enfileira fotos que ainda não existem; vai tirando uma por vez e avisa por foto_pronta.
func fotografar(ids: Array) -> void:
	for id in ids:
		if not fotos.has(id) and not _fila.has(id):
			_fila.append(id)
	if not _tirando:
		_tirar_proxima()


func _tirar_proxima() -> void:
	_tirando = true
	while not _fila.is_empty() and is_inside_tree():
		var id: String = _fila.pop_front()
		mostrar(id)
		# dois quadros: um pra montar, outro pra desenhar
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			break
		var img := get_texture().get_image()
		if img == null or img.is_empty():
			continue  # sem placa de vídeo (testes headless): fica o ícone padrão
		img.generate_mipmaps()
		var tex := ImageTexture.create_from_image(img)
		guardar(id, tex)
		foto_pronta.emit(id, tex)
	_tirando = false
