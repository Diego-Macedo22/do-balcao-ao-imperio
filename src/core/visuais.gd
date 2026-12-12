extends Node
## Acha a arte da Marin pelo id (regra do CONTRATO.md, seção 3).
## Se o arquivo não existe, devolve um placeholder e anota o caminho em `faltando`.

const CAMINHOS := {
	"produto": "res://assets/modelos/produtos/{ramo}/{id}.glb",
	"loja": "res://assets/modelos/loja/{ramo}/{id}.glb",
	"prop": "res://assets/modelos/props/{id}.glb",
	"rua": "res://assets/modelos/rua/{id}.glb",
	"personagem": "res://assets/personagens/{id}.glb",
	"icone": "res://assets/ui/icones/{id}.svg",
	"sfx": "res://assets/audio/sfx/{id}.wav",
	"musica": "res://assets/audio/musica/{id}.ogg",
}

const COR_PLACEHOLDER := Color(0.62, 0.62, 0.64)

var faltando: Dictionary = {}  # caminho -> categoria
var _materiais: Dictionary = {}  # Color -> material (reaproveitar = menos draw calls)
var _sons: Array[AudioStreamPlayer] = []


func _ready() -> void:
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sons.append(p)


func caminho(categoria: String, id: String, ramo: String = "") -> String:
	return str(CAMINHOS[categoria]).format({"id": id, "ramo": ramo})


func existe(categoria: String, id: String, ramo: String = "") -> bool:
	var c := caminho(categoria, id, ramo)
	if ResourceLoader.exists(c):
		return true
	_marcar_faltando(c, categoria)
	return false


## Modelo 3D com pivô no centro da base. `opcoes`: forma ("caixa", "cilindro", "capsula"), cor, rotulo.
func modelo(categoria: String, id: String, ramo: String, tamanho: Vector3, opcoes: Dictionary = {}) -> Node3D:
	var c := caminho(categoria, id, ramo)
	if ResourceLoader.exists(c):
		var cena = load(c)
		if cena is PackedScene:
			var no: Node3D = cena.instantiate()
			no.name = "Visual"
			return no
	_marcar_faltando(c, categoria)
	return placeholder(tamanho, opcoes)


func placeholder(tamanho: Vector3, opcoes: Dictionary = {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Placeholder"
	var mi := MeshInstance3D.new()
	match str(opcoes.get("forma", "caixa")):
		"cilindro":
			var m := CylinderMesh.new()
			m.top_radius = tamanho.x / 2.0
			m.bottom_radius = tamanho.x / 2.0
			m.height = tamanho.y
			m.radial_segments = 14
			m.rings = 1
			mi.mesh = m
		"capsula":
			var m := CapsuleMesh.new()
			m.radius = tamanho.x / 2.0
			m.height = tamanho.y
			m.radial_segments = 12
			m.rings = 4
			mi.mesh = m
		_:
			var m := BoxMesh.new()
			m.size = tamanho
			mi.mesh = m
	mi.position.y = tamanho.y / 2.0
	mi.material_override = material(opcoes.get("cor", COR_PLACEHOLDER))
	raiz.add_child(mi)
	if opcoes.has("rotulo"):
		var rotulo := Label3D.new()
		rotulo.text = str(opcoes["rotulo"])
		rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		rotulo.pixel_size = 0.004
		rotulo.font_size = 40
		rotulo.outline_size = 10
		rotulo.position.y = tamanho.y + 0.25
		raiz.add_child(rotulo)
	return raiz


func material(cor: Color) -> StandardMaterial3D:
	if not _materiais.has(cor):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.roughness = 0.9
		_materiais[cor] = m
	return _materiais[cor]


## Posição global de um Empty nomeado dentro do modelo (CONTRATO.md, seção 4).
## Se a Marin ainda não colocou esse ponto, usa a posição padrão (local ao objeto).
func ponto(objeto: Node3D, nome: String, padrao_local: Vector3) -> Vector3:
	var no := objeto.find_child(nome, true, false)
	if no is Node3D:
		return (no as Node3D).global_position
	return objeto.to_global(padrao_local)


func icone(id: String) -> Texture2D:
	var c := caminho("icone", id)
	if ResourceLoader.exists(c):
		return load(c)
	_marcar_faltando(c, "icone")
	return null


func tocar(id_som: String, volume_db: float = 0.0) -> void:
	var c := caminho("sfx", id_som)
	if not ResourceLoader.exists(c):
		_marcar_faltando(c, "sfx")
		return
	for p in _sons:
		if not p.playing:
			p.stream = load(c)
			p.volume_db = volume_db
			p.play()
			return


func _marcar_faltando(c: String, categoria: String) -> void:
	if not faltando.has(c):
		faltando[c] = categoria
