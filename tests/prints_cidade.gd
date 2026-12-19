extends Node
## Prints da cidade na altura do olho, em cada qualidade (conferir nível de detalhe perto/longe).
## xvfb-run godot --rendering-method gl_compatibility res://tests/prints_cidade.tscn -- <pasta> [qualidade]

var _saida := "user://prints_cidade"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	var q := args[1] if args.size() > 1 else "desempenho"
	DirAccess.make_dir_recursive_absolute(_saida)
	Graficos.definir(q, false)
	Jogo.caminho_save = "user://save_prints_cidade.json"
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	var loja := Loja.new()
	add_child(loja)
	await _esperar(1.0)
	var cam := Camera3D.new()
	cam.fov = 70
	cam.far = 2000
	loja.add_child(cam)
	cam.current = true
	var pontos := [["rua", Vector3(0, 1.6, 16), Vector3(-60, 3, 40)], ["rua2", Vector3(-40, 1.6, 16), Vector3(-120, 3, 20)],
		["esquina", Vector3(30, 1.6, 40), Vector3(80, 4, 120)], ["alto", Vector3(0, 40, 30), Vector3(-80, 0, 160)],
		["longe", Vector3(-150, 1.6, 120), Vector3(-260, 3, 200)]]
	if loja.cidade != null:
		for m in loja.cidade.marcadores:
			pass
	for p in pontos:
		cam.global_position = p[1]
		cam.look_at(p[2])
		await _esperar(0.6)
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/%s_%s.png" % [_saida, q, p[0]])
		print("print ", p[0])
	# em cima da moto
	var j := loja.jogador
	j.global_position = loja.moto.global_position + Vector3(0.8, 0.1, 0)
	loja.moto.interagir(j)
	j.rotation.y = PI / 2.0
	j.camera.current = true
	await _esperar(0.6)
	get_viewport().get_texture().get_image().save_png("%s/%s_moto.png" % [_saida, q])
	cam.current = true
	cam.global_position = j.global_position + Vector3(2.5, 1.6, 2.5)
	cam.look_at(j.global_position + Vector3(0, 0.6, 0))
	await _esperar(0.4)
	get_viewport().get_texture().get_image().save_png("%s/%s_moto_fora.png" % [_saida, q])
	get_tree().quit()


func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout
