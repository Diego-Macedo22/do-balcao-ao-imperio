extends Node
## Fotografa os modelos do próprio jogo com fundo transparente: a matéria-prima dos ícones que ainda não têm desenho da Marin.
## xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/assar_icones.tscn -- <pasta> ; depois: python3 fontes_dados/adesivos.py <pasta>
## (adesivos.py recorta, põe a borda creme de adesivo da família da Marin e grava em assets/ui/icones/)

const ESC := Color("#4A3428")
var _vp: SubViewport
var _cam: Camera3D


func _ready() -> void:
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	_vp = SubViewport.new()
	_vp.size = Vector2i(512, 512)
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0, 0, 0, 0)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFF1E0")
	amb.environment.ambient_light_energy = 0.55
	_vp.add_child(amb)
	for l: Array in [[Vector3(-48, -35, 0), 0.85, true], [Vector3(-15, 120, 0), 0.22, false]]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = l[0]
		s.light_energy = l[1]
		s.shadow_enabled = l[2]
		s.directional_shadow_max_distance = 20.0
		_vp.add_child(s)
	_cam = Camera3D.new()
	_cam.fov = 24
	_vp.add_child(_cam)
	var pasta := OS.get_cmdline_user_args()[0]
	var so := OS.get_cmdline_user_args().slice(1)
	for id: String in _lista():
		if not so.is_empty() and not so.has(id):
			continue
		var f: Dictionary = _lista()[id]
		var no := f["faz"].call() as Node3D
		_vp.add_child(no)
		await _foto(no, f.get("giro", 32.0), f.get("alto", 24.0), "%s/%s.png" % [pasta, id])
		no.free()
	print("icones: ok")
	get_tree().quit()


func _foto(no: Node3D, giro: float, alto: float, arq: String) -> void:
	var b := Forma.medida(no)
	var c := b.get_center()
	var dir := Vector3(sin(deg_to_rad(giro)) * cos(deg_to_rad(alto)), sin(deg_to_rad(alto)), cos(deg_to_rad(giro)) * cos(deg_to_rad(alto)))
	var raio := b.size.length() / 2.0
	_cam.near = maxf(raio * 0.1, 0.01)
	_cam.far = raio * 30.0
	_cam.position = c + dir * raio / sin(deg_to_rad(11.5))
	_cam.look_at(c)
	for k in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_vp.get_texture().get_image().save_png(arq)


## Cada ícone é uma função que devolve a cena dele. Serviço da oficina: o que o freguês traz + a ferramenta da estação.
func _lista() -> Dictionary:
	var r := {
		"app_casa": {"faz": _casa.bind(Color("#E07A5F"), Color("#FFF3DC"))}, "app_imoveis": {"faz": _imoveis}, "app_rede": {"faz": _rede}, "app_varal": {"faz": _varal, "giro": 14.0, "alto": 10.0},
		"app_jogos": {"faz": func(): return _glb("res://assets/modelos/loja/tecnologia/fliperama.glb")}, "ramo_correios": {"faz": _correios}, "app_correio": {"faz": _correios_van},
	}
	for ramo in ["tecnologia", "esportes", "roupas", "geek", "salao"]:
		if not FileAccess.file_exists("res://data/servicos/%s.json" % ramo):
			continue
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/servicos/%s.json" % ramo))
		for id: String in j:
			if j[id].has("estacao"):
				r["sv_" + id] = {"faz": _servico.bind(id, j[id])}
	for id: String in VESTIDOS:
		r["sv_" + id] = {"faz": _vestido.bind(VESTIDOS[id])}
	for ramo in ["comum", "tecnologia", "esportes", "roupas", "geek", "salao"]:
		if not DirAccess.dir_exists_absolute("res://assets/modelos/loja/" + ramo):
			continue
		for a in DirAccess.get_files_at("res://assets/modelos/loja/" + ramo):
			if a.begins_with("est_") and a.ends_with(".glb"):
				r[a.get_basename()] = {"faz": _glb.bind("res://assets/modelos/loja/%s/%s" % [ramo, a])}
	return r


## Os serviços do provador: o cliente já vestido.
const VESTIDOS := {"montar_cosplay": ["cliente_normal_4", "tr_tunica", "pn_malha", "pe_bota", "cb_mago", "mo_cajado"],
	"cosplay_palco": ["cliente_normal_9", "tr_armadura_g", "pn_couraca", "pe_greva", "cb_elmo_asa", "ct_capa", "mo_escudo"],
	"montar_look": ["cliente_normal_23", "tr_listras", "pn_jeans", "pe_tenis", "cb_palha", "mo_sacola", "dt_lenco"],
	"look_festa": ["cliente_normal_15", "tr_smoking", "pn_social", "pe_social", "cb_cartola", "dt_borboleta", "mo_buque"]}

func _vestido(v: Array) -> Node3D:
	var n := Node3D.new()
	var p := {"modelo": v[0], "fem": not PedidoCabelo.masculino(v[0])}
	var c := PalcoEstilo.boneco(p)
	n.add_child(c)
	c.rotation.y = 0.0  # de frente pra câmera
	var look := {}
	for id: String in v.slice(1):
		look = Estilo.por(look, id)
	Traje.vestir(c, look, true)
	return n


func _glb(c: String) -> Node3D:
	var n := Node3D.new()
	n.add_child((load(c) as PackedScene).instantiate())
	return n


func _cx(pai: Node3D, tam: Vector3, cor: Color, p: Vector3, giro := Vector3.ZERO) -> Node3D:
	var m := Forma.caixa(tam, cor, p)
	m.rotation_degrees = giro
	pai.add_child(m)
	return m


func _telhado(pai: Node3D, l: float, f: float, h: float, cor: Color, p: Vector3) -> void:
	var m := PrismMesh.new()
	m.size = Vector3(l, h, f)
	pai.add_child(Forma._no(m, cor, p + Vector3(0, h / 2.0, 0), 0.2))


func _casa(telha: Color, parede: Color) -> Node3D:
	var n := Node3D.new()
	_cx(n, Vector3(1.5, 0.08, 1.4), Color("#7DB46C"), Vector3(0, 0.04, 0))
	_cx(n, Vector3(1.1, 0.75, 0.9), parede, Vector3(0, 0.45, 0))
	_telhado(n, 1.4, 1.1, 0.6, telha, Vector3(0, 0.82, 0))
	_cx(n, Vector3(0.18, 0.4, 0.18), Color("#B5532E"), Vector3(0.36, 1.25, -0.1))
	_cx(n, Vector3(0.26, 0.46, 0.05), Color("#8F6038"), Vector3(0, 0.31, 0.46))
	n.add_child(Forma.esfera(0.028, Color("#F7C548"), Vector3(0.08, 0.30, 0.50)))
	for s in [-1, 1]:
		_cx(n, Vector3(0.24, 0.24, 0.04), Color("#FFF8EE"), Vector3(0.35 * s, 0.50, 0.455))
		_cx(n, Vector3(0.18, 0.18, 0.05), Color("#8CC8E8"), Vector3(0.35 * s, 0.50, 0.46))
		n.add_child(Forma.esfera(0.13, Color("#4F9A56"), Vector3(0.52 * s, 0.16, 0.52)))
	return n


func _imoveis() -> Node3D:
	var n := Node3D.new()
	_cx(n, Vector3(1.7, 0.08, 1.2), Color("#B9C2C9"), Vector3(0, 0.04, 0))
	for p: Array in [[-0.42, 1.55, "#2E8B80"], [0.30, 1.05, "#F2A541"]]:
		_cx(n, Vector3(0.66, p[1], 0.62), Color(p[2]), Vector3(p[0], 0.08 + p[1] / 2.0, -0.15))
		_cx(n, Vector3(0.74, 0.08, 0.70), Color("#FFF3DC"), Vector3(p[0], 0.12 + p[1], -0.15))
		for y in range(0, int(p[1] / 0.34)):
			for x in [-0.17, 0.17]:
				_cx(n, Vector3(0.17, 0.18, 0.03), Color("#FFF1B8") if (y + int(x > 0)) % 2 == 0 else Color("#8CC8E8"), Vector3(p[0] + x, 0.34 + y * 0.34, 0.165))
	# a chave na frente
	var k := Node3D.new()
	k.position = Vector3(0.34, 0.34, 0.52)
	k.rotation_degrees = Vector3(0, 0, -38)
	n.add_child(k)
	var anel := TorusMesh.new()
	anel.inner_radius = 0.10
	anel.outer_radius = 0.20
	var a := Forma._no(anel, Color("#F7C548"), Vector3(-0.26, 0, 0), 0.6)
	a.rotation_degrees.x = 90
	k.add_child(a)
	_cx(k, Vector3(0.52, 0.09, 0.08), Color("#F7C548"), Vector3(0.16, 0, 0))
	_cx(k, Vector3(0.08, 0.16, 0.08), Color("#F7C548"), Vector3(0.38, -0.10, 0))
	_cx(k, Vector3(0.07, 0.13, 0.08), Color("#F7C548"), Vector3(0.24, -0.09, 0))
	return n


func _lojinha(cor: Color) -> Node3D:
	var n := Node3D.new()
	_cx(n, Vector3(0.62, 0.52, 0.46), Color("#FFF3DC"), Vector3(0, 0.26, 0))
	_cx(n, Vector3(0.68, 0.10, 0.52), cor, Vector3(0, 0.57, 0))
	for i in 5:
		_cx(n, Vector3(0.13, 0.05, 0.22), cor if i % 2 == 0 else Color("#FFF8EE"), Vector3(-0.26 + i * 0.13, 0.43, 0.31), Vector3(24, 0, 0))
	_cx(n, Vector3(0.18, 0.30, 0.04), cor.darkened(0.25), Vector3(-0.16, 0.15, 0.235))
	_cx(n, Vector3(0.26, 0.20, 0.04), Color("#8CC8E8"), Vector3(0.13, 0.22, 0.235))
	return n


func _rede() -> Node3D:
	var n := Node3D.new()
	var topo := _lojinha(Color("#B5532E"))
	topo.scale = Vector3.ONE * 1.25
	topo.position = Vector3(0, 0.95, 0)
	n.add_child(topo)
	for i in 3:
		var l := _lojinha([Color("#2F7FD6"), Color("#5FA05A"), Color("#8C4FB0")][i])
		l.position = Vector3(-0.85 + i * 0.85, 0, 0.1)
		n.add_child(l)
		_cx(n, Vector3(0.07, 0.20, 0.07), Color("#F7C548"), Vector3(-0.85 + i * 0.85, 0.72, 0))
	_cx(n, Vector3(1.77, 0.07, 0.07), Color("#F7C548"), Vector3(0, 0.83, 0))
	_cx(n, Vector3(0.07, 0.14, 0.07), Color("#F7C548"), Vector3(0, 0.90, 0))
	return n


func _varal() -> Node3D:  # as comandas penduradas na corda
	var n := Node3D.new()
	for s in [-1, 1]:
		n.add_child(Forma.cilindro(0.05, 1.45, Color("#8F6038"), Vector3(0.98 * s, 0.72, 0)))
		n.add_child(Forma.esfera(0.075, Color("#F7C548"), Vector3(0.98 * s, 1.47, 0)))
	_cx(n, Vector3(1.96, 0.035, 0.035), Color("#FFF8EE"), Vector3(0, 1.32, 0))
	var i := 0
	for c in ["#FFF8EE", "#FFE08A", "#CFE6F2"]:
		var h: float = [0.72, 0.92, 0.62][i]
		var x := -0.60 + i * 0.60
		var folha := _cx(n, Vector3(0.50, h, 0.03), Color(c), Vector3(x, 1.30 - h / 2.0, 0.03), Vector3(0, 0, [-3, 2, -2][i]))
		for k in 3:
			_cx(folha, Vector3(0.34 - 0.08 * float(k == 2), 0.045, 0.012), Color("#B5475A") if k == 0 else Color("#9A8A78"), Vector3(-0.02, h / 2.0 - 0.20 - k * 0.12, 0.02))
		_cx(n, Vector3(0.07, 0.19, 0.07), Color("#D9382E"), Vector3(x, 1.33, 0.05))
		i += 1
	return n


func _envelope(pai: Node3D, p: Vector3, giro: Vector3, e := 1.0) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation_degrees = giro
	n.scale = Vector3.ONE * e
	pai.add_child(n)
	_cx(n, Vector3(0.80, 0.54, 0.05), Color("#FFF8EE"), Vector3.ZERO)
	for s in [-1, 1]:
		_cx(n, Vector3(0.47, 0.035, 0.02), Color("#D9B98C"), Vector3(s * 0.19, 0.12, 0.03), Vector3(0, 0, s * 33))
	n.add_child(Forma.esfera(0.075, Color("#D8433B"), Vector3(0, 0.01, 0.03)))


func _correios() -> Node3D:
	var n := Node3D.new()
	_cx(n, Vector3(1.05, 0.72, 0.85), Color("#D7AC76"), Vector3(0, 0.36, 0))
	_cx(n, Vector3(0.20, 0.735, 0.865), Color("#159A8C"), Vector3(-0.14, 0.365, 0))
	_cx(n, Vector3(0.30, 0.20, 0.02), Color("#FFF8EE"), Vector3(0.28, 0.48, 0.43))
	for k in 3:
		_cx(n, Vector3(0.22 - 0.05 * k, 0.025, 0.012), ESC, Vector3(0.28, 0.53 - k * 0.05, 0.443))
	_cx(n, Vector3(0.55, 0.36, 0.50), Color("#F4793B"), Vector3(-0.22, 0.90, -0.10), Vector3(0, 14, 0))
	_cx(n, Vector3(0.56, 0.37, 0.10), Color("#FFF3DC"), Vector3(-0.22, 0.90, -0.10), Vector3(0, 14, 0))
	_envelope(n, Vector3(0.40, 0.36, 0.68), Vector3(-14, -8, -10), 0.95)
	return n


func _correios_van() -> Node3D:
	var n := Node3D.new()
	_cx(n, Vector3(1.25, 0.78, 0.74), Color("#159A8C"), Vector3(-0.22, 0.66, 0))
	_cx(n, Vector3(0.55, 0.46, 0.72), Color("#FFF3DC"), Vector3(0.66, 0.50, 0))
	_cx(n, Vector3(0.05, 0.24, 0.58), Color("#8CC8E8"), Vector3(0.93, 0.60, 0))
	_cx(n, Vector3(0.26, 0.22, 0.74), Color("#8CC8E8"), Vector3(0.70, 0.60, 0))
	_cx(n, Vector3(1.86, 0.10, 0.78), ESC, Vector3(0.02, 0.27, 0))
	for x in [-0.52, 0.56]:
		for z in [-0.36, 0.36]:
			var r := Forma.cilindro(0.19, 0.12, Color("#2A2D33"), Vector3(x, 0.20, z))
			r.rotation_degrees.x = 90
			n.add_child(r)
			var c := Forma.cilindro(0.09, 0.14, Color("#E9EEF2"), Vector3(x, 0.20, z))
			c.rotation_degrees.x = 90
			n.add_child(c)
	_envelope(n, Vector3(-0.22, 0.68, 0.40), Vector3.ZERO, 0.92)
	return n


## O que o freguês traz, na frente; a estação, pequena, atrás? Não: ícone de 78 px só aguenta uma ideia. Fica o objeto e um símbolo do trabalho.
func _servico(id: String, s: Dictionary) -> Node3D:
	var n := Node3D.new()
	var item: Dictionary = s.get("item", ITENS.get(id, {}))
	var de_pe := false
	if item.has("conjunto"):
		var m := MontagemOficina.montar(item)
		var f := Forma.ajustar(m, 0.40)
		n.add_child(f)
	elif item.has("roupa"):
		n.add_child(Tecido.peca_aberta(str(item["roupa"]), Color(str(COR_ROUPA.get(id, "#2F6FD6"))), Color("#F2B33D")))
		n.get_child(0).rotation_degrees.x = 62
		n.get_child(0).position.y = 0.2
	else:
		var cr: Array = item.get("cores", ["#2F6FD6", "#F2B33D"])
		n.add_child(Forma.ajustar(Forma.peca(str(item.get("modelo", "caixa_presente")), Color(str(cr[0])), Color(str(cr[1]))), 0.40))
	var alto := Forma.medida(n).end.y
	var simb := Node3D.new()
	n.add_child(simb)
	var b := Forma.medida(n)
	var passo := str((s["passos"] as Array)[SIMBOLO.get(id, 0)][0])
	match passo:
		"cabos":
			for i in 3:
				var t := TorusMesh.new()
				t.inner_radius = 0.035 + i * 0.018
				t.outer_radius = t.inner_radius + 0.014
				var a := Forma._no(t, Color(["#D9382E", "#F2B33D", "#2F6FD6"][i]), Vector3(0, 0.012 * i, 0), 0.4)
				simb.add_child(a)
			simb.add_child(Forma.caixa(Vector3(0.05, 0.03, 0.035), Color("#2A2D33"), Vector3(0.08, 0.015, 0.05)))
		"pintar":
			simb.add_child(Forma.cilindro(0.05, 0.08, Color("#F6F1E7"), Vector3(0, 0.04, 0)))
			simb.add_child(Forma.cilindro(0.045, 0.012, Color("#B8328C"), Vector3(0, 0.08, 0)))
			var p := Node3D.new()
			p.rotation_degrees = Vector3(0, 0, -28)
			p.position = Vector3(0.0, 0.08, 0)
			simb.add_child(p)
			p.add_child(Forma.cilindro(0.010, 0.17, Color("#8F6038"), Vector3(0, 0.10, 0)))
			p.add_child(Forma.cilindro(0.013, 0.03, Color("#C6CCD2"), Vector3(0, 0.015, 0)))
		"ritmo", "traco":
			simb.add_child(Forma.cilindro(0.045, 0.012, Color("#8F6038"), Vector3(0, 0.006, 0)))
			simb.add_child(Forma.cilindro(0.034, 0.075, Color("#D9382E"), Vector3(0, 0.05, 0)))
			simb.add_child(Forma.cilindro(0.045, 0.012, Color("#8F6038"), Vector3(0, 0.094, 0)))
		"posicionar", "ponto":
			for i in 2:
				var q := Forma.caixa(Vector3(0.11, 0.006, 0.11), Color(["#F2B33D", "#D9382E"][i]), Vector3(0.02 * i, 0.004 + 0.007 * i, 0.02 * i))
				q.rotation.y = 0.35 * i
				simb.add_child(q)
			for i in 5:
				var e := Forma.caixa(Vector3(0.022, 0.006, 0.075), Color("#FFF8EE"), Vector3(0.02, 0.016, 0.02))
				e.rotation.y = TAU * i / 5.0
				simb.add_child(e)
		"escolher":
			simb.add_child(Forma.caixa(Vector3(0.12, 0.012, 0.16), Color("#8F6038"), Vector3(0, 0.05, 0)))
			simb.add_child(Forma.caixa(Vector3(0.10, 0.014, 0.14), Color("#FFF8EE"), Vector3(0, 0.053, 0)))
			for i in 3:
				simb.add_child(Forma.caixa(Vector3(0.06, 0.016, 0.012), Color("#3E8A5E"), Vector3(0.008, 0.055, -0.03 + i * 0.035)))
			simb.get_child(0).get_parent().rotation_degrees.x = 38
		"equilibrio", "sequencia", "defeito":
			simb.add_child(Forma.caixa(Vector3(0.17, 0.11, 0.02), Color("#2A2D33"), Vector3(0, 0.09, 0)))
			simb.add_child(Forma.caixa(Vector3(0.15, 0.09, 0.022), Color("#16324A"), Vector3(0, 0.09, 0.001)))
			for i in 4:
				var h: float = [0.03, 0.06, 0.045, 0.07][i]
				simb.add_child(Forma.caixa(Vector3(0.02, h, 0.024), Color("#4BE0C4") if i % 2 == 0 else Color("#F2B33D"), Vector3(-0.05 + i * 0.033, 0.05 + h / 2.0, 0.003)))
			simb.add_child(Forma.caixa(Vector3(0.08, 0.035, 0.05), Color("#2A2D33"), Vector3(0, 0.017, 0)))
		"lupa":
			var t := TorusMesh.new()
			t.inner_radius = 0.05
			t.outer_radius = 0.066
			var a := Forma._no(t, Color("#50565F"), Vector3(0, 0.10, 0), 0.5)
			a.rotation_degrees.x = 70
			simb.add_child(a)
			var v := Forma.cilindro(0.051, 0.004, Color("#BFE6F5"), Vector3(0, 0.10, 0))
			v.rotation_degrees.x = 70
			simb.add_child(v)
			var c := Forma.cilindro(0.012, 0.10, Color("#8F6038"), Vector3(0.0, 0.0, 0.02))
			simb.add_child(c)
		"esfregar", "parafusos", "pecas", _:
			var cabo := Forma.cilindro(0.017, 0.10, Color("#D9382E"), Vector3(0, 0.15, 0))
			simb.add_child(cabo)
			simb.add_child(Forma.cilindro(0.007, 0.11, Color("#C6CCD2"), Vector3(0, 0.055, 0)))
			simb.rotation_degrees.z = 25
	var bs := Forma.medida(simb)
	var fator := maxf(b.size.x, b.size.y) * 0.42 / maxf(bs.size.length() * 0.62, 0.01)
	simb.scale = Vector3.ONE * fator
	simb.position = Vector3(b.end.x - b.size.x * 0.06, b.position.y, b.end.z + bs.size.z * fator * 0.35)
	return n


## Serviço de encomenda não tem o item de ninguém: aqui diz o que mostrar.
const ITENS := {"faxina_console": {"conjunto": "console"}, "rede_casa": {"modelo": "tipo:roteador", "cores": ["#F5F5F5", "#2F6FD6"]}, "uniforme_varzea": {"modelo": "tipo:camisa_time_faixa", "cores": ["#1F7A4D", "#F2B33D"]},
	"luva_perfeita": {"modelo": "tipo:luva_goleiro", "cores": ["#D9382E", "#F5F5F5"]}, "jaqueta_personal": {"modelo": "tipo:jaqueta_jeans", "cores": ["#3E5C8A", "#F2B33D"]}, "pares_meia": {"modelo": "tipo:meia_par", "cores": ["#5FA08A", "#F5F5F5"]},
	"mesa_da_vitrine": {"modelo": "tipo:sueter", "cores": ["#D9382E", "#F5F5F5"]}, "diorama": {"conjunto": "figura2"}, "figurinha_repetida": {"modelo": "tab_carta", "cores": ["#2F6FD6", "#F2B33D"]}, "narrar_mesa": {"modelo": "tab_dado", "cores": ["#8C4FB0", "#F5F5F5"]}}
const COR_ROUPA := {"camiseta_estampada": "#F6F1E7", "ajuste_cintura": "#3E5C8A", "remendo_estiloso": "#3E5C8A", "montar_look": "#B0305C", "look_festa": "#8C4FB0", "barra_da_capa": "#8C4FB0", "camiseta_fa": "#2A2D33"}
const SIMBOLO := {"revisao_bike": 0, "look_festa": 2, "jaqueta_personal": 1, "diorama": 1, "conector_carga": 1, "rede_casa": 0, "narrar_mesa": 1}
