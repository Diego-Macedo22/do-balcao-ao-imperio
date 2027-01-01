class_name MalhasVida
extends RefCounted
## As malhas da cidade viva (assets/modelos/vida, feitas em fontes_blender/vida) e os três materiais delas.

const GENTE := "res://assets/modelos/vida/gente.glb"
const VEICULOS := "res://assets/modelos/vida/veiculos.glb"
const FICHA_GENTE := "res://data/vida_gente.json"
const FICHA_VEICULOS := "res://data/vida_veiculos.json"
## Pelo dos bichos (multiplica a malha clara): caramelo, preto, branco, marrom, cinza, dourado, chocolate, creme.
const PELOS := ["#D99A4E", "#3B3835", "#F2EEE6", "#8A5A38", "#8F9296", "#E8BC74", "#5B3C2A", "#E9D9BC"]
const PINTURAS := ["#F4F4F2", "#B9BEC4", "#33373D", "#C6302C", "#2F64A8", "#F2C22E", "#3E7F5A", "#E67A2E", "#7C8791", "#8C2B3A", "#5FA8C9", "#EFE3C8"]

static var _malhas := {}  # nome -> Mesh
static var gente := {}  # modelo -> {altura, cores}
static var veiculos := {}  # modelo -> {larg, alt, comp}
static var linha := {}  # modelo -> linha na paleta de quem está longe


static func malha(nome: String) -> Mesh:
	if _malhas.is_empty():
		for c in [GENTE, VEICULOS]:
			var no: Node = (load(c) as PackedScene).instantiate()
			for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
				_malhas[("carro_" if c == VEICULOS else "") + str(mi.name)] = mi.mesh
			no.free()
	return _malhas.get(nome)


static func fichas() -> void:
	if gente.is_empty():
		gente = JSON.parse_string(FileAccess.get_file_as_string(FICHA_GENTE))
		veiculos = JSON.parse_string(FileAccess.get_file_as_string(FICHA_VEICULOS))


static func material_veiculos() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/vida/veiculos.gdshader")
	m.set_shader_parameter("pinturas", _cores(PINTURAS))
	return m


static func material_gente(longe := false) -> ShaderMaterial:
	fichas()
	var m := ShaderMaterial.new()
	m.shader = load("res://src/vida/multidao.gdshader")
	if longe:
		var img := Image.create(4, gente.size(), false, Image.FORMAT_RGB8)
		var i := 0
		for id: String in gente:
			linha[id] = i
			for k in 4:
				img.set_pixel(k, i, Color(str(gente[id]["cores"][k])))
			i += 1
		m.set_shader_parameter("longe", true)
		m.set_shader_parameter("paleta", ImageTexture.create_from_image(img))
	return m


static func material_bicho(rabo: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/vida/multidao.gdshader")
	m.set_shader_parameter("bicho", true)
	m.set_shader_parameter("abanar", rabo)
	m.set_shader_parameter("pelos", _cores(PELOS))
	return m


## Coisas sem braço nem perna (praia): a cor da instância pinta o pano.
static func material_coisas(cores: Array) -> ShaderMaterial:
	var m := material_bicho(0.0)
	m.set_shader_parameter("vivo", false)
	m.set_shader_parameter("pelos", _cores(cores))
	return m


static func _cores(l: Array) -> PackedColorArray:
	var r := PackedColorArray()
	for c: String in l:
		r.append(Color(c))
	return r


## A criança do elenco: os modelos baixinhos.
static func crianca(modelo: String) -> bool:
	fichas()
	return float(gente.get(modelo, {}).get("altura", 1.5)) < 1.25
