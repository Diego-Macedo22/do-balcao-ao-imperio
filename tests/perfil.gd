extends "res://tests/comparar.gd"
## O raio-x de uma cena: o que ela desenha, o que ela guarda na memória, quem trabalha a cada quadro e o que sobra depois que os
## fregueses vão embora. Imprime um resumo e guarda tudo num JSON (uma chave por cena: dá pra rodar uma de cada vez no mesmo
## arquivo). O desenho da memória sai de fontes_dados/perfil_treemap.py.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-method gl_compatibility --rendering-driver opengl3 --fixed-fps 60 \
##   res://tests/perfil.tscn -- <saida.json> <cena> <perfil> [celular] [ciclos=6] [sem_grupos] [qualidades]
## Cenas: lanchonete, cidade, quiosque, salao, roupas (e as outras do comparar). `qualidades`: mede também as quatro, trocando na hora.
## (Placa por software: contagem e memória valem igual no celular; o tempo só serve pra comparar uma coisa com a outra.)

const VISTAS := {"quiosque": ["deck", "dentro"], "cidade": ["rua", "frente"]}
const MAIORES := 15

var fora := {}  # o que vai pro JSON


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var saida := a[0]
	var ciclos := 6
	for x in a:
		if x.begins_with("ciclos="):
			ciclos = int(x.trim_prefix("ciclos="))
	await _montar()
	pasta = saida.get_base_dir()
	DirAccess.make_dir_recursive_absolute(pasta)
	loja.ceu.definir_hora(hora)
	fora = {"cena": cena, "perfil": perfil, "celular": "celular" in a, "assados": ModelosProntos.ligado}
	await _vivos()
	if ciclos > 0:
		await _vazamento(ciclos)
	_congelar()
	var vistas := _vistas()
	var quais: Array = VISTAS.get(cena, ["salao", "balcao"])
	fora["vistas"] = {}
	for v: Array in vistas:
		if v[0] in quais:
			await _vista(v, v[0] == quais[0] and not "sem_grupos" in a)
	await _memoria()
	if "qualidades" in a:
		await _qualidades(vistas.filter(func(v): return v[0] == quais[0])[0])
	_guardar(saida)
	_contar()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


func _info(qual: int) -> int:
	return RenderingServer.get_rendering_info(qual)


func _mb(b: float) -> float:
	return snappedf(b / 1048576.0, 0.01)


# --- Quem trabalha a cada quadro -----------------------------------------------------------------------------

func _vivos() -> void:
	for i in 30:
		await get_tree().process_frame
	var r := {"process": {}, "fisica": {}, "animacoes": 0, "animacoes_fora_da_vista": 0, "animacoes_escondidas": 0, "esqueletos": 0, "esqueletos_visiveis": 0,
		"colisores": 0, "corpos": 0, "luzes": 0, "luzes_acesas": 0, "particulas": 0, "textos_3d": 0, "subtelas": 0}
	var ritmos := {1: 0, 2: 0, 4: 0}
	for n in get_tree().root.find_children("*", "", true, false):
		var quem := (n.get_script() as Script).resource_path.get_file() if n.get_script() != null and (n.get_script() as Script).resource_path != "" else n.get_class()
		if n.can_process() and n.is_processing():
			r["process"][quem] = int(r["process"].get(quem, 0)) + 1
		if n.can_process() and n.is_physics_processing():
			r["fisica"][quem] = int(r["fisica"].get(quem, 0)) + 1
		if n is AnimationPlayer and (n as AnimationPlayer).is_playing() and (n as AnimationPlayer).is_active() and n.can_process():
			r["animacoes"] += 1
			var corpo := n.get_parent() as Node3D
			if corpo != null and not corpo.is_visible_in_tree():
				r["animacoes_escondidas"] += 1
			elif corpo != null and Olho.ritmo(corpo.global_position) == 4:
				r["animacoes_fora_da_vista"] += 1
		if n is Skeleton3D:
			r["esqueletos"] += 1
			r["esqueletos_visiveis"] += int((n as Skeleton3D).is_visible_in_tree())
		r["colisores"] += int(n is CollisionShape3D)
		r["corpos"] += int(n is CollisionObject3D)
		if n is Light3D:
			r["luzes"] += 1
			r["luzes_acesas"] += int((n as Light3D).is_visible_in_tree())
		r["particulas"] += int((n is CPUParticles3D or n is GPUParticles3D) and (n as Node3D).is_visible_in_tree() and n.get("emitting"))
		r["textos_3d"] += int(n is Label3D and (n as Label3D).is_visible_in_tree() and (n as Label3D).text != "")
		r["subtelas"] += int(n is SubViewport)
		if n is Cliente or n is Funcionario:
			ritmos[Olho.ritmo((n as Node3D).global_position)] += 1
	r["npcs"] = {"fregueses": loja.clientes.size(), "equipe": loja.funcionarios_nos.size(), "por_ritmo": ritmos}
	if loja.vida != null and loja.vida._montada:
		r["npcs"]["rua"] = loja.vida.contas()
	fora["vivos"] = r


# --- O que sobra quando o freguês vai embora ------------------------------------------------------------------

func _conta() -> Dictionary:
	return {"objetos": Performance.get_monitor(Performance.OBJECT_COUNT), "nos": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"recursos": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), "orfaos": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"memoria_MB": _mb(OS.get_static_memory_usage()), "video_MB": _mb(_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))}


## Ninguém mais entra sozinho, e cada volta traz cinco fregueses e manda todos embora. Os primeiros enchem as memórias de
## modelo; o que continuar subindo depois disso é vazamento.
func _vazamento(ciclos: int) -> void:
	var voltas := []
	Engine.time_scale = 4.0
	for c: Node in loja.get_children():
		if c is Funcionario:
			c.process_mode = Node.PROCESS_MODE_DISABLED  # a equipe trabalhando muda a conta
	for k in ciclos + 1:
		if k > 0:
			for i in 5:
				loja._novo_cliente()
			loja._proximo_cliente = 1.0e9
			await get_tree().create_timer(3.0).timeout
		for c: Cliente in loja.clientes.duplicate():
			if is_instance_valid(c):
				loja.fila_pedido.erase(c)
				loja.esperando.erase(c)
				loja.liberar_assento(c)
				if c.pedido != null:
					loja.tickets.erase(c.pedido)
				loja.cliente_saiu(c)
				c.queue_free()
		Eventos.pedidos_mudaram.emit()
		loja._proximo_cliente = 1.0e9
		await get_tree().create_timer(4.0).timeout
		voltas.append(_conta())
	Engine.time_scale = 1.0
	fora["ciclos"] = voltas
	for i in 5:
		loja._novo_cliente()
	Engine.time_scale = 3.0
	await get_tree().create_timer(12.0).timeout
	Engine.time_scale = 1.0


# --- O que é desenhado -------------------------------------------------------------------------------------

## Um quadro (o mais rápido de `n`) e as contas dele.
func _quadro(n := 4) -> Dictionary:
	RenderingServer.render_loop_enabled = true
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var ms := INF
	var cpu := INF
	for i in n:
		var t := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		ms = minf(ms, (Time.get_ticks_usec() - t) / 1000.0)
		cpu = minf(cpu, RenderingServer.viewport_get_measured_render_time_cpu(vp))
	var r := {"quadro_ms": snappedf(ms, 0.1), "cpu_desenho_ms": snappedf(cpu, 0.01), "video_MB": _mb(_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)),
		"textura_MB": _mb(_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)), "malha_MB": _mb(_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED))}
	# neste renderizador o "visto" já vem com os desenhos da sombra somados (os triângulos dela, não)
	for par: Array in [["visto", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE], ["sombra", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW], ["interface", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS]]:
		r[par[0]] = {"objetos": RenderingServer.viewport_get_render_info(vp, par[1], RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME),
			"triangulos": RenderingServer.viewport_get_render_info(vp, par[1], RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
			"desenhos": RenderingServer.viewport_get_render_info(vp, par[1], RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)}
	RenderingServer.render_loop_enabled = false
	return r


func _vista(v: Array, com_grupos: bool) -> void:
	cam.look_at_from_position(v[1], v[2])
	loja.ceu.olho = v[1]
	if loja.vida != null:
		loja.vida.visible = true
	var r: Dictionary = await _quadro()
	get_viewport().get_texture().get_image().save_png("%s/perfil_%s_%s_%s.png" % [pasta, cena, v[0], perfil])
	r["quem"] = _quem_desenha()
	fora["vistas"][v[0]] = r
	r["lampadas_em"] = _lampadas_por_malha()
	await _so_a_sombra(r)
	if com_grupos:
		await _por_grupo(r)


## Cada lâmpada acesa entra na conta de todo pixel da malha que a caixa dela toca, mesmo que a luz não chegue lá: quantas
## malhas à vista levam lâmpada, por família, e quantas lâmpadas em média.
func _lampadas_por_malha() -> Dictionary:
	var vistos := {}
	for id in RenderingServer.instances_cull_convex(cam.get_frustum(), cam.get_world_3d().scenario):
		vistos[id] = true
	var r := {}
	for l: Light3D in loja.find_children("*", "Light3D", true, false):
		if l is DirectionalLight3D or not l.is_visible_in_tree():
			continue
		for id in RenderingServer.instances_cull_aabb(l.global_transform * l.get_aabb(), cam.get_world_3d().scenario):
			var g := instance_from_id(id) as GeometryInstance3D
			if g != null and vistos.has(id) and g.layers & l.light_cull_mask and g.is_visible_in_tree():
				var f := _familia(g)
				r[f] = int(r.get(f, 0)) + 1
				if f in ["cidade", "praia"] or g.get_aabb().size.length() > 15.0:
					var k := "grande: " + str(g.name)
					r[k] = int(r.get(k, 0)) + 1
	return r


## Quanto dos desenhos é só da sombra do sol: o mesmo quadro sem ela.
func _so_a_sombra(r: Dictionary) -> void:
	r["desenhos_da_sombra"] = 0
	for sol: DirectionalLight3D in loja.find_children("*", "DirectionalLight3D", true, false):
		if sol.shadow_enabled:
			sol.shadow_enabled = false
			r["desenhos_da_sombra"] = r["visto"]["desenhos"] - int((await _quadro(3))["visto"]["desenhos"])
			sol.shadow_enabled = true


## De que família é esse nó: pro resumo de quem pesa.
func _familia(n: Node) -> String:
	var p := n
	while p != null and p != loja:
		if p is Cliente:
			return "fregueses"
		if p is Funcionario:
			return "equipe"
		if p is Jogador:
			return "jogador"
		if p is VidaCidade:
			return "rua viva"
		if p is Cidade:
			return "praia" if n.is_in_group("praia") else "cidade"
		if p is Ceu:
			return "céu"
		if p is ObjetoLoja:
			return "móveis"
		p = p.get_parent()
	return "praia" if n.is_in_group("praia") else "loja"


func _dono(n: Node) -> String:
	var p := n
	while p.get_parent() != null and p.get_parent() != loja and not p is ObjetoLoja and not p.get_parent() is Cidade and not p.get_parent() is VidaCidade and not p.get_parent() is Multidao:
		p = p.get_parent()
	var id := str(p.get("id_peca")) if p is ObjetoLoja else ""
	return id if id != "" else str(p.name).rstrip("0123456789")


func _desenhaveis() -> Array:
	return loja.find_children("*", "GeometryInstance3D", true, false).filter(func(g: GeometryInstance3D) -> bool: return g.is_visible_in_tree() and not (g is Label3D and (g as Label3D).text == ""))


func _material_de(g: GeometryInstance3D, m: Mesh, s: int) -> Material:
	if g.material_override != null:
		return g.material_override
	if g is MeshInstance3D and (g as MeshInstance3D).mesh == m and (g as MeshInstance3D).get_surface_override_material(s) != null:
		return (g as MeshInstance3D).get_surface_override_material(s)
	return m.surface_get_material(s)


func _malha(g: GeometryInstance3D) -> Mesh:
	if g is MeshInstance3D:
		return (g as MeshInstance3D).mesh
	if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
		return (g as MultiMeshInstance3D).multimesh.mesh
	return null


func _nome_material(m: Material) -> String:
	if m == null:
		return "sem material"
	if m is ShaderMaterial:
		var c := (m as ShaderMaterial).shader
		return m.resource_name if m.resource_name != "" else (c.resource_path.get_file() if c != null and c.resource_path != "" else "shader sem nome")
	if m.resource_name != "":
		return m.resource_name
	if m.resource_path.contains("::"):
		return m.resource_path.get_file()
	return "cor lisa " + (m as BaseMaterial3D).albedo_color.to_html(false) if m is BaseMaterial3D and (m as BaseMaterial3D).albedo_texture == null else "com textura"


## Quem está dentro da câmera: superfícies (cada uma é um desenho, e outro na sombra) por família, por dono e por material.
func _quem_desenha() -> Dictionary:
	var vistos := {}
	for id in RenderingServer.instances_cull_convex(cam.get_frustum(), cam.get_world_3d().scenario):
		vistos[id] = true
	var familias := {}
	var donos := {}
	var mats := {}
	var shaders := {}
	var transparentes := 0
	var malhas := {}
	for g: GeometryInstance3D in _desenhaveis():
		if not vistos.has(g.get_instance_id()):
			continue
		var d := cam.global_position.distance_to((g.global_transform * g.get_aabb()).get_center())  # é do meio da caixa que o motor mede
		if g.visibility_range_end > 0.0 and d > g.visibility_range_end or d < g.visibility_range_begin:
			continue
		var m := _malha(g)
		var n := m.get_surface_count() if m != null else 1
		if g is MultiMeshInstance3D and ((g as MultiMeshInstance3D).multimesh == null or (g as MultiMeshInstance3D).multimesh.visible_instance_count == 0):
			continue
		var f := _familia(g)
		familias[f] = int(familias.get(f, 0)) + n
		var dono := f + ": " + _dono(g)
		donos[dono] = int(donos.get(dono, 0)) + n
		for s in n if m != null else 0:
			var mat := _material_de(g, m, s)
			if not mats.has(mat):
				mats[mat] = 0
			mats[mat] += 1
			var sh := ((mat as ShaderMaterial).shader.resource_path.get_file() if (mat as ShaderMaterial).shader.resource_path != "" else _nome_material(mat)) if mat is ShaderMaterial and (mat as ShaderMaterial).shader != null else "StandardMaterial3D"
			shaders[sh] = int(shaders.get(sh, 0)) + 1
			if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				transparentes += 1
			if m != null:
				var ch := "%s | %s" % [dono, m.resource_path.get_file() if m.resource_path != "" else m.resource_name]
				malhas[ch] = int(malhas.get(ch, 0)) + _tris(m, s) * ((g as MultiMeshInstance3D).multimesh.visible_instance_count if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh.visible_instance_count > 0 else (g as MultiMeshInstance3D).multimesh.instance_count if g is MultiMeshInstance3D else 1)
	var por_nome := {}
	var copias := {}
	for m in mats:
		var nome := _nome_material(m)
		por_nome[nome] = int(por_nome.get(nome, 0)) + int(mats[m])
		copias[nome] = int(copias.get(nome, 0)) + 1
	return {"superficies": familias.values().reduce(func(a, b): return a + b, 0), "materiais_diferentes": mats.size(), "transparentes": transparentes, "familias": _maiores(familias),
		"donos": _maiores(donos), "materiais": _maiores(por_nome), "materiais_repetidos": _maiores(copias), "shaders": _maiores(shaders), "triangulos_sem_lod": _maiores(malhas)}


func _tris(m: Mesh, s: int) -> int:
	if m is ArrayMesh:
		var i := (m as ArrayMesh).surface_get_array_index_len(s)
		return (i if i > 0 else (m as ArrayMesh).surface_get_array_len(s)) / 3
	var arr := m.surface_get_arrays(s)
	return ((arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if arr[Mesh.ARRAY_INDEX] != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3


## [[nome, quanto], ...] do maior pro menor.
func _maiores(d: Dictionary, n := MAIORES) -> Array:
	var l := d.keys()
	l.sort_custom(func(a, b): return d[a] > d[b])
	return l.slice(0, n).map(func(k): return [k, d[k]])


## Esconde uma família por vez e vê quanto o quadro encolhe.
func _por_grupo(cheio: Dictionary) -> void:
	var grupos := {}
	for g: GeometryInstance3D in _desenhaveis():
		var f := _familia(g)
		if not grupos.has(f):
			grupos[f] = []
		grupos[f].append(g)
	var outra: Dictionary = await _quadro(5)  # a primeira foto ainda compilava shader
	cheio["quadro_ms"] = minf(cheio["quadro_ms"], outra["quadro_ms"])
	cheio["cpu_desenho_ms"] = minf(cheio["cpu_desenho_ms"], outra["cpu_desenho_ms"])
	var r := {}
	for f: String in grupos:
		for g: GeometryInstance3D in grupos[f]:
			RenderingServer.instance_set_visible(g.get_instance(), false)
		r[f] = _sem(cheio, await _quadro(5))
		for g: GeometryInstance3D in grupos[f]:
			RenderingServer.instance_set_visible(g.get_instance(), true)
	var luzes := loja.find_children("*", "OmniLight3D", true, false).filter(func(l): return l.visible)
	for l: OmniLight3D in luzes:
		l.visible = false
	r["lâmpadas"] = _sem(cheio, await _quadro(5))
	for l: OmniLight3D in luzes:
		l.visible = true
	fora["por_grupo"] = r


func _sem(cheio: Dictionary, q: Dictionary) -> Dictionary:
	return {"ms": snappedf(cheio["quadro_ms"] - q["quadro_ms"], 0.1), "desenhos": cheio["visto"]["desenhos"] - q["visto"]["desenhos"],
		"triangulos": cheio["visto"]["triangulos"] + cheio["sombra"]["triangulos"] - q["visto"]["triangulos"] - q["sombra"]["triangulos"]}


# --- Memória -----------------------------------------------------------------------------------------------

func _bytes_textura(t: Texture2D) -> Array:
	if t == null or t is ViewportTexture or t is AtlasTexture:
		return []
	var formato := Image.FORMAT_RGBA8
	var mips := false
	if t is CompressedTexture2D or t is ImageTexture or t is PortableCompressedTexture2D:
		var im := RenderingServer.texture_2d_get(t.get_rid())
		if im == null or im.is_empty():
			return []
		formato = im.get_format()
		mips = im.has_mipmaps()
		return [im.get_width(), im.get_height(), formato, mips, im.get_data_size()]
	return [t.get_width(), t.get_height(), formato, mips, t.get_width() * t.get_height() * 4]


func _texturas_do(m: Material) -> Array:
	var l := []
	if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
		for u: Dictionary in (m as ShaderMaterial).shader.get_shader_uniform_list():
			var v: Variant = (m as ShaderMaterial).get_shader_parameter(u["name"])
			if v is Texture2D:
				l.append(v)
	elif m is BaseMaterial3D:
		for k in BaseMaterial3D.TEXTURE_MAX:
			if (m as BaseMaterial3D).get_texture(k) != null:
				l.append((m as BaseMaterial3D).get_texture(k))
	return l


const PASTAS := {"personagens": ["/personagem"], "céu, praia e chão": ["/texturas/ceu", "/texturas/praia"], "materiais": ["/texturas/"], "cidade": ["/cidade", "/vida"],
	"produtos": ["/produtos", "/pizzaria", "/padaria", "/mundo/", "/bar/"], "interface": ["/ui/", "/icones"], "salão": ["/salao", "/oficina"], "móveis": ["/modelos/loja"], "assados": ["/assados"]}


func _categoria(c: String) -> String:
	for k: String in PASTAS:
		if PASTAS[k].any(func(p: String) -> bool: return c.contains(p)):
			return k
	return "feitas na hora" if c == "" else "outros"


func _memoria() -> void:
	var tex := {}  # Texture2D -> usada à vista
	var malhas := {}
	var olhar := func(no: Node) -> void:
		if no is GeometryInstance3D:
			var g := no as GeometryInstance3D
			var m := _malha(g)
			if m != null:
				malhas[m] = true
				for s in m.get_surface_count():
					for t in _texturas_do(_material_de(g, m, s)):
						tex[t] = true
		if no is CanvasItem or no is Sprite3D:
			for p in no.get_property_list():
				if p["type"] == TYPE_OBJECT and p["usage"] & PROPERTY_USAGE_STORAGE:
					var v: Variant = no.get(p["name"])
					if v is Texture2D:
						tex[v] = true
	for no in get_tree().root.find_children("*", "", true, false):
		olhar.call(no)
	# o que as memórias do jogo seguram sem ninguém na cena usando
	var guardadas := {}
	var malhas_guardadas := {}
	var cenas := 0
	var caches: Array = [Visuais._mesclados, Visuais._cenas, Visuais._niveis, Visuais._icones_do_jogo, Visuais._materiais, MalhaLeve._materiais]
	for d: Dictionary in caches:
		for v: Variant in d.values():
			if v is Dictionary and v.has("mesh"):
				v = v["mesh"]
			if v is PackedScene:
				cenas += 1
				var n := (v as PackedScene).instantiate()
				for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
					malhas_guardadas[mi.mesh] = true
				n.free()
			elif v is Mesh:
				malhas_guardadas[v] = true
			elif v is Texture2D:
				guardadas[v] = true
			elif v is Material:
				for t in _texturas_do(v):
					guardadas[t] = true
	for m: Mesh in malhas_guardadas:
		for s in m.get_surface_count() if m != null else 0:
			for t in _texturas_do(m.surface_get_material(s)):
				guardadas[t] = true
	var lista := []
	var cat := {}
	var total := 0
	var parado := 0
	for t: Texture2D in tex.keys() + guardadas.keys().filter(func(x): return not tex.has(x)):
		var b := _bytes_textura(t)
		if b.is_empty():
			continue
		total += b[4]
		var em_uso := tex.has(t)
		if not em_uso:
			parado += b[4]
		var c := "textura: " + _categoria(t.resource_path) + ("" if em_uso else " (guardada)")
		cat[c] = int(cat.get(c, 0)) + b[4]
		lista.append([t.resource_path if t.resource_path != "" else "feita na hora", b[0], b[1], _formato(b[2]), b[3], _mb(b[4]), em_uso])
	lista.sort_custom(func(a, b): return a[5] > b[5])
	var malhas_l := []
	var bytes_malha := 0
	var malha_parada := 0
	for m: Mesh in malhas.keys() + malhas_guardadas.keys().filter(func(x): return not malhas.has(x)):
		if m == null or not m is ArrayMesh:
			continue
		var b := 0
		var tri := 0
		for s in m.get_surface_count():
			var d := RenderingServer.mesh_get_surface(m.get_rid(), s)
			for k: String in ["vertex_data", "attribute_data", "skin_data", "index_data"]:
				b += (d.get(k, PackedByteArray()) as PackedByteArray).size()
			for l: Dictionary in d.get("lods", []):
				b += (l["index_data"] as PackedByteArray).size()
			tri += _tris(m, s)
		bytes_malha += b
		if not malhas.has(m):
			malha_parada += b
		var nome := m.resource_path if m.resource_path != "" else m.resource_name
		if nome == "":
			for ch in Visuais._mesclados:
				if Visuais._mesclados[ch] != null and Visuais._mesclados[ch]["mesh"] == m:
					nome = ch
					break
		var c := "malha: " + _categoria(nome) + ("" if malhas.has(m) else " (guardada)")
		cat[c] = int(cat.get(c, 0)) + b
		malhas_l.append([nome if nome != "" else "feita na hora", tri, _mb(b), malhas.has(m)])
	malhas_l.sort_custom(func(a, b): return a[1] > b[1])
	var de_textura := _info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
	var de_malha := _info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)
	# o que a placa diz que usa e a busca não achou: telas do 3D, sombra, reflexo, letras, folhas de dados da placa
	cat["textura: telas, sombra, letras e o resto"] = maxi(de_textura - total, 0)
	cat["malha: esqueletos, repetidos e o resto"] = maxi(de_malha - bytes_malha, 0)
	var cat_mb := {}
	for c: String in cat:
		cat_mb[c] = _mb(cat[c])
	fora["memoria"] = {"video_MB": _mb(_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)), "textura_MB": _mb(de_textura), "malha_MB": _mb(de_malha), "sistema_MB": _mb(OS.get_static_memory_usage()),
		"texturas": lista.size(), "texturas_guardadas_MB": _mb(parado), "malhas_guardadas_MB": _mb(malha_parada), "cenas_guardadas": cenas,
		"categorias": _maiores(cat_mb, 40), "maiores_texturas": lista.slice(0, 25), "maiores_malhas": malhas_l.slice(0, 25)}


func _formato(f: int) -> String:
	return ClassDB.class_get_enum_constants("Image", "Format")[f].trim_prefix("FORMAT_")


# --- As quatro qualidades, trocadas com a loja aberta --------------------------------------------------------------

func _qualidades(v: Array) -> void:
	cam.look_at_from_position(v[1], v[2])
	var r := {}
	for q: String in Graficos.QUALIDADES + [perfil]:
		Graficos.definir(q, false)
		await get_tree().process_frame
		await get_tree().process_frame
		var c := await _quadro(3)
		var vp := get_tree().root
		c["pixels"] = roundi(vp.size.x * vp.size.y * vp.scaling_3d_scale * vp.scaling_3d_scale)
		c["escala"] = vp.scaling_3d_scale
		c["msaa"] = vp.msaa_3d
		c["luzes"] = loja.find_children("*", "OmniLight3D", true, false).filter(func(l): return l.is_visible_in_tree()).size()
		c["fps"] = Engine.max_fps
		r[q + (" (de volta)" if r.has(q) else "")] = c
	fora["qualidades"] = r


# --- Sair ----------------------------------------------------------------------------------------------------------

func _guardar(saida: String) -> void:
	var tudo := {}
	if FileAccess.file_exists(saida):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(saida))
		tudo = d if d is Dictionary else {}
	tudo[cena] = fora
	var f := FileAccess.open(saida, FileAccess.WRITE)
	f.store_string(JSON.stringify(tudo, "\t"))
	f.close()


func _contar() -> void:
	for v: String in fora["vistas"]:
		var r: Dictionary = fora["vistas"][v]
		print("PERFIL %s/%s %s: %d desenhos (%d da sombra); %d + %d triângulos; %d objetos; quadro %.0f ms (preparo %.1f); vídeo %.0f MB (textura %.0f, malha %.0f)" % [cena, v, perfil, r["visto"]["desenhos"], r["desenhos_da_sombra"],
			r["visto"]["triangulos"], r["sombra"]["triangulos"], r["visto"]["objetos"], r["quadro_ms"], r["cpu_desenho_ms"], r["video_MB"], r["textura_MB"], r["malha_MB"]])
		for k: String in ["familias", "donos", "materiais", "materiais_repetidos", "shaders", "triangulos_sem_lod"]:
			print("  %s: %s" % [k, r["quem"][k].slice(0, 10)])
		print("  lâmpadas em: %s" % [r["lampadas_em"]])
	for g: String in fora.get("por_grupo", {}):
		print("PERFIL sem %s: %s" % [g, fora["por_grupo"][g]])
	print("PERFIL vivos: %s" % [fora["vivos"]])
	for c in fora.get("ciclos", []):
		print("PERFIL ciclo: %s" % [c])
	var m: Dictionary = fora["memoria"]
	print("PERFIL memória: vídeo %.0f MB, textura %.0f, malha %.0f; guardado sem uso: %.1f de textura, %.1f de malha" % [m["video_MB"], m["textura_MB"], m["malha_MB"], m["texturas_guardadas_MB"], m["malhas_guardadas_MB"]])
	print("  categorias: %s" % [m["categorias"]])
	for t: Array in m["maiores_texturas"].slice(0, 12):
		print("  textura %s" % [t])
	for t: Array in m["maiores_malhas"].slice(0, 12):
		print("  malha %s" % [t])
	for q: String in fora.get("qualidades", {}):
		var c: Dictionary = fora["qualidades"][q]
		print("PERFIL qualidade %s: %d pixels, msaa %d, %d luzes, %d desenhos, %d triângulos, %.0f ms, textura %.0f MB" % [q, c["pixels"], c["msaa"], c["luzes"], c["visto"]["desenhos"], c["visto"]["triangulos"] + c["sombra"]["triangulos"], c["quadro_ms"], c["textura_MB"]])
