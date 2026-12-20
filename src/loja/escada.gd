class_name Escada
extends ObjetoLoja
## Escada reta pro 2º andar (pedido do Diego, 20/12). Sobe pro -Z local: o pé fica no +Z e o topo
## encosta na laje (Loja.ALTURA_ANDAR). Feita em código (degraus maciços + corrimão) até ter modelo.
## Colisão: uma rampa lisa por baixo dos degraus (o jogador sobe andando), corrimão dos dois lados e,
## lá em cima, guarda-corpo em volta do vão (menos na saída, no topo).

const COR_CORPO := Color("#E9DFCF")
const COR_PISO := Color("#A8693A")
const COR_CORRIMAO := Color("#5B4636")
const DEGRAUS := 17


func montar(p_loja: Node, _categoria: String, _id: String, p_tamanho: Vector3, _opcoes: Dictionary = {}, _interagivel: bool = true) -> ObjetoLoja:
	loja = p_loja
	tamanho = p_tamanho
	collision_layer = 1
	collision_mask = 0
	var sobe := p_tamanho.y
	var comp := p_tamanho.z
	var larg := p_tamanho.x
	var ang := atan2(sobe, comp)
	var hip := sqrt(sobe * sobe + comp * comp)
	# rampa por baixo dos degraus (centro um pouco abaixo pra a face de cima passar rente às quinas)
	_caixa(Vector3(larg, 0.1, hip + 0.2), Vector3(0, sobe / 2.0 - 0.05, 0), ang)
	# corrimão na rampa (1 m acima dos degraus)
	for lado in [-1.0, 1.0]:
		_caixa(Vector3(0.06, 1.0, hip), Vector3(lado * (larg / 2.0 + 0.03), sobe / 2.0 + 0.55, 0), ang)
		# guarda-corpo lá em cima, nas laterais do vão
		_caixa(Vector3(0.06, 1.0, comp), Vector3(lado * (larg / 2.0 + 0.03), sobe + 0.5, 0), 0.0)
	_caixa(Vector3(larg + 0.12, 1.0, 0.06), Vector3(0, sobe + 0.5, comp / 2.0 + 0.03), 0.0)
	visual = _desenho(larg, sobe, comp, ang, hip)
	add_child(visual)
	return self


func _caixa(t: Vector3, pos: Vector3, giro_x: float) -> void:
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = t
	f.shape = b
	f.position = pos
	f.rotation.x = giro_x
	add_child(f)


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


static func _bloco(pai: Node3D, t: Vector3, pos: Vector3, mat: Material, giro_x := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = t
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.x = giro_x
	pai.add_child(mi)


static func _desenho(larg: float, sobe: float, comp: float, ang: float, hip: float) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Visual"
	var corpo := _mat(COR_CORPO)
	var piso := _mat(COR_PISO)
	var ferro := _mat(COR_CORRIMAO)
	var h := sobe / DEGRAUS
	var d := comp / DEGRAUS
	for i in DEGRAUS:
		var z := comp / 2.0 - d * (i + 0.5)
		var alto := h * (i + 1)
		_bloco(raiz, Vector3(larg, alto - 0.03, d), Vector3(0, (alto - 0.03) / 2.0, z), corpo)
		_bloco(raiz, Vector3(larg + 0.02, 0.04, d + 0.02), Vector3(0, alto - 0.02, z), piso)
	for lado in [-1.0, 1.0]:
		var x: float = lado * (larg / 2.0 + 0.03)
		_bloco(raiz, Vector3(0.05, 0.05, hip), Vector3(x, sobe / 2.0 + 0.95, 0), ferro, ang)
		_bloco(raiz, Vector3(0.05, 0.05, comp), Vector3(x, sobe + 1.0, 0), ferro)
		for k in 5:  # pilaretes do corrimão
			var zk := comp / 2.0 - comp * (k + 0.5) / 5.0
			var yk := sobe * (k + 0.5) / 5.0
			_bloco(raiz, Vector3(0.04, 0.95, 0.04), Vector3(x, yk + 0.47, zk), ferro)
			_bloco(raiz, Vector3(0.04, 1.0, 0.04), Vector3(x, sobe + 0.5, zk), ferro)
	_bloco(raiz, Vector3(larg + 0.1, 0.05, 0.05), Vector3(0, sobe + 1.0, comp / 2.0 + 0.03), ferro)
	return raiz
