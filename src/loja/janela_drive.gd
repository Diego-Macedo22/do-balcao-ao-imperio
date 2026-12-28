class_name JanelaDrive
extends JanelaParede
## A janela do drive-thru: aberta, com prateleira dos dois lados. É por ela que se atende o interfone, se entrega o pacote e se
## recebe. Uma por loja, numa parede do lado ou de trás. Move e vende na Obra como qualquer janela; quem cuida dos carros é o DriveThru.

const PRATELEIRA := 0.97  # altura do pacote e do dinheiro
const MARCA := Color("#D9512F")

var _fora: Node3D
var _lampada: MeshInstance3D
var _sino: Node3D
var _letreiro: Label3D
var _t := 0.0


func preparar() -> void:
	virar_pra_fora()
	set_process(true)


## Pra que lado fica a rua dos carros (o contrário do meio da loja).
func pra_fora() -> Vector3:
	var n := global_basis.z * Vector3(1, 0, 1)
	var c: Vector2 = loja.retangulo_lote().get_center()
	return n.normalized() if n.dot(global_position - Vector3(c.x, global_position.y, c.y)) >= 0.0 else -n.normalized()


## Onde quem atende fica, por dentro.
func ponto_dentro() -> Vector3:
	return global_position - pra_fora() * 0.75


## O toldo, o letreiro e o aviso de dentro: vão pro lado certo, esteja a janela em que parede estiver.
func virar_pra_fora() -> void:
	if visual == null or not is_inside_tree():
		return
	if not is_instance_valid(_fora) or _fora.get_parent() != visual:
		_fora = _enfeites()
		visual.add_child(_fora)
	_fora.rotation.y = 0.0 if pra_fora().dot(global_basis.z) > 0.0 else PI
	mostrar_estado()


func _enfeites() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Fora"
	var v: Array = dados_porta(id_peca)["vao"]
	var larg := float(v[0])
	var y1 := float(v[1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 7
	var w := (larg + 0.3) / n
	for k in n:  # toldo listrado
		var a := -(larg + 0.3) / 2.0 + w * k
		var c := MARCA if k % 2 == 0 else Color("#FFF3DC")
		var pts := [Vector3(a, y1 + 0.24, 0.11), Vector3(a + w, y1 + 0.24, 0.11), Vector3(a + w, y1 + 0.02, 0.55), Vector3(a, y1 + 0.02, 0.55)]
		Fachada._face(st, pts, c)
		pts.reverse()
		Fachada._face(st, pts, c.darkened(0.2))
		var barra := [Vector3(a, y1 + 0.02, 0.55), Vector3(a + w, y1 + 0.02, 0.55), Vector3(a + w, y1 - 0.08, 0.55), Vector3(a, y1 - 0.08, 0.55)]
		Fachada._face(st, barra, c)
		barra.reverse()
		Fachada._face(st, barra, c.darkened(0.2))
	Fachada._caixa(st, Vector3(0, y1 + 0.47, 0.13), Vector3(larg + 0.1, 0.36, 0.08), Color("#FFF3DC"))
	Fachada._caixa(st, Vector3(0, y1 + 0.47, 0.115), Vector3(larg + 0.2, 0.46, 0.06), MARCA)
	# por dentro: a caixinha do interfone, com a lâmpada que pisca quando tem carro esperando
	Fachada._caixa(st, Vector3(0, y1 + 0.2, -0.13), Vector3(0.8, 0.17, 0.07), Color("#3E434B"))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.6
	mi.material_override = mat
	raiz.add_child(mi)
	_letreiro = _texto(raiz, "DRIVE-THRU", Vector3(0, y1 + 0.47, 0.175), 0.0, 62, MARCA.darkened(0.15))
	_texto(raiz, "DRIVE-THRU", Vector3(-0.06, y1 + 0.2, -0.17), PI, 24, Color("#FFF3DC"))
	_lampada = MeshInstance3D.new()
	var bola := SphereMesh.new()
	bola.radius = 0.035
	bola.height = 0.07
	bola.radial_segments = 10
	bola.rings = 5
	_lampada.mesh = bola
	_lampada.position = Vector3(0.32, y1 + 0.2, -0.17)
	var luz := StandardMaterial3D.new()
	luz.emission_enabled = true
	_lampada.material_override = luz
	raiz.add_child(_lampada)
	_sino = Node3D.new()  # de longe e por cima: tem alguém chamando aqui
	_sino.position = Vector3(0, y1 + 0.75, -0.35)
	raiz.add_child(_sino)
	var icone := Sprite3D.new()
	icone.texture = Visuais.icone("bloquinho")
	icone.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icone.no_depth_test = true
	icone.shaded = false
	icone.render_priority = 7
	icone.pixel_size = 0.4 / maxf(1.0, float(icone.texture.get_width())) if icone.texture != null else 0.01
	icone.name = "Icone"
	_sino.add_child(icone)
	return raiz


static func _texto(pai: Node3D, t: String, p: Vector3, giro: float, letra: int, cor: Color) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font_size = letra * 2
	l.pixel_size = 0.0018
	l.outline_size = 0
	l.modulate = cor
	l.double_sided = false
	l.position = p
	l.rotation.y = giro
	pai.add_child(l)
	return l


func aberta() -> bool:
	return not bool((get_meta("dados", {}) as Dictionary).get("fechado", false))


func mostrar_estado() -> void:
	if _letreiro != null:
		_letreiro.text = "DRIVE-THRU" if aberta() else Dados.t("dt_letreiro_fechado")


func _process(delta: float) -> void:
	_t += delta
	if loja == null or loja.drive == null or not is_instance_valid(_lampada):
		return
	var pedindo: CarroDrive = loja.drive.no_totem()
	var falta: CarroDrive = loja.drive.na_janela()
	var m := _lampada.material_override as StandardMaterial3D
	var cor := Color("#FF5B45") if pedindo != null else (Color("#F7C948") if falta != null else Color("#57C46B"))
	var forca := 1.0 if pedindo == null else 0.35 + 0.65 * absf(sin(_t * 5.0))
	m.albedo_color = cor.darkened(0.3)
	m.emission = cor
	m.emission_energy_multiplier = 1.6 * forca
	_sino.visible = pedindo != null and loja.drive.precisa_de_voce()
	if _sino.visible:
		_sino.get_child(0).position.y = absf(sin(_t * 4.5)) * 0.12


func acao(j: Jogador) -> String:
	return loja.drive.acao(j) if loja.drive != null else ""


func interagir(j: Jogador) -> void:
	loja.drive.interagir(j)
