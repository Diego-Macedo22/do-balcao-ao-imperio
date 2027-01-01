extends Node3D
## A cabeça de todo mundo numa folha só: os mentores (de frente e de costas), a foto deles do tutorial, a equipe do salão (ou
## a do ramo pedido), a estátua e o jogador novo fora e dentro da cozinha e os cozinheiros, que continuam de chapéu:
## xvfb-run -a godot --resolution 1800x1150 --rendering-method gl_compatibility res://tests/prints_chapeus.tscn -- <foto.png> [ramo da equipe]

const COLUNAS := 12
const PASSO := 2.3
const LARGO := 1.2
const FRENTE := PI + 0.45
const COSTAS := 0.6

var _n := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Jogo.caminho_save = "user://prints_chapeus.json"
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#B9CBD3")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color.WHITE
	amb.environment.ambient_light_energy = 0.55
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.8, 0.5, 0)
	add_child(sol)
	var ramos: Array = Negocio.todos(true).filter(func(r): return Negocio.de(r).eh_varejo())
	for ramo: String in ramos:
		_por(MentorLoja.corpo(ramo), ramo, FRENTE)
		_por(MentorLoja.corpo(ramo), ramo + " (costas)", COSTAS)
	var time_de := a[1] if a.size() > 1 else "salao"
	Jogo.novo_jogo("mina", false, time_de)
	for sexo in ["f", "m"]:
		_linha()
		for funcao: String in Negocio.de(time_de).cargos():
			_por(_gente(funcao, sexo), funcao, FRENTE)
		for funcao in ["vendedor", "zelador"]:
			_por(_gente(funcao, sexo), funcao + " (costas)", COSTAS)
	_linha()
	for ramo in [time_de, "lanchonete"]:
		for p in ["mina", "masculino"]:
			Jogo.novo_jogo(p, false, ramo)
			var e := DecoracaoImperio.desenho("estatua_ouro")
			e.scale *= 0.72
			_por(e, "estátua " + ramo, 0.45)
			_por(Aparencia.boneco(), "jogador " + ramo, FRENTE)
	for sexo in ["f", "m"]:
		_por(_gente("cozinheiro", sexo), "cozinheiro", FRENTE)
	var linhas := ceili(_n / float(COLUNAS))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = linhas * PASSO
	cam.position = Vector3((COLUNAS - 1) * LARGO / 2.0, -(linhas - 1) * PASSO / 2.0 + 0.7, 10)
	add_child(cam)
	cam.make_current()
	var v := Vitrine.new(Vector2i(256, 256))  # a foto do cartão do tutorial, como o jogo tira
	add_child(v)
	v.fotografar(ramos.map(func(r): return "mentor:" + r))
	while not ramos.all(func(r): return Vitrine.fotos.has("mentor:" + r)):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var folha := get_viewport().get_texture().get_image()
	folha.convert(Image.FORMAT_RGBA8)
	var tira := Image.create(folha.get_width(), folha.get_height() + 256, false, Image.FORMAT_RGBA8)
	tira.fill(Color("#FFF1DE"))
	tira.blit_rect(folha, Rect2i(Vector2i.ZERO, folha.get_size()), Vector2i.ZERO)
	for i in ramos.size():
		var f := (Vitrine.fotos["mentor:" + ramos[i]] as Texture2D).get_image()
		f.convert(Image.FORMAT_RGBA8)
		tira.blend_rect(f, Rect2i(Vector2i.ZERO, f.get_size()), Vector2i(20 + i * 280, folha.get_height()))
	tira.save_png(a[0])
	get_tree().quit()


func _gente(funcao: String, sexo: String) -> Node3D:
	return Funcionario.montar_corpo({"id": funcao + sexo, "nome": "x", "funcao": funcao, "sexo": sexo})


func _linha() -> void:
	while _n % COLUNAS != 0:
		_n += 1


func _por(c: Node3D, nome: String, giro: float) -> void:
	add_child(c)
	c.position = Vector3(_n % COLUNAS * LARGO, -int(_n / COLUNAS) * PASSO, 0)
	c.rotation.y += giro
	var l := Label3D.new()
	l.text = nome
	l.font_size = 30
	l.pixel_size = 0.0035
	l.modulate = Color("#3A2A22")
	l.outline_size = 0
	l.position = c.position + Vector3(0, -0.1, 1)
	add_child(l)
	_n += 1
