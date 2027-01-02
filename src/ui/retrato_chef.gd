class_name RetratoChef
extends SubViewportContainer
## O seu personagem de avental, em 3D, com o chapéu escolhido no vestiário (prêmio de nível).
## Aparece no vestiário (pausa) e no fechamento do dia. O jogo é em primeira pessoa: é aqui que você se vê.

var _palco: Node3D
var _corpo: Node3D
var _chapeu_no: Node3D
var girar := true
var gesto := "feliz"

const ALTURA_NO_OSSO := 0.3  # do osso da cabeça até o topo da cabeça (unidades do esqueleto)


static func criar(tamanho := Vector2(260, 300)) -> RetratoChef:
	var r := RetratoChef.new()
	r.custom_minimum_size = tamanho
	r.stretch = true
	return r


func _ready() -> void:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	_palco = Node3D.new()
	vp.add_child(_palco)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 1.1, 4.7)
	vp.add_child(cam)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.7, 0.4, 0)
	vp.add_child(sol)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFE9D2")
	amb.environment.ambient_light_energy = 0.55
	vp.add_child(amb)
	vestir(Jogo.personagem, Jogo.aparencia, Jogo.chapeu, gesto)


## Troca a pessoa e as cores na hora (criação do personagem e vestiário).
func vestir(personagem: String, aparencia: Dictionary, chapeu_id := "", gesto := "feliz") -> void:
	var giro := 0.0  # o modelo vem de costas (girado pro mundo): aqui fica de frente pra câmera
	if _corpo != null:
		giro = _corpo.rotation.y
		_corpo.free()
	_chapeu_no = null
	_corpo = Aparencia.boneco(personagem, aparencia)
	_corpo.rotation.y = giro
	_palco.add_child(_corpo)
	Visuais.animar(_corpo, gesto, "parado")
	mostrar(chapeu_id, GuardaRoupa.tinta_da_peca(aparencia, chapeu_id))


func mostrar(id_chapeu: String, tinta := "") -> void:
	if _chapeu_no != null:
		_chapeu_no.queue_free()
		_chapeu_no = null
	if _corpo == null:
		return
	# o chapéu que vem no modelo do cozinheiro atravessa o cabelo: sai, entra o do vestiário
	for n in _corpo.find_children("chapeu_*", "", true, false):
		(n as Node3D).visible = false
	if id_chapeu == "":
		return
	_chapeu_no = RetratoChef.chapeu(id_chapeu, tinta)
	if _chapeu_no == null:
		return
	var esq := _corpo.find_children("*", "Skeleton3D", true, false)
	if not esq.is_empty() and (esq[0] as Skeleton3D).find_bone("head") >= 0:
		var osso := BoneAttachment3D.new()
		osso.bone_name = "head"
		esq[0].add_child(osso)
		osso.add_child(_chapeu_no)
		_chapeu_no.position = Vector3(0, ALTURA_NO_OSSO, 0.01)
		_chapeu_no.scale = Vector3.ONE * escala_do_chapeu(_chapeu_no)  # cabeça grande do boneco
		_chapeu_no = osso  # some junto na troca
		return
	var topo := Vitrine.caixa_de(_corpo).end.y * _corpo.scale.y
	_chapeu_no.position = Vector3(0, topo - 0.07, 0.0)
	_palco.add_child(_chapeu_no)


static func escala_do_chapeu(c: Node3D) -> float:
	return float(c.get_meta("escala", 1.15 if c.has_meta("modelo") else 1.4))


## Chapéu feito no código até o Duet mandar os modelos (bone, chef, dourado). null = cabeça descoberta: "", "sem" ou um id que
## não existe (o de chef é só pra quem pede "chef").
static func chapeu(id: String, tinta := "") -> Node3D:
	var do_guarda_roupa := GuardaRoupa.chapeu(id, tinta)
	if do_guarda_roupa != null:
		return do_guarda_roupa
	var modelo := Visuais.caminho("produto", "chapeu_" + id, "uniforme")
	if not id in ["bone", "chef", "dourado"] and not ResourceLoader.exists(modelo):
		return null
	var raiz := Node3D.new()
	raiz.name = "Chapeu"
	if ResourceLoader.exists(modelo):
		var no := Visuais.modelo("produto", "chapeu_" + id, "uniforme", Vector3(0.3, 0.3, 0.3))
		# o dourado é metálico: sem reflexo (celular, gl_compatibility) metal fica preto. Brilho vem do specular.
		for mi in no.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for s in m.mesh.get_surface_count():
				var mat := m.get_active_material(s) as BaseMaterial3D
				if mat != null and mat.metallic > 0.2:
					mat = mat.duplicate()
					mat.metallic = 0.15
					mat.roughness = minf(mat.roughness, 0.35)
					m.set_surface_override_material(s, mat)
		raiz.add_child(no)
		raiz.set_meta("modelo", true)
		return raiz
	var cor := Color("#E4572E") if id == "bone" else (Color("#F2C94C") if id == "dourado" else Color("#FFFDF6"))
	var mat := Visuais.material(cor)
	if id == "bone":
		var copa := MeshInstance3D.new()
		var esfera := SphereMesh.new()
		esfera.radius = 0.15
		esfera.height = 0.15
		esfera.is_hemisphere = true
		copa.mesh = esfera
		copa.material_override = mat
		raiz.add_child(copa)
		var aba := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.2, 0.012, 0.13)
		aba.mesh = caixa
		aba.material_override = mat
		aba.position = Vector3(0, 0.005, 0.17)
		raiz.add_child(aba)
		return raiz
	var faixa := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.13
	cil.bottom_radius = 0.125
	cil.height = 0.13
	faixa.mesh = cil
	faixa.material_override = mat
	faixa.position.y = 0.065
	raiz.add_child(faixa)
	var fofo := MeshInstance3D.new()
	var bola := SphereMesh.new()
	bola.radius = 0.19
	bola.height = 0.22
	fofo.mesh = bola
	fofo.material_override = mat
	fofo.position.y = 0.19
	raiz.add_child(fofo)
	return raiz


func _process(delta: float) -> void:
	if girar and _palco != null:
		_palco.rotation.y = sin(Time.get_ticks_msec() / 1400.0) * 0.5
