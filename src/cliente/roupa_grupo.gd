class_name RoupaGrupo
extends RefCounted
## Chapéu, coroa e óculos dos grupos (aniversário, VIP), feitos em código e presos na cabeça (Figurino). Vale pro corpo em pé e pro sentado.

const OURO := Color("#E3B04B")


static func vestir(corpo: Node3D, v: Dictionary) -> void:
	if corpo != null and v.has("fantasia"):
		Fantasia.vestir(corpo, v)
		return
	if corpo == null or (not v.has("chapeu") and not v.get("oculos", false)):
		return
	var n := Figurino.na_cabeca(corpo, "RoupaGrupo")
	if n == null:
		return
	var cor := Color(str(v.get("cor", "#26222C")))
	match str(v.get("chapeu", "")):
		"cartola":
			_aba(n, 0.56, 0.6, cor)
			_por(n, Figurino.copa(Vector2(0.36, 0.36), 0.5, true), Vector3(0, 0.6, 0), Figurino._mat(cor))
			_por(n, Figurino.copa(Vector2(0.37, 0.37), 0.1, true), Vector3(0, 0.605, 0), _ouro())
		"coco":
			_aba(n, 0.5, 0.56, cor)
			_por(n, Figurino.copa(Vector2(0.385, 0.39), 0.3), Vector3(0, 0.56, 0), Figurino._mat(cor))
			_por(n, Figurino.copa(Vector2(0.395, 0.4), 0.07, true), Vector3(0, 0.565, 0), Figurino._mat(cor.lightened(0.25)))
		"aba":  # chapelão de madame, com fita dourada
			_aba(n, 0.72, 0.58, cor)
			_por(n, Figurino.copa(Vector2(0.385, 0.39), 0.24), Vector3(0, 0.58, 0), Figurino._mat(cor))
			_por(n, Figurino.copa(Vector2(0.4, 0.405), 0.07, true), Vector3(0, 0.585, 0), _ouro())
			_por(n, PecaSeguranca._bola(0.09), Vector3(0.36, 0.68, 0.14), _ouro())
		"coroa":
			var aro := TorusMesh.new()
			aro.inner_radius = 0.27
			aro.outer_radius = 0.33
			aro.rings = 20
			aro.ring_segments = 6
			_por(n, aro, Vector3(0, 0.7, 0), _ouro())
			for i in 8:
				var a := TAU * i / 8.0
				var ponta := CylinderMesh.new()
				ponta.top_radius = 0.0
				ponta.bottom_radius = 0.085
				ponta.height = 0.24
				ponta.radial_segments = 6
				ponta.rings = 1
				var p := Vector3(cos(a) * 0.3, 0.82, sin(a) * 0.3)
				_por(n, ponta, p, _ouro())
				_por(n, PecaSeguranca._bola(0.035), p + Vector3(0, 0.13, 0), Figurino._mat(Color("#D9445B") if i % 2 == 0 else Color("#3E8FD6")))
		"festa":  # cone de aniversário com pompom
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.24
			cone.height = 0.52
			cone.radial_segments = 16
			cone.rings = 1
			_por(n, cone, Vector3(0, 0.88, 0), Figurino._mat(cor))
			_por(n, PecaSeguranca._bola(0.075), Vector3(0, 1.14, 0), Figurino._mat(Color.WHITE))
	if v.get("oculos", false):
		Figurino.oculos(n, Color("#1E1B22"))


static func _aba(n: Node3D, raio: float, y: float, cor: Color) -> void:
	PecaSeguranca._cil(n, raio, 0.03, Vector3(0, y, 0), Figurino._mat(cor))


static func _ouro() -> StandardMaterial3D:
	var m := PecaSeguranca._mat(OURO, 0.35)
	m.metallic = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _por(pai: Node3D, malha: Mesh, p: Vector3, m: Material) -> void:
	Figurino._por(pai, malha, p, m)
