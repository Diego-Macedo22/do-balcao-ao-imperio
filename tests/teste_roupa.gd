extends Node
## Cada peça da roupa com o material dela (Roupa): pele é pele, cinto é couro, fivela é metal, pano é pano.
## godot --headless res://tests/teste_roupa.tscn

var _ok := 0
var _ruim := 0


func checar(certo: bool, oque: String) -> void:
	_ok += int(certo)
	_ruim += int(not certo)
	if not certo:
		print("  FALHOU  ", oque)


func _ready() -> void:
	Graficos.definir("ultra", false)
	var n := 0
	var com_cinto := 0
	var com_fivela := 0
	for f in DirAccess.get_files_at("res://assets/personagens"):
		if not f.ends_with(".glb"):
			continue
		var id := f.trim_suffix(".glb")
		var c := Visuais.modelo("personagem", id, "", Vector3.ONE)
		add_child(c)
		var mi := c.find_child("body-mesh", true, false) as MeshInstance3D
		if mi == null or not mi.has_meta("malha_crua"):
			c.free()
			continue
		n += 1
		var crua: Mesh = mi.get_meta("malha_crua")
		var arr := crua.surface_get_arrays(0)
		var img := (crua.surface_get_material(0) as StandardMaterial3D).albedo_texture.get_image()
		if img.is_compressed():
			img.decompress()
		var lista: Array = Roupa.pecas(arr)[1]
		Roupa._o_que_e(lista, img)
		var maos := lista.filter(func(p): return p["lado"] and p["tri"] == 30)
		checar(maos.all(func(p): return p["mat"] in [Roupa.PELE, Roupa.COURO, Roupa.ALGODAO] and not p["volume"]), id + ": mão é pele (ou luva) e fica com a forma dela")
		var cintos := lista.filter(func(p): return p["mat"] == Roupa.COURO and not p["lado"])
		checar(cintos.all(func(p): return not p["volume"]), id + ": cinto não vira almofada")
		com_cinto += int(not cintos.is_empty())
		var fivelas := lista.filter(func(p): return p["mat"] == Roupa.METAL)
		checar(fivelas.all(func(p): return not p["volume"] and (p["caixa"] as AABB).size.x < 0.15), id + ": metal só em peça pequena, e firme")
		com_fivela += int(not fivelas.is_empty())
		checar(lista.all(func(p): return not p["volume"] or p["mat"] != Roupa.PELE), id + ": a pele não muda de forma")
		checar(lista.any(func(p): return p["mat"] in [Roupa.ALGODAO, Roupa.JEANS, Roupa.LA, Roupa.MALHA]), id + ": tem pano")
		# a malha nova: mesmos limites, pesos somando 1, normais inteiras
		var novo := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = novo[Mesh.ARRAY_VERTEX]
		var w: PackedFloat32Array = novo[Mesh.ARRAY_WEIGHTS]
		var nor: PackedVector3Array = novo[Mesh.ARRAY_NORMAL]
		var bom := w.size() == v.size() * 4
		for i in v.size():
			bom = bom and absf(w[i * 4] + w[i * 4 + 1] + w[i * 4 + 2] + w[i * 4 + 3] - 1.0) < 0.02 and absf(nor[i].length() - 1.0) < 0.05
		checar(bom, id + ": pesos e normais certos")
		checar(mi.mesh.get_aabb().position.y > crua.get_aabb().position.y - 0.004, id + ": o pé não afunda no chão")
		checar(mi.mesh.get_aabb().size.x < crua.get_aabb().size.x + 0.06, id + ": não inchou")
		c.free()
	checar(n > 60 and com_cinto > 15 and com_fivela > 8, "viu todo mundo (%d corpos, %d de cinto, %d com fivela)" % [n, com_cinto, com_fivela])
	# troca de gráfico na hora: na Baixa volta o modelo original
	var b := Visuais.modelo("personagem", "funcionario_atendente", "", Vector3.ONE)
	add_child(b)
	var corpo := b.find_child("body-mesh", true, false) as MeshInstance3D
	var av := b.find_child("Avental", true, false) as MeshInstance3D
	checar(corpo.mesh != corpo.get_meta("malha_crua") and corpo.material_override is ShaderMaterial and av.material_override is ShaderMaterial, "gráfico alto: roupa nova e avental de pano")
	Visuais.animar(b, "andando")
	checar(float(corpo.get_instance_shader_parameter("andar")) > 0.0, "andando, a barra balança")
	Visuais.animar(b, "parado")
	checar(float(corpo.get_instance_shader_parameter("andar")) == 0.0, "parado, a barra para")
	Graficos.definir("desempenho", false)
	checar(corpo.mesh == corpo.get_meta("malha_crua") and corpo.material_override == null and av.material_override == null, "gráfico baixo: o modelo original")
	Graficos.definir("normal", false)
	checar(corpo.material_override is ShaderMaterial, "e de volta")
	# duas pessoas com a mesma malha e paleta dividem tudo
	var a := Visuais.modelo("personagem", "cliente_normal_6", "", Vector3.ONE)
	var x := a.find_child("body-mesh", true, false) as MeshInstance3D
	var outro := Visuais.modelo("personagem", "cliente_normal_2", "", Vector3.ONE)
	var y := outro.find_child("body-mesh", true, false) as MeshInstance3D
	checar(x.material_override == y.material_override, "um material só pra todo mundo da mesma paleta")
	a.free()
	outro.free()
	print("teste_roupa: %d certas, %d falhas" % [_ok, _ruim])
	get_tree().quit(1 if _ruim > 0 else 0)
