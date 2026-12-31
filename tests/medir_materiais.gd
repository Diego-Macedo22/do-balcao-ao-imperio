extends Node
## Quantos programas de vídeo diferentes a loja pede: cada combinação de recursos de material é uma compilação na carga.
##   -- quiosque | lanchonete


func _ready() -> void:
	await get_tree().process_frame
	Jogo.caminho_save = "user://save_mat.json"
	Dados.config["tutorial"] = false
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	if "quiosque" in OS.get_cmdline_user_args():
		Jogo.nivel = 12
		Jogo.dinheiro = 50000.0
		Imperio.comprar_terreno("praia00")
		Imperio.trocar("praia00")
	var tela := Carregamento.abrir(get_tree(), Jogo.ramo, "Medida")
	var loja := await tela.carregar_loja(self)
	loja.porta.interagir(loja.jogador)
	for i in 6:
		loja._novo_cliente()
		await get_tree().create_timer(0.3).timeout
	var por := {}
	for g: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var mats: Array = [g.material_override]
		var m: Mesh = g.mesh if g is MeshInstance3D else g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh != null else null
		if g.material_override == null and m != null:
			for s in m.get_surface_count():
				mats.append(g.get_active_material(s) if g is MeshInstance3D else m.surface_get_material(s))
		for mat in mats:
			if mat == null:
				continue
			var d := _feitio(mat)
			var r: Array = por.get_or_add(d, [0, str(loja.get_path_to(g))])
			r[0] += 1
	print("MATERIAIS %d programas de cena" % por.size())
	for k in por:
		print("  %4d%s   <- %s" % [por[k][0], k, por[k][1]])
	get_tree().quit()


## O que muda o programa: os recursos ligados, não as cores nem as texturas.
func _feitio(mat: Material) -> String:
	if not mat is BaseMaterial3D:
		return " SHADER " + str((mat as ShaderMaterial).shader.code.md5_text().substr(0, 6))
	var d := ""
	var base := StandardMaterial3D.new()
	for p in mat.get_property_list():
		if not (p["usage"] & PROPERTY_USAGE_STORAGE) or p["type"] not in [TYPE_BOOL, TYPE_INT, TYPE_OBJECT] or p["name"] in ["render_priority", "resource_local_to_scene"]:
			continue
		var v = mat.get(p["name"])
		if v is Texture2D or (v is Object and v != null and p["name"] != "script"):
			d += " " + p["name"]
		elif (v is bool or v is int) and v != base.get(p["name"]):
			d += " %s=%s" % [p["name"], v]
	return d
