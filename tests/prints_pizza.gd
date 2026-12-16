extends Node
## Prints da pizza montável: massa girando no ar, pedaços voando, pizza montada, forno, pá na mão,
## pizza assada cortada e servida. godot --rendering-method gl_compatibility res://tests/prints_pizza.tscn -- <pasta>

var saida := "user://prints"
var loja: Loja


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		saida = args[0]
	DirAccess.make_dir_recursive_absolute(saida)
	Jogo.caminho_save = "user://save_prints.json"
	Jogo.controles_toque = 0
	Dados.config["tutorial"] = false
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	loja = Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.4).timeout
	var bp: BancadaPizza = loja.bancada_pizza
	var forno: FornoPizza = loja.forno_pizza
	var j := loja.jogador
	_mirar(bp, 1.05, 1.45)
	bp.escolher("massa")
	await get_tree().create_timer(0.62).timeout
	await _foto("pizza_1_massa_no_ar")
	await get_tree().create_timer(0.8).timeout
	for ing in ["molho_tomate", "queijo", "calabresa"]:
		bp.escolher(ing)
		await get_tree().create_timer(1.3).timeout
	bp.escolher("cebola")
	await get_tree().create_timer(0.5).timeout
	await _foto("pizza_2_picando")
	await get_tree().create_timer(0.27).timeout
	await _foto("pizza_3_voando")
	await get_tree().create_timer(1.0).timeout
	bp.escolher("azeitona")
	await get_tree().create_timer(1.2).timeout
	_mirar(bp, 0.7, 1.35)
	await _foto("pizza_4_montada")
	loja.abrir_pizza(bp)
	await get_tree().create_timer(0.5).timeout
	await _foto("pizza_5_tela")
	loja.fechar_tela()
	j.segurar(bp.para_a_pa())
	_mirar(forno, 1.6, 1.5)
	await get_tree().create_timer(0.4).timeout
	await _foto("pizza_6_pa_na_mao")
	forno.interagir(j)
	await get_tree().create_timer(0.8).timeout
	forno.pizzas[0]["t"] = forno.tempo() * 0.7
	await get_tree().create_timer(0.3).timeout
	_mirar(forno, 1.15, 1.35)
	await _foto("pizza_7_forno")
	forno.pizzas[0]["t"] = forno.tempo() + 1.0
	await get_tree().create_timer(0.3).timeout
	forno.interagir(j)
	bp.interagir(j)
	bp.por_oregano()
	await get_tree().create_timer(0.3).timeout
	bp.cortar()
	_mirar(bp, 0.75, 1.35)
	await get_tree().create_timer(0.5).timeout
	await _foto("pizza_8_carretilha")
	await get_tree().create_timer(1.2).timeout
	await _foto("pizza_9_pronta")
	j.receber_lanche(bp.servir())
	j.rotate_y(PI * 0.5)
	await get_tree().create_timer(0.4).timeout
	await _foto("pizza_10_servida_na_mao")
	get_tree().quit()


## Põe o jogador de frente pro objeto, a `dist` metros, olhando pro tampo (altura `alt` dos olhos).
func _mirar(obj: Node3D, dist: float, alt: float) -> void:
	var j := loja.jogador
	var frente := obj.global_transform.basis.z.normalized()
	var alvo := obj.global_position + Vector3(0, 0.8, 0)
	j.global_position = obj.global_position + frente * dist
	j.global_position.y = 0.05
	j.look_at(Vector3(alvo.x, j.global_position.y, alvo.z))
	var olhos := j.camera.global_position
	j._pitch = -atan2(olhos.y - alvo.y, Vector2(olhos.x - alvo.x, olhos.z - alvo.z).length())
	j.camera.rotation.x = j._pitch


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(saida.path_join(nome + ".png"))
