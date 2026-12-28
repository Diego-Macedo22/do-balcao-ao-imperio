class_name JanelaParede
extends PortaParede
## Janela ou vitrine instalada numa parede, original ou construída. É uma abertura como a porta (encaixe, compra, mover e vender
## são os mesmos), só que com peitoril, vidro e sem passagem. O desenho é todo por código, a partir de data/construcao.json:
##   "porta": {"vao": [largura, altura do alto], "peitoril": altura de baixo, "janela": {"cor", "colunas", "linhas", "perfil",
##             "soleira": prof., "floreira": true, "toldo": [cor, cor], "arco": true}}

const FORA := 0.02  # quanto o caixilho passa da parede, de cada lado

static var _caixilhos := {}
static var _vidro: StandardMaterial3D
static var _pano: StandardMaterial3D


func preparar() -> void:
	set_process(false)


static func montar_desenho(id: String, opcoes: Dictionary, t: Vector3, dona: PortaParede) -> Node3D:
	var cfg := dados_porta(id)
	var raiz := Node3D.new()
	raiz.name = "Visual"
	var frente := str(opcoes.get("ladrilho", "parede_creme_cozy"))
	var tras := str(opcoes.get("ladrilho_tras", frente))
	var parede := MeshInstance3D.new()
	parede.name = "ParedeComVao"
	parede.mesh = malha_com_vao(frente, tras, t, cfg, dona._pontas if dona != null else Vector2.ZERO)
	raiz.add_child(parede)
	if dona != null:
		dona._cfg = cfg
		dona._parede = parede
		dona._tintas = [frente, tras]
	var caixilho := MeshInstance3D.new()
	caixilho.name = "Caixilho"
	caixilho.mesh = _caixilho(id, cfg)
	raiz.add_child(caixilho)
	var v: Array = cfg["vao"]
	var y0 := float(cfg.get("peitoril", 0.9))
	var vidro := MeshInstance3D.new()
	vidro.name = "Vidro"
	var q := QuadMesh.new()
	q.size = Vector2(float(v[0]), float(v[1]) - y0)
	vidro.mesh = q
	vidro.position = Vector3(float(cfg.get("centro", 0.0)), (float(v[1]) + y0) / 2.0, 0)
	vidro.material_override = _material_do_vidro()
	vidro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(vidro)
	return raiz


## Na maquete da Obra a janela baixa junto com a parede: caixilho sozinho no ar não ajuda ninguém.
func nos_da_parede() -> Node3D:
	return visual


func _esticar_pontas() -> void:
	super()
	if _parede != null and visual != null:
		visual.remove_meta("altura_corte")


static func _material_do_vidro() -> StandardMaterial3D:
	if _vidro == null:
		_vidro = StandardMaterial3D.new()
		_vidro.resource_name = "vidro_janela"
		_vidro.albedo_color = Color(0.78, 0.92, 0.97, 0.2)
		_vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_vidro.cull_mode = BaseMaterial3D.CULL_DISABLED
		_vidro.roughness = 0.08
		_vidro.metallic_specular = 0.7
	return _vidro


static func _caixilho(id: String, cfg: Dictionary) -> ArrayMesh:
	if _caixilhos.has(id):
		return _caixilhos[id]
	if _pano == null:
		_pano = StandardMaterial3D.new()
		_pano.vertex_color_use_as_albedo = true
		_pano.vertex_color_is_srgb = true
		_pano.roughness = 0.7
	var j: Dictionary = cfg["janela"]
	var v: Array = cfg["vao"]
	var larg := float(v[0])
	var y0 := float(cfg.get("peitoril", 0.9))
	var y1 := float(v[1])
	var alto := y1 - y0
	var cor := Color(str(j.get("cor", "#FFF6E6")))
	var p := float(j.get("perfil", 0.07))
	var z := 0.2 + FORA * 2.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var meio := (y0 + y1) / 2.0
	for s in [-1.0, 1.0]:
		Fachada._caixa(st, Vector3(s * (larg / 2.0 - p / 2.0 + 0.02), meio, 0), Vector3(p + 0.04, alto + 0.04, z), cor)
	Fachada._caixa(st, Vector3(0, y1 - p / 2.0 + 0.02, 0), Vector3(larg + 0.04, p + 0.04, z), cor)
	Fachada._caixa(st, Vector3(0, y0 + p / 2.0 - 0.02, 0), Vector3(larg + 0.04, p + 0.04, z), cor.darkened(0.06))
	var fino := float(j.get("fino", p * 0.55))
	for k in range(1, int(j.get("colunas", 1))):
		Fachada._caixa(st, Vector3(-larg / 2.0 + larg * k / int(j["colunas"]), meio, 0), Vector3(fino, alto, 0.06), cor)
	for k in range(1, int(j.get("linhas", 1))):
		Fachada._caixa(st, Vector3(0, y0 + alto * float(j.get("travessa", float(k) / int(j["linhas"]))), 0), Vector3(larg, fino, 0.06), cor)
	var sol := float(j.get("soleira", 0.0))
	if sol > 0.0:
		for s in [-1.0, 1.0]:
			Fachada._caixa(st, Vector3(0, y0 - 0.03, s * (0.1 + sol / 2.0)), Vector3(larg + 0.2, 0.05, sol), cor.lightened(0.05))
	if j.get("floreira", false):  # do lado de fora e do de dentro ela fica igual: serve pra qualquer lado da parede
		var x := -larg / 2.0 + 0.12
		Fachada._caixa(st, Vector3(0, y0 - 0.1, 0.24), Vector3(larg + 0.06, 0.18, 0.2), Color("#A8623F"))
		Fachada._caixa(st, Vector3(0, y0 - 0.02, 0.24), Vector3(larg + 0.1, 0.04, 0.24), Color("#8A4E30"))
		var i := 0
		while x < larg / 2.0 - 0.06:
			Fachada._bolha(st, Vector3(x, y0 + 0.05, 0.24), 0.1, Color("#5B9A4B").lightened(0.08 * (i % 2)))
			Fachada._bolha(st, Vector3(x + 0.04, y0 + 0.14, 0.27), 0.05, [Color("#F2637E"), Color("#FFD15C"), Color("#FFFFFF")][i % 3])
			x += 0.15
			i += 1
	if j.has("toldo"):
		var cores: Array = j["toldo"]
		var n := maxi(roundi((larg + 0.3) / 0.25), 3)
		var w := (larg + 0.3) / n
		for k in n:
			var a := -(larg + 0.3) / 2.0 + w * k
			var c := Color(str(cores[k % 2]))
			var pts := [Vector3(a, y1 + 0.24, 0.11), Vector3(a + w, y1 + 0.24, 0.11), Vector3(a + w, y1 - 0.02, 0.62), Vector3(a, y1 - 0.02, 0.62)]
			Fachada._face(st, pts, c)
			pts.reverse()
			Fachada._face(st, pts, c.darkened(0.2))
			var barra := [Vector3(a, y1 - 0.02, 0.62), Vector3(a + w, y1 - 0.02, 0.62), Vector3(a + w, y1 - 0.13, 0.62), Vector3(a, y1 - 0.13, 0.62)]
			Fachada._face(st, barra, c)
			barra.reverse()
			Fachada._face(st, barra, c.darkened(0.2))
	var m := st.commit()
	m.surface_set_material(0, _pano)
	_caixilhos[id] = m
	return m
