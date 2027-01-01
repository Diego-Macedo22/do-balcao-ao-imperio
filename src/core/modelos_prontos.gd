class_name ModelosProntos
extends RefCounted
## Modelos já juntados na hora de exportar (tests/assar_modelos.tscn), pra abrir a loja sem refazer a conta no aparelho.
## Juntar as peças de um .glb pede a malha de volta à placa de vídeo. No navegador cada pedido desses para o jogo até a placa
## responder: eram 2.678 só pra abrir o quiosque, mais alguns a cada freguês que entrava (o rosto).
## - Só vale no jogo exportado: aqui no projeto os modelos mudam e a conta é refeita sempre (pra testar: `-- assados`).
## - O que não estiver assado segue o caminho de antes, sem ninguém notar.
## - Chaves: o caminho do .glb; "<glb>#cidade" (malha da cidade com os níveis de detalhe); "cara|<malha>" (rostos);
##   "roupa|<malha>" (corpo vestido, ver Roupa) e "paleta|<textura>".

const PASTA := "res://assets/assados/"
const INDICE := "res://data/assados.json"

static var ligado := OS.has_feature("template") or "assados" in OS.get_cmdline_user_args()
static var _indice: Dictionary = {}
static var _lido := false


static func arquivo(chave: String) -> String:
	if not ligado:
		return ""
	if not _lido:
		_lido = true
		if FileAccess.file_exists(INDICE):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDICE))
			_indice = d if d is Dictionary else {}
	var nome := str(_indice.get(chave, ""))
	return PASTA + nome if nome != "" else ""


## Um texto do índice que não é arquivo (ex.: "paleta|<textura>" -> a impressão dela). null = não tem.
static func dado(chave: String) -> Variant:
	arquivo("")
	return _indice.get(chave) if ligado else null


static func ler(chave: String) -> Resource:
	var c := arquivo(chave)
	return load(c) if c != "" and ResourceLoader.exists(c) else null


## {"mesh", "pontos"} como o Visuais._mesclar devolve, ou {} se este modelo não foi assado.
static func modelo(chave: String) -> Dictionary:
	var m := ler(chave) as ArrayMesh
	if m == null:
		return {}
	_vestir(m)
	return {"mesh": m, "pontos": m.get_meta("pontos", [])}


## Os materiais que todo mundo divide não vão no arquivo: cada modelo traria a própria cópia, e seria um desenho a mais por peça.
static func _vestir(m: ArrayMesh) -> void:
	var mats: Array = m.get_meta("comuns", [])
	for s in mats.size():
		var o: Array = mats[s]
		match str(o[0]) if not o.is_empty() else "":
			"paleta":
				m.surface_set_material(s, Visuais._material_paleta_unico())
			"vidro":
				m.surface_set_material(s, Visuais.vidro_de(o[1], o[2]))
			"casca":
				m.surface_set_material(s, Casca.por(o[1], o[2], o[3], 0.0, o[4]))
	if not m.has_meta("leve"):
		return
	var leve := m.get_meta("leve") as ArrayMesh
	var de: Array = leve.get_meta("mats", [])
	for s in de.size():
		leve.surface_set_material(s, m.surface_get_material(int(de[s][0])) if de[s].size() == 1 else MalhaLeve._material(de[s][0], de[s][1], de[s][2]))


# --- Assar -----------------------------------------------------------------------------------

## O contrário de `_vestir`: a malha pronta pra ir pro arquivo.
static func despir(m: ArrayMesh, pontos: Array, leve: ArrayMesh) -> ArrayMesh:
	var comuns := []
	for s in m.get_surface_count():
		var mat := m.surface_get_material(s)
		var chave: Variant = Visuais._materiais.find_key(mat)
		if Materia.e_paleta(mat):
			comuns.append(["paleta"])
		elif chave is String and (chave as String).begins_with("vidro:"):
			comuns.append(["vidro", (chave as String).trim_prefix("vidro:"), (mat as ShaderMaterial).get_shader_parameter("cor")])
		elif Casca.original.has(mat):
			comuns.append(["casca"] + Casca.original[mat])
		else:
			comuns.append([])
	if leve != null:
		var de := []
		for s in leve.get_surface_count():
			var mat := leve.surface_get_material(s)
			if mat is ShaderMaterial and MalhaLeve._materiais.values().has(mat):
				de.append([mat.get_shader_parameter("desenho"), mat.get_shader_parameter("orm"), (mat.shader as Shader).code.contains("cull_disabled")])
				leve.surface_set_material(s, null)
				continue
			for k in m.get_surface_count():
				if m.surface_get_material(k) == mat:
					de.append([k])
					break
			leve.surface_set_material(s, null)
		if de.size() != leve.get_surface_count():
			leve = null
		else:
			leve.set_meta("mats", de)
	for s in comuns.size():
		if not (comuns[s] as Array).is_empty():
			m.surface_set_material(s, null)
	m.set_meta("comuns", comuns)
	m.set_meta("pontos", pontos)
	if leve != null:
		m.set_meta("leve", leve)
	return m
