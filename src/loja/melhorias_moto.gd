class_name MelhoriasMoto
extends RefCounted
## As melhorias da moto que se vê na moto: baú duplo ou grande no bagageiro, celular no guidão e o escapamento do motor preparado.
## Comprar nas Melhorias muda na hora as motos dos entregadores e a do jogador. Medidas no espaço do modelo (a frente é o -Z).

const IDS := ["moto_bau", "moto_bau_grande", "moto_gps", "moto_motor", "forro_termico", "suspensao_carga"]
const NO_BAGAGEIRO := Vector3(0, 0.645, 0.64)
const NO_GUIDAO := Vector3(0.0, 1.05, -0.37)
const NO_ESCAPE := Vector3(-0.17, 0.2, 0.5)

const LARANJA := Color("#F08A2C")
const ESCURO := Color("#33333B")
const CLARO := Color("#F6F1E4")
const METAL := Color("#C9CDD3")


## Refaz as peças em cima do modelo. `guidao` = o nó que gira com o guidão e onde ele fica no modelo (moto do jogador).
static func vestir(raiz: Node3D, com_bau := true, guidao: Node3D = null, eixo := Vector3.ZERO) -> void:
	for onde: Node3D in [raiz, guidao]:
		var velho: Node = onde.get_node_or_null("Melhorias") if onde != null else null
		if velho != null:
			onde.remove_child(velho)
			velho.queue_free()
	var tudo := Node3D.new()
	tudo.name = "Melhorias"
	raiz.add_child(tudo)
	if com_bau:
		for id in ["moto_bau_grande", "moto_bau"]:
			if Jogo.tem("equipamento", id):
				_por(tudo, id, NO_BAGAGEIRO)
				break
		var tem_bau := tudo.get_child_count() > 0
		for parte in ["mochila_termica", "faixa_mochila", "logo_bolsa"]:  # com o baú, a mochila fica em casa
			for no: Node3D in raiz.find_children(parte + "*", "Node3D", true, false):
				no.visible = not tem_bau
	if Jogo.tem("equipamento", "moto_motor"):
		_por(tudo, "moto_motor", NO_ESCAPE)
	if Jogo.tem("equipamento", "moto_gps"):
		if guidao == null:
			_por(tudo, "moto_gps", NO_GUIDAO)
		else:
			var g := Node3D.new()
			g.name = "Melhorias"
			guidao.add_child(g)
			_por(g, "moto_gps", NO_GUIDAO - eixo)


static func _por(pai: Node3D, id: String, onde: Vector3) -> void:
	var p := peca(id)
	pai.add_child(p)
	p.position = onde


## Uma peça sozinha, com a origem onde ela prende na moto.
static func peca(id: String) -> Node3D:
	var r := Node3D.new()
	r.name = id
	match id:
		"mochila_termica":
			_bau(r, Vector3(0.38, 0.23, 0.34), 1)
		"forro_termico":
			_caixa(r, Vector3(0.36, 0.02, 0.30), Vector3.ZERO, METAL)
			for lado in [-1.0, 1.0]:
				_caixa(r, Vector3(0.02, 0.18, 0.30), Vector3(lado * 0.17, 0.09, 0), METAL)
				_caixa(r, Vector3(0.32, 0.18, 0.02), Vector3(0, 0.09, lado * 0.14), METAL)
				_caixa(r, Vector3(0.36, 0.018, 0.022), Vector3(0, 0.18, lado * 0.14), Color("#22868D"))
		"suspensao_carga":
			_tubo(r, 0.026, 0.42, Vector3.ZERO, METAL)
			for i in 8:
				_tubo(r, 0.057, 0.018, Vector3(0, 0, -0.14 + i * 0.04), LARANJA)
			for lado in [-1.0, 1.0]:
				_tubo(r, 0.065, 0.025, Vector3(0, 0, lado * 0.17), ESCURO)
		"moto_bau":
			_bau(r, Vector3(0.40, 0.34, 0.36), 2)
		"moto_bau_grande":
			_bau(r, Vector3(0.46, 0.50, 0.40), 3)
		"moto_gps":
			_caixa(r, Vector3(0.03, 0.06, 0.03), Vector3(0, 0.0, 0), ESCURO)
			var c := Node3D.new()
			c.position = Vector3(0, 0.07, 0.01)
			c.rotation_degrees.x = -35.0  # virado pra quem pilota
			r.add_child(c)
			_caixa(c, Vector3(0.095, 0.16, 0.016), Vector3.ZERO, ESCURO)
			_caixa(c, Vector3(0.082, 0.14, 0.004), Vector3(0, 0, 0.009), Color("#BFE6C8"))
			_caixa(c, Vector3(0.014, 0.09, 0.003), Vector3(-0.012, -0.02, 0.0115), Color("#4A86E0"))
			_caixa(c, Vector3(0.04, 0.014, 0.003), Vector3(0.008, 0.024, 0.0115), Color("#4A86E0"))
			_caixa(c, Vector3(0.022, 0.022, 0.004), Vector3(0.028, 0.03, 0.012), Color("#E4572E"))
		"moto_motor":
			_tubo(r, 0.055, 0.34, Vector3(0, 0, 0.02), METAL)
			_tubo(r, 0.06, 0.03, Vector3(0, 0, -0.14), LARANJA)
			_tubo(r, 0.06, 0.03, Vector3(0, 0, 0.18), LARANJA)
			_tubo(r, 0.035, 0.02, Vector3(0, 0, 0.196), ESCURO)
	return r


## A caixa térmica, com uma tampa e uma divisória por pedido que cabe.
static func _bau(r: Node3D, t: Vector3, andares: int) -> void:
	_caixa(r, Vector3(t.x * 0.8, 0.02, t.z * 0.8), Vector3(0, 0.01, 0), ESCURO)
	_caixa(r, Vector3(t.x, t.y, t.z), Vector3(0, 0.02 + t.y / 2.0, 0), LARANJA)
	_caixa(r, Vector3(t.x + 0.02, 0.035, t.z + 0.02), Vector3(0, 0.03 + t.y, 0), Color("#22868D") if Jogo.tem("equipamento", "forro_termico") else ESCURO)
	for i in andares:
		var alto := t.y / andares
		var y := 0.02 + alto * (i + 0.5)
		_caixa(r, Vector3(t.x - 0.08, alto - 0.05, 0.012), Vector3(0, y, t.z / 2.0 + 0.004), CLARO)
		_caixa(r, Vector3(0.09, 0.02, 0.02), Vector3(0, y, t.z / 2.0 + 0.014), ESCURO)
	for lado in [-1.0, 1.0]:
		_caixa(r, Vector3(0.012, 0.05, t.z * 0.7), Vector3(lado * (t.x / 2.0 + 0.002), 0.02 + t.y * 0.5, 0), CLARO)


static func _caixa(pai: Node3D, t: Vector3, p: Vector3, cor: Color) -> void:
	var m := BoxMesh.new()
	m.size = t
	_malha(pai, m, p, cor)


static func _tubo(pai: Node3D, raio: float, comprido: float, p: Vector3, cor: Color) -> void:
	var m := CylinderMesh.new()
	m.top_radius = raio
	m.bottom_radius = raio
	m.height = comprido
	m.radial_segments = 14
	m.rings = 0
	_malha(pai, m, p, cor).rotation.x = PI / 2.0


static func _malha(pai: Node3D, m: Mesh, p: Vector3, cor: Color) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.mesh = m
	no.material_override = Visuais.material(cor)
	no.position = p
	pai.add_child(no)
	return no
