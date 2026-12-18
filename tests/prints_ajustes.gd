extends Node
## Prints de conferência dos ajustes de 18/12 (loja menor, prateleira, garçom, Bigode, andar na cidade).
## xvfb-run godot --rendering-method gl_compatibility res://tests/prints_ajustes.tscn -- <pasta>

var _saida := "user://prints_ajustes"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints_ajustes.json"
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.dia = 2
	Jogo.estoque_reserva = {"pao": 3, "carne": 2, "queijo": 1, "alface": 1, "tomate": 2}
	Jogo.rival = {"aberto": 2, "vitorias": 0, "jogada": "normal"}
	Jogo.evento_dia = {"rival_abriu": true, "mostrado": true}
	var loja := Loja.new()
	add_child(loja)
	await _esperar(1.0)
	var j := loja.jogador
	var cam := Camera3D.new()
	cam.fov = 70
	loja.add_child(cam)
	cam.current = true
	for d in [["salao", Vector3(-3.6, 1.9, 1.0), Vector3(3.0, 0.4, 5.5)], ["cozinha", Vector3(2.0, 1.7, -2.1), Vector3(-1.5, 0.7, -4.0)],
			["prateleira", Vector3(1.0, 1.5, -2.2), Vector3(0.97, 1.1, -3.8)], ["bigode", Vector3(0.3, 1.6, -0.9), Vector3(0.3, 1.0, 1.4)],
			["rival", Vector3(0, 3.0, 9.5), Vector3(-2.0, 4.0, 30.0)]]:
		cam.global_position = d[1]
		cam.look_at(d[2])
		await _print(d[0])
	# a bandeja vermelha na mão do jogador
	j.camera.current = true
	j.global_position = Vector3(0.97, 0.05, -2.6)
	j.rotation.y = 0.0
	loja.suporte_vassoura.pegar(j, "bandeja_garcom")
	await _print("bandeja_mao")
	cam.current = true
	# garçom com boné (no lugar do quepe do Cabo Nunes)
	var g := Ajudante.new()
	loja.add_child(g)
	g.preparar(loja, {"nome": "Seu Vavá", "trait": "rapido", "funcao": "garcom", "salario": 22, "sexo": "m"})
	g.set_process(false)
	g.global_position = Vector3(-1.0, 0, 3.0)
	g.rotation.y = 0.0
	cam.global_position = Vector3(-1.0, 1.4, 4.6)
	cam.look_at(Vector3(-1.0, 1.0, 3.0))
	await _print("garcom")
	# andar pela cidade: sai pela lateral e não cai
	cam.current = false
	j.camera.current = true
	j.global_position = Vector3(12.0, 0.3, 9.0)
	await _esperar(1.5)
	print("jogador na lateral, y = %.2f" % j.global_position.y)
	j.global_position = Vector3(-30.0, 0.5, 25.0)
	await _esperar(1.5)
	print("jogador na cidade, y = %.2f" % j.global_position.y)
	# ampliação: compra a próxima reforma e a loja cresce pros lados
	cam.current = true
	Jogo.nivel = 6
	Jogo.dinheiro = 9000.0
	var antes := loja.retangulo_lote().size.x
	var ok := loja.ampliar()
	await _esperar(0.5)
	var paredes := loja.pecas.filter(func(o): return is_instance_valid(o) and absf(o.position.z + 1.8) < 0.05 and o.position.y < 0.1).size()
	print("ampliou=%s largura %.1f -> %.1f, piso %.1f, módulos da parede da cozinha %d" % [ok, antes, loja.retangulo_lote().size.x, loja.piso.tamanho.x, paredes])
	cam.global_position = Vector3(-5.5, 2.0, 6.5)
	cam.look_at(Vector3(4.0, 0.5, -2.0))
	await _print("ampliada")
	get_tree().quit()


func _print(nome: String) -> void:
	await _esperar(0.3)
	var img := get_viewport().get_texture().get_image()
	img.save_png(_saida.path_join(nome + ".png"))


func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout
