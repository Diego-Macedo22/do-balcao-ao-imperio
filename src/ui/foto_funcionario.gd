class_name FotoFuncionario
extends SubViewport
## Fotógrafo das cartas de funcionário: monta o boneco vestido (Funcionario.montar_corpo) num palquinho fora da
## tela e tira o retrato, um por vez. A foto fica guardada pelo id da pessoa.

static var fotos: Dictionary = {}  # id -> Texture2D

const TAM := Vector2i(360, 400)

var _palco: Node3D
var _fila: Array = []  # [dados, TextureRect]
var _tirando := false


func _init() -> void:
	size = TAM
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_palco = Node3D.new()
	add_child(_palco)
	var cam := Camera3D.new()
	cam.fov = 24.0
	cam.position = Vector3(0.0, 1.02, 3.05) * Visuais.ESCALA_PERSONAGEM
	cam.rotation.x = -0.03
	add_child(cam)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-38, 32, 0)
	sol.light_energy = 1.0
	sol.light_color = Color("#FFF4E2")
	add_child(sol)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFEBD6")
	amb.environment.ambient_light_energy = 0.8
	add_child(amb)


## Põe o retrato em `alvo` agora (se já tem) ou quando ficar pronto.
func por(d: Dictionary, alvo: TextureRect) -> void:
	var id := str(d.get("id", ""))
	if fotos.has(id):
		alvo.texture = fotos[id]
		return
	_fila.append([d, alvo])
	if not _tirando:
		_tirar()


func _tirar() -> void:
	_tirando = true
	while not _fila.is_empty() and is_inside_tree():
		var item: Array = _fila.pop_front()
		var d: Dictionary = item[0]
		var id := str(d.get("id", ""))
		if not fotos.has(id):
			for v in _palco.get_children():
				v.queue_free()
			var corpo := Funcionario.montar_corpo(d)
			corpo.rotation.y = 0.3  # três quartos, olhando pra câmera
			_palco.add_child(corpo)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			if not is_inside_tree():
				break
			var img := get_texture().get_image()
			if img == null or img.is_empty():
				continue  # sem placa de vídeo (testes): fica o ícone
			img.generate_mipmaps()
			if fotos.size() > 60:  # muitos candidatos já passaram: começa de novo
				fotos.clear()
			fotos[id] = ImageTexture.create_from_image(img)
		if is_instance_valid(item[1]):
			(item[1] as TextureRect).texture = fotos[id]
	_tirando = false
