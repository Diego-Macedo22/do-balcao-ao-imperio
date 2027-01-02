extends Node
## Requer renderização. Use -- assados para testar as mesmas malhas da exportação.
var tela: TelaInicio
var falhas := 0
var total := 0


func conferir(ok: bool, caso: String) -> void:
	total += 1
	if not ok:
		falhas += 1
		print("FALHOU ", caso)


func foto() -> Image:
	await RenderingServer.frame_post_draw
	return tela.palco.mundo.get_viewport().get_texture().get_image()


func _ready() -> void:
	seed(41)
	Jogo.caminho_save = "user://teste_paleta_%d.json" % OS.get_process_id()
	tela = TelaInicio.new()
	add_child(tela)
	tela._enquadrar(0)
	await foto()
	for pessoa: String in Aparencia.CORPOS:
		for k in 3:
			tela.personagem = pessoa
			tela.aparencia = {"corpo": k}
			tela._vestir()
			var boneco := tela._boneco
			boneco.process_mode = Node.PROCESS_MODE_DISABLED
			var corpo := boneco.find_child("body-mesh", true, false) as MeshInstance3D
			var id := Aparencia.corpo_id(pessoa, tela.aparencia)
			var npc := Visuais.modelo("personagem", id, "", Vector3.ONE)
			var outro := npc.find_child("body-mesh", true, false) as MeshInstance3D
			var original := outro.get_active_material(0)
			var base: Mesh = outro.get_meta("malha_crua")
			var paleta := (base.surface_get_material(0) as StandardMaterial3D).albedo_texture
			var pixels := paleta.get_image().get_data()
			for perfil in ["desempenho", "ultra"]:
				Graficos.definir(perfil, false)
				var caso := id + " " + str(perfil)
				conferir((corpo.material_override is ShaderMaterial) == (perfil == "ultra"), caso)
				if ModelosProntos.ligado and perfil == "ultra":
					conferir(corpo.mesh.resource_path.begins_with(ModelosProntos.PASTA), caso + " assado")
				var antes := await foto()
				for cor in ["#5E3626", "#F7D3B5", "#5E3626", "#E4572E", "#4A62B8", "#8A2F3A", "#43AC81", "#975538", "#D9512F", "#5B6BD0"]:
					for b: Button in tela.find_children("*", "Button", true, false):
						if b.tooltip_text == cor:
							b.pressed.emit()
							break
					var depois := await foto()
					if "fotos" in OS.get_cmdline_user_args() and perfil == "ultra" and cor in ["#F7D3B5", "#8A2F3A"]:
						depois.save_png("user://" + id + cor + ".png")
					conferir(boneco == tela._boneco and antes.get_data() != depois.get_data(), caso + " " + cor)
					antes = depois
				if perfil == "ultra":
					if "fotos" in OS.get_cmdline_user_args():
						antes.save_png("user://" + id + ".png")
					Jogo.novo_jogo(pessoa, false, "lanchonete", {"aparencia": tela.aparencia})
					Jogo.salvar()
					Jogo.aparencia = {}
					conferir(Jogo.carregar(), caso + " save")
					# JSON lê números como float. Compare o índice e cada cor, inclusive após a troca de corpo.
					conferir(Jogo.personagem == pessoa and Jogo.aparencia.get("corpo") == k, caso + " corpo")
					for parte: String in Aparencia.ORDEM:
						conferir(tela.aparencia.has(parte) and Jogo.aparencia.get(parte) == tela.aparencia[parte], caso + " save " + parte)
					var jogo := Aparencia.boneco()
					jogo.process_mode = Node.PROCESS_MODE_DISABLED
					jogo.transform = boneco.transform
					boneco.hide()
					tela.palco.mundo.add_child(jogo)
					var carregada := await foto()
					conferir(antes.get_data() == carregada.get_data(), caso + " gameplay")
					jogo.free()
					boneco.show()
				tela.aparencia = {"corpo": k}
				Aparencia.pintar(boneco, id, tela.aparencia)
			conferir(outro.get_active_material(0) == original and paleta.get_image().get_data() == pixels, id + " NPC")
			npc.free()
	await _uniforme()
	tela.free()
	Jogo.apagar_save()
	print("%d/%d verificações de paleta" % [total - falhas, total])
	get_tree().quit(int(falhas > 0))


func _uniforme() -> void:
	tela._boneco.hide()
	Jogo.personagem = "mina"
	Jogo.chapeu = "gorro"
	Jogo.aparencia = {"roupa": "polo_loja", "rosto": "redondos", "extra": "cachecol", "avental_fora": true}
	var anterior: Image
	for parte in ["", "camisa", "calca", "sapato", "chapeu", "rosto", "extra", "recarregar"]:
		if parte == "recarregar":
			Jogo.salvar()
			Jogo.aparencia = {}
			Jogo.chapeu = ""
			conferir(Jogo.carregar(), "carregar uniforme")
		elif parte != "":
			GuardaRoupa.escolher_cor(parte, "#6A4BD8")
		var jogador := Aparencia.boneco()
		jogador.rotation.y = 0
		jogador.process_mode = Node.PROCESS_MODE_DISABLED
		Acessorios.por_chapeu(jogador, Jogo.chapeu, GuardaRoupa.tinta_da_peca(Jogo.aparencia, Jogo.chapeu))
		tela.palco.mundo.add_child(jogador)
		var imagem := await foto()
		if anterior != null:
			conferir((anterior.get_data() == imagem.get_data()) == (parte == "recarregar"), "uniforme " + parte)
		anterior = imagem
		jogador.free()
