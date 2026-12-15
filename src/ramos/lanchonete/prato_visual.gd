class_name PratoVisual
extends RefCounted
## Prato montado em código enquanto a Marin não entrega o modelo (assets/modelos/produtos/lanchonete/<id>.glb).
## Lê forma, cor, cor2 e cores do item (data/cozinhas.json). Pivô na base; o maior lado ≈ medida, mas
## Extras.visual reescala pela caixa de qualquer jeito. Formas: tigela, prato, pizza, travessa, macarrao,
## bolinha, pudim, fatia, canudo, copinho.

const LOUCA := Color("#F4EFE6")


static func criar(d: Dictionary) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "PratoCodigo"
	var m := float(d.get("medida", 0.2))
	var cor := Color(str(d.get("cor", "#E0A050")))
	var cor2 := Color(str(d.get("cor2", d.get("cor", "#E0A050"))))
	match str(d.get("forma", "prato")):
		"tigela":
			var r := m / 2.0
			var pote := Color(str(d.get("pote", "#F4EFE6")))
			_cilindro(raiz, r, r * 0.62, r * 0.7, 0.0, pote)
			_cilindro(raiz, r * 0.92, r * 0.92, 0.01, r * 0.62, cor)
			_pontinhos(raiz, r * 0.6, r * 0.67, cor2, 5, r * 0.18)
		"prato":
			var r := m / 2.0
			_cilindro(raiz, r, r * 0.8, 0.014, 0.0, LOUCA)
			var cores: Array = d.get("cores", [str(d.get("cor", "#E0A050"))])
			var n := cores.size()
			for i in n:
				var ang := TAU * i / float(n)
				var raio := r * (0.42 if n > 1 else 0.0)
				var monte := _esfera(raiz, r * 0.36, Color(str(cores[i])), Vector3(cos(ang) * raio, 0.014, sin(ang) * raio))
				monte.scale = Vector3(1.0, 0.45, 1.0)
		"pizza":
			var r := m / 2.0
			_cilindro(raiz, r * 1.05, r * 1.05, 0.008, 0.0, Color("#8A6A4A"))  # tábua
			_cilindro(raiz, r, r, 0.02, 0.008, Color("#E0B060"))  # massa
			_cilindro(raiz, r * 0.86, r * 0.86, 0.006, 0.028, cor)
			_pontinhos(raiz, r * 0.6, 0.034, cor2, 7, r * 0.12)
		"travessa":
			var lado := m
			_caixa(raiz, Vector3(lado, lado * 0.22, lado * 0.7), 0.0, Color("#C8643A"))
			_caixa(raiz, Vector3(lado * 0.88, 0.012, lado * 0.6), lado * 0.22, cor)
			_pontinhos(raiz, lado * 0.3, lado * 0.22 + 0.012, cor2, 6, lado * 0.06)
		"macarrao":
			var r := m / 2.0
			_cilindro(raiz, r, r * 0.8, 0.014, 0.0, LOUCA)
			var ninho := _esfera(raiz, r * 0.62, cor, Vector3(0, 0.014, 0))
			ninho.scale = Vector3(1.0, 0.42, 1.0)
			var molho := _esfera(raiz, r * 0.34, cor2, Vector3(0, 0.014 + r * 0.34, 0))
			molho.scale = Vector3(1.0, 0.5, 1.0)
		"bolinha":
			var r := m / 2.0
			_esfera(raiz, r, cor, Vector3(0, 0, 0)).position.y = r * 0.9
			if d.has("cor2"):
				_pontinhos(raiz, r * 0.5, r * 1.7, cor2, 5, r * 0.15)
		"pudim":
			var r := m / 2.0
			_cilindro(raiz, r, r, 0.01, 0.0, LOUCA)
			_cilindro(raiz, r * 0.62, r * 0.85, r * 0.75, 0.01, cor)
			_cilindro(raiz, r * 0.62, r * 0.62, 0.012, 0.01 + r * 0.75, cor2)
		"fatia":
			var lado := m
			_caixa(raiz, Vector3(lado, lado * 0.25, lado * 0.7), 0.0, cor)
			_caixa(raiz, Vector3(lado * 0.98, lado * 0.12, lado * 0.68), lado * 0.25, cor2)
			_caixa(raiz, Vector3(lado, lado * 0.25, lado * 0.7), lado * 0.37, cor)
		"canudo":
			var r := m * 0.18
			var tubo := _cilindro(raiz, r, r, m, 0.0, cor)
			tubo.rotation.z = PI / 2.0
			tubo.position = Vector3(m / 2.0, r, 0)
			for lado: float in [-1.0, 1.0]:
				var ponta := _esfera(raiz, r * 0.85, cor2, Vector3(lado * m / 2.0, r * 0.15, 0))
				ponta.scale = Vector3(0.5, 1.0, 1.0)
		"copinho":
			var r := m / 2.0
			_cilindro(raiz, r * 0.75, r * 0.5, r * 1.1, 0.0, cor2)
			var bola := _esfera(raiz, r * 0.8, cor, Vector3(0, r * 1.1, 0))
			bola.scale = Vector3(1.0, 0.8, 1.0)
		_:
			_caixa(raiz, Vector3(m, m * 0.5, m * 0.7), 0.0, cor)
	for g in raiz.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return raiz


## Cilindro (ou tronco de cone) com a base em y.
static func _cilindro(pai: Node3D, topo: float, base: float, altura: float, y: float, cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = topo
	c.bottom_radius = base
	c.height = maxf(altura, 0.002)
	c.radial_segments = 16
	c.rings = 1
	mi.mesh = c
	mi.material_override = Visuais.material(cor)
	mi.position.y = y + c.height / 2.0
	pai.add_child(mi)
	return mi


static func _esfera(pai: Node3D, raio: float, cor: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = raio
	e.height = raio * 2.0
	e.radial_segments = 12
	e.rings = 6
	mi.mesh = e
	mi.material_override = Visuais.material(cor)
	mi.position = pos + Vector3(0, raio * 0.5, 0)
	pai.add_child(mi)
	return mi


static func _caixa(pai: Node3D, tam: Vector3, y: float, cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.material_override = Visuais.material(cor)
	mi.position.y = y + tam.y / 2.0
	pai.add_child(mi)
	return mi


## Pedacinhos espalhados por cima (linguiça na feijoada, calabresa na pizza, granola no açaí).
static func _pontinhos(pai: Node3D, raio_area: float, y: float, cor: Color, n: int, tam: float) -> void:
	for i in n:
		var ang := TAU * i / float(n) + 0.4
		var dist := raio_area * (0.35 + 0.65 * float(i % 3) / 2.0)
		var p := _esfera(pai, tam, cor, Vector3(cos(ang) * dist, y - tam * 0.5, sin(ang) * dist))
		p.scale = Vector3(1.0, 0.5, 1.0)
