class_name MaoViva
extends Node3D
## A mão (ou o par de pés) do Duet com as unhas vivas em cima: veste cada nó `unha_*` com a UnhaViva dele, põe esmalte, cutícula e
## enfeite como filhos e as manchas da pele por cima da mão. Serve no palco, na foto do pedido e no antes e depois.

const NOS := {"mao": ["unha_1", "unha_2", "unha_3", "unha_4", "unha_5"],
	"pes": ["unha_e5", "unha_e4", "unha_e3", "unha_e2", "unha_e1", "unha_d1", "unha_d2", "unha_d3", "unha_d4", "unha_d5"]}  # da esquerda pra direita na tela
const ESCALA := {"mao": 1.5, "pes": 1.4}
const MODELO := {"mao": "mao_chibi", "pes": "pes_chibi"}
const TERRA := Color("#7A5B3E")
const TERRA_CLARA := Color("#C2A377")  # em pele escura o pó marrom sumia
const PO_DE_LIXA := Color("#FBF0E6")
const SECA := Color("#FFF2E4")

static var _mancha_tex: Texture2D
static var _sh_unha: Shader
static var _sh_esmalte: Shader

var parte := "mao"
var unhas: Array = []  # de UnhaViva
var nos: Array[MeshInstance3D] = []
var manchas: Array = []  # {x, z, e, tipo ("po" ou "seca"), q} + {p, n} já no lugar
var _esmaltes: Array[MeshInstance3D] = []
var _cuts: Array[MeshInstance3D] = []
var _enfeites: Array[MeshInstance3D] = []
var _mm: MultiMeshInstance3D
var _escura := false


static func criar(p_parte: String, p_unhas: Array, pele: Color, p_manchas: Array = []) -> MaoViva:
	var r := MaoViva.new()
	r.parte = p_parte
	r.unhas = p_unhas
	r._montar(pele)
	r._por_manchas(p_manchas)
	r.atualizar()
	return r


func _montar(pele: Color) -> void:
	scale = Vector3.ONE * float(ESCALA[parte])
	_escura = pele.get_luminance() < 0.42
	var m := Visuais.modelo("oficina", MODELO[parte], "", Vector3(0.2, 0.1, 0.3), {"cru": true})
	add_child(m)
	var natural: Texture2D
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s) as StandardMaterial3D
			if mat == null:
				continue
			if mat.resource_name.ends_with("_pintura"):
				var c := mat.duplicate() as StandardMaterial3D
				c.albedo_color = pele
				mi.set_surface_override_material(s, c)
			elif mat.resource_name.ends_with("_detalhe"):
				natural = mat.albedo_texture
	if _sh_unha == null:
		_sh_unha = load("res://src/oficina/salao/unha.gdshader")
		_sh_esmalte = load("res://src/oficina/salao/esmalte.gdshader")
	var da_pele := StandardMaterial3D.new()
	da_pele.albedo_color = pele
	da_pele.vertex_color_use_as_albedo = true
	da_pele.roughness = 0.62
	for k in (NOS[parte] as Array).size():
		var no := m.find_child(NOS[parte][k], true, false) as MeshInstance3D
		nos.append(no)
		var u: UnhaViva = unhas[k]
		u.tudo_sujo()
		u.atualizar()
		no.mesh = u.malha
		for s in no.get_surface_override_material_count():
			no.set_surface_override_material(s, null)
		var mu := ShaderMaterial.new()
		mu.shader = _sh_unha
		mu.set_shader_parameter("natural", natural)
		mu.set_shader_parameter("mapa", u.tex_mapa)
		no.material_override = mu
		var me := ShaderMaterial.new()
		me.shader = _sh_esmalte
		me.set_shader_parameter("tinta", u.tex_tinta)
		me.set_shader_parameter("mapa", u.tex_mapa)
		_esmaltes.append(_filho(no, u.malha_esmalte, me))
		_cuts.append(_filho(no, u.malha_cuticula, da_pele))
		_enfeites.append(_filho(no, null, null))
		_enfeites[-1].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _filho(pai: Node3D, malha: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


## O que mudou nas unhas aparece.
func atualizar() -> void:
	for k in unhas.size():
		var u: UnhaViva = unhas[k]
		u.atualizar()
		var m := _esmaltes[k].material_override as ShaderMaterial
		m.set_shader_parameter("ponta", u.ponta)
		m.set_shader_parameter("comprimento", u.comprimento())
		m.set_shader_parameter("curado", 1.0 if u.curado else 0.0)
		m.set_shader_parameter("cura", u.cura if not u.curado else 1.0)
		m.set_shader_parameter("passou", u.passou)
		m.set_shader_parameter("relevo", u.relevo)
		var n := nos[k].material_override as ShaderMaterial
		n.set_shader_parameter("relevo", u.relevo)
		n.set_shader_parameter("emenda", 1.0 if u.emenda else 0.0)
		n.set_shader_parameter("comprimento", u.comprimento())
		n.set_shader_parameter("material", Color(MaterialUnha.MATERIAIS[u.material]["cor"]) if u.material != "" else Color(1, 1, 1, 0))
		n.set_shader_parameter("terra", PO_DE_LIXA if u.po_claro else Color(0.42, 0.33, 0.24))
		_por_enfeite(k)


func clarao(k: int, v: float) -> void:
	(_esmaltes[k].material_override as ShaderMaterial).set_shader_parameter("clarao", v)


func _por_enfeite(k: int) -> void:
	var u: UnhaViva = unhas[k]
	var e := _enfeites[k]
	e.visible = u.enfeite != ""
	if not e.visible:
		return
	e.mesh = UnhaViva.malha_enfeite(u.enfeite)
	e.transform = lugar_do_enfeite(u, u.onde)


static func lugar_do_enfeite(u: UnhaViva, onde: Vector2) -> Transform3D:
	var p := u.lugar(onde.x, onde.y, 0.040)
	var n := UnhaViva.normal(p.x, -p.z)
	var tam := 1.1 * clampf(u.largura(onde.y) * 1.25, 0.45, 1.0)
	var x := n.cross(Vector3(0, 0, 1)).normalized() * -1.0
	x = Vector3(n.y, -n.x, 0).normalized()
	return Transform3D(Basis(x, n, x.cross(n)).scaled(Vector3.ONE * tam), p)


# --- A pele -----------------------------------------------------------------------------------------------

## Sorteia onde fica cada mancha: no dorso, longe das unhas. {x, z} no espaço do modelo.
static func sortear_manchas(p_parte: String, rng: RandomNumberGenerator, po: int, secas: int) -> Array:
	var r := []
	var area := [Rect2(-0.060, 0.0, 0.110, 0.085)] if p_parte == "mao" else [Rect2(-0.140, 0.005, 0.085, 0.060), Rect2(0.055, 0.005, 0.085, 0.060)]
	for k in po + secas:
		var melhor := Vector2.ZERO
		var longe := -1.0
		for tenta in 12:  # a que ficar mais longe das outras
			var a: Rect2 = area[k % area.size()]
			var p := a.position + Vector2(rng.randf(), rng.randf()) * a.size
			var d := 1.0
			for o: Dictionary in r:
				d = minf(d, Vector2(o["x"], o["z"]).distance_to(p))
			if d > longe:
				longe = d
				melhor = p
		r.append({"x": melhor.x, "z": melhor.y, "e": rng.randf_range(0.022, 0.034), "giro": rng.randf() * TAU, "tipo": "po" if k < po else "seca", "q": 1.0})
	return r


## Solta cada ponto {x, z} de cima e diz onde ele encosta na pele: ganha "p" e "n". Os que caem fora somem da lista.
func pousar(lista: Array) -> Array:
	var peles := find_children("pele*", "MeshInstance3D", true, false)
	for m: Dictionary in lista:
		for mi: MeshInstance3D in peles:
			var t := (mi.get_parent() as Node3D).transform * mi.transform if mi.get_parent() != get_child(0) else mi.transform
			var de := t.affine_inverse() * Vector3(m["x"], 0.3, m["z"])
			var bate := mi.mesh.generate_triangle_mesh().intersect_ray(de, Vector3.DOWN)
			if not bate.is_empty():
				m["p"] = t * (bate["position"] as Vector3)
				m["n"] = (t.basis * (bate["normal"] as Vector3)).normalized()
	return lista.filter(func(m): return m.has("p"))


func _por_manchas(lista: Array) -> void:
	manchas = lista
	if lista.is_empty():
		return
	manchas = pousar(lista)
	_mm = MultiMeshInstance3D.new()
	_mm.multimesh = MultiMesh.new()
	_mm.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_mm.multimesh.use_colors = true
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	_mm.multimesh.mesh = q
	_mm.multimesh.instance_count = manchas.size()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tex_mancha()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 1.0
	mat.render_priority = 1
	_mm.material_override = mat
	_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mm)
	pintar_manchas()


func pintar_manchas() -> void:
	for k in manchas.size():
		var m: Dictionary = manchas[k]
		var n: Vector3 = m["n"]
		var x := n.cross(Vector3(sin(m["giro"]), 0, cos(m["giro"]))).normalized()
		_mm.multimesh.set_instance_transform(k, Transform3D(Basis(x, n, x.cross(n)).scaled(Vector3.ONE * float(m["e"])), (m["p"] as Vector3) + n * 0.0016))
		var c: Color = SECA if m["tipo"] != "po" else (TERRA_CLARA if _escura else TERRA)
		_mm.multimesh.set_instance_color(k, Color(c, float(m["q"]) * (0.62 if m["tipo"] == "po" else 0.80)))


## Um borrão de beirada mole e furadinho, feito uma vez só.
static func _tex_mancha() -> Texture2D:
	if _mancha_tex == null:
		var ruido := FastNoiseLite.new()
		ruido.seed = 7
		ruido.frequency = 0.055
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
				var n := ruido.get_noise_2d(x, y)
				img.set_pixel(x, y, Color(1, 1, 1, smoothstep(0.0, 0.42, 0.86 - d + n * 0.55) * clampf(0.78 + n * 0.8, 0.35, 1.0) * smoothstep(1.0, 0.86, d)))
		img.generate_mipmaps()
		_mancha_tex = ImageTexture.create_from_image(img)
	return _mancha_tex
