extends Node
## Assa os modelos que as lojas usam (ModelosProntos): roda antes de exportar, no computador ou no GitHub.
##   godot --headless res://tests/assar_modelos.tscn
## Abre a loja da demo de cada ramo, anota que modelos ela juntou e grava cada um pronto em assets/assados/ (fora do git:
## é sempre refeito). Também a cidade inteira e os rostos dos personagens. O índice fica em data/assados.json.

var _n := 0
var _indice := {}
var _bytes := 0


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	ModelosProntos.ligado = false
	Visuais.apertar = true
	Jogo.caminho_save = "user://save_assar.json"
	Dados.config["tutorial"] = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ModelosProntos.PASTA))
	for f in DirAccess.get_files_at(ModelosProntos.PASTA):
		if f.ends_with(".res"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ModelosProntos.PASTA + f))
	await get_tree().process_frame
	_cidade()
	_rostos()
	_roupas()
	for ramo: String in Dados.negocios:
		if ramo.begins_with("_"):
			continue
		if ramo == "quiosque":
			_quiosque()
		else:
			Jogo.novo_jogo("mina", false, ramo)
			Jogo.aplicar_demo()
		var loja: Loja = Negocio.nova_loja()
		add_child(loja)
		loja.porta.interagir(loja.jogador)
		for i in 3:
			loja._novo_cliente()
		for i in 5:
			await get_tree().process_frame
		print("ASSAR %s: %d modelos até aqui" % [ramo, Visuais._mesclados.size()])
		loja.free()
		await get_tree().process_frame
	for c: String in Visuais._mesclados.keys():
		if c.contains("|") or Visuais._mesclados[c] == null or _indice.has(c + "#cidade"):
			continue
		var dados: Dictionary = Visuais._mesclados[c]
		var malha := dados["mesh"] as ArrayMesh
		if malha == null or malha.get_surface_count() == 0:
			continue
		var leve: ArrayMesh = null
		if malha.get_surface_count() > 1:
			var mi := MeshInstance3D.new()
			mi.mesh = malha
			leve = MalhaLeve._leve(mi) as ArrayMesh
			mi.free()
		_gravar(c, ModelosProntos.despir(malha, dados["pontos"], leve))
	var f := FileAccess.open(ModelosProntos.INDICE, FileAccess.WRITE)
	f.store_string(JSON.stringify(_indice, "", true))
	f.close()
	print("ASSAR pronto: %d arquivos, %.1f MB, %.1f s" % [_n, _bytes / 1048576.0, (Time.get_ticks_msec() - t0) / 1000.0])
	get_tree().quit()


func _gravar(chave: String, r: Resource) -> void:
	var nome := chave.md5_text().substr(0, 16) + ".res"
	if ResourceSaver.save(r, ModelosProntos.PASTA + nome, ResourceSaver.FLAG_COMPRESS) != OK:
		push_error("não gravou " + chave)
		return
	_indice[chave] = nome
	_n += 1
	_bytes += FileAccess.get_file_as_bytes(ModelosProntos.PASTA + nome).size()


func _cidade() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Cidade.DADOS))
	for c: String in (d.get("modelos", {}) as Dictionary).values():
		var m := Cidade._malha(c)
		if m != null and not _indice.has(c + "#cidade"):
			var limpa := m as ArrayMesh
			limpa.remove_meta("lods")  # já estão na superfície
			_gravar(c + "#cidade", limpa)


func _rostos() -> void:
	for f in DirAccess.get_files_at("res://assets/personagens"):
		if not f.ends_with(".glb"):
			continue
		var no: Node3D = (load("res://assets/personagens/" + f) as PackedScene).instantiate()
		var cabeca := Cara._cabeca(no)
		if cabeca != null and cabeca.mesh != null and cabeca.mesh.resource_path.contains("::"):
			var mat := cabeca.get_active_material(0)
			var r := Resource.new()
			var caras := {}
			for humor in ["normal", "serio", "zangado"]:
				for olhos in [false, true]:
					if humor == "normal" and not olhos:
						continue
					var m := Cara._montar(cabeca.mesh, mat, humor, olhos)
					if m != null:
						m.surface_set_material(0, null)
					caras["%s|%s" % [humor, olhos]] = m
			r.set_meta("rosto", Cara.ler(cabeca.mesh, mat))
			r.set_meta("caras", caras)
			_gravar("cara|" + cabeca.mesh.resource_path, r)
		no.free()


## O corpo vestido (Roupa): quem tem a mesma malha divide o arquivo.
func _roupas() -> void:
	var feitas := {}  # malha pronta -> arquivo
	for pasta: String in ["res://assets/personagens/", "res://assets/modelos/personagens/"]:
		for f in DirAccess.get_files_at(pasta):
			if not f.ends_with(".glb"):
				continue
			var no: Node3D = (load(pasta + f) as PackedScene).instantiate()
			for nome: String in ["head-mesh", "body-mesh"]:
				var mi := no.find_child(nome, true, false) as MeshInstance3D
				if mi == null or mi.mesh == null:
					continue
				for s in mi.mesh.get_surface_count():
					var mat := mi.mesh.surface_get_material(s) as StandardMaterial3D
					if mat != null and mat.albedo_texture != null and mat.albedo_texture.get_width() == 512:
						_indice["paleta|" + mat.albedo_texture.resource_path] = str(hash(mat.albedo_texture.get_image().get_data()))
			var corpo := no.find_child("body-mesh", true, false) as MeshInstance3D
			var m := corpo.mesh.surface_get_material(0) as StandardMaterial3D if corpo != null and corpo.mesh != null else null
			if m != null and m.albedo_texture != null and corpo.skin != null and corpo.mesh.resource_path.contains("::"):
				if Aparencia.PARTES.has(f.get_basename()):
					var jogador: ArrayMesh = Aparencia._preparar(corpo.mesh)[1]
					jogador.surface_set_material(0, null)
					_gravar("jogador|" + corpo.mesh.resource_path, jogador)
				var chave := "roupa|" + corpo.mesh.resource_path
				var pronta := Roupa.malha(corpo.mesh, m.albedo_texture)
				if feitas.has(pronta):
					_indice[chave] = feitas[pronta]
				else:
					pronta.surface_set_material(0, null)
					_gravar(chave, pronta)
					feitas[pronta] = _indice[chave]
			no.free()


func _quiosque() -> void:
	Jogo.ramo = Negocio.PADRAO
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	Jogo.nivel = 12
	Jogo.dinheiro = 50000.0
	Imperio.comprar_terreno("praia00")
	Imperio.trocar("praia00")
	for c: String in ["cozinheiro", "bartender", "garcom", "auxiliar"]:
		Jogo.funcionarios.append(Jogo.gerar_candidato(RandomNumberGenerator.new(), c))
