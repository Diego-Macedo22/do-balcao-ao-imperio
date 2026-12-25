class_name EstacaoIngredientes
extends Node3D
## Cubas de ingredientes na bancada (estilo Good Pizza): cada ingrediente tem a sua cuba e dá pra ver
## quanto sobrou pelo volume — cheia, pela metade, quase no fim (uma ou duas peças) ou vazia.
## Enquanto a Marin não manda o suporte com as cubas ("cozinha/cubas_ingredientes", com pontos
## "cuba0".."cubaN"), o suporte de inox é montado aqui mesmo.

const AREA := Vector2(0.53, 0.38)  # x, z (m): o espaço das cubas na bancada
const FILEIRAS := 2  # com mais ingredientes, as cubas ficam mais estreitas (cubas M: 9 + o pão)
const FUNDO_CUBA := 0.045  # altura das paredinhas
const ESPESSURA := 0.006
const FUNDO_CHEIO := Color("#8E979F")
const FUNDO_VAZIO := Color("#E0605A")  # avermelhado: dá pra ver de longe que acabou
const MAX_PECAS := 8  # com a cuba cheia (2x2 em duas camadas)
const LARGURA_PECA := 0.075  # numa cuba de 17 cm; encolhe junto com as cubas
## Na cuba o ingrediente aparece inteiro (alface em pé de alface, não em folha).
const MODELO_NA_CUBA := {"alface": "alface_inteira"}

var ingredientes: Array = []
var _cubas: Dictionary = {}  # ing -> {"no": Node3D, "i": lugar dela em _fundos, "n": int}
var _fundos: MultiMesh  # o fundo de todas as cubas, num desenho só
var colunas := 3
var tam_cuba := Vector2(0.17, 0.18)
var _escala_peca := 1.0


## Monta (ou remonta, quando libera ingrediente ou compra cubas) uma cuba por ingrediente.
func montar(p_ingredientes: Array) -> void:
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	_cubas.clear()
	ingredientes = p_ingredientes
	colunas = maxi(3, int(ceil(float(ingredientes.size()) / FILEIRAS)))
	var linhas := maxi(1, int(ceil(float(ingredientes.size()) / colunas)))
	tam_cuba = Vector2((AREA.x - 0.02) / colunas, (AREA.y - 0.02) / FILEIRAS)
	_escala_peca = minf(1.0, tam_cuba.x / 0.17)
	var largura := colunas * tam_cuba.x + 0.02
	var fundo := linhas * tam_cuba.y + 0.02
	# moldura de inox
	var moldura := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(largura, 0.012, fundo)
	moldura.mesh = caixa
	moldura.position = Vector3(largura / 2.0, 0.006, fundo / 2.0)
	moldura.material_override = Visuais.material(Color("#C9CED3"))
	add_child(moldura)
	var parados: Array = [moldura]  # a moldura e as bordas de todas as cubas: um desenho só
	var fundo_cuba := BoxMesh.new()
	fundo_cuba.size = Vector3(tam_cuba.x - 0.012, ESPESSURA, tam_cuba.y - 0.012)
	fundo_cuba.material = _material_fundo()
	_fundos = MultiMesh.new()
	_fundos.transform_format = MultiMesh.TRANSFORM_3D
	_fundos.use_colors = true
	_fundos.mesh = fundo_cuba
	_fundos.instance_count = ingredientes.size()
	var todos := MultiMeshInstance3D.new()
	todos.name = "Fundos"
	todos.multimesh = _fundos
	add_child(todos)
	for i in ingredientes.size():
		var ing: String = ingredientes[i]
		var centro := Vector3(0.01 + (i % colunas + 0.5) * tam_cuba.x, 0.0, 0.01 + (int(i / colunas) + 0.5) * tam_cuba.y)
		var cuba := Node3D.new()
		cuba.name = "Cuba_" + ing
		cuba.position = centro
		add_child(cuba)
		# bandeja: fundo fino + quatro paredinhas (o ingrediente fica dentro, à vista)
		_fundos.set_instance_transform(i, Transform3D(Basis.IDENTITY, centro + Vector3(0, ESPESSURA / 2.0, 0)))
		_fundos.set_instance_color(i, FUNDO_CHEIO)
		var mat_borda := Visuais.material(Color("#DDE2E6"))
		for lado in 4:
			var parede := MeshInstance3D.new()
			var pm := BoxMesh.new()
			var ao_longo_x := lado < 2
			pm.size = Vector3(tam_cuba.x - 0.006 if ao_longo_x else ESPESSURA, FUNDO_CUBA, ESPESSURA if ao_longo_x else tam_cuba.y - 0.006)
			parede.mesh = pm
			var meio := Vector2((tam_cuba.x - 0.006) / 2.0, (tam_cuba.y - 0.006) / 2.0)
			parede.position = Vector3(0.0 if ao_longo_x else (meio.x if lado == 2 else -meio.x), FUNDO_CUBA / 2.0,
				(meio.y if lado == 0 else -meio.y) if ao_longo_x else 0.0)
			parede.material_override = mat_borda
			cuba.add_child(parede)
			parados.append(parede)
		_cubas[ing] = {"no": cuba, "i": i, "n": -1, "pecas": Node3D.new()}
		cuba.add_child(_cubas[ing]["pecas"])
	Visuais.juntar(self, parados, "Bordas")
	if not Eventos.estoque_mudou.is_connected(atualizar):
		Eventos.estoque_mudou.connect(atualizar)
	atualizar()


func tamanho() -> Vector2:
	return Vector2(colunas * tam_cuba.x + 0.02, maxi(1, int(ceil(float(ingredientes.size()) / colunas))) * tam_cuba.y + 0.02)


## Quantas peças aparecem: proporcional ao estoque, mas nunca zero se ainda tem alguma coisa.
static func pecas_visiveis(estoque: int, capacidade: int) -> int:
	if estoque <= 0:
		return 0
	return clampi(int(ceil(float(estoque) / maxf(capacidade, 1) * MAX_PECAS)), 1, MAX_PECAS)


func atualizar() -> void:
	var cap := Jogo.capacidade_estacao()
	for ing in _cubas:
		var c: Dictionary = _cubas[ing]
		var n := pecas_visiveis(int(Jogo.estoque_estacao.get(ing, 0)), cap)
		if n == int(c["n"]):
			continue
		c["n"] = n
		var pecas: Node3D = c["pecas"]
		for filho in pecas.get_children():
			filho.queue_free()
		_fundos.set_instance_color(int(c["i"]), FUNDO_VAZIO if n == 0 else FUNDO_CHEIO)
		if n == 0:
			continue
		# as pecinhas são todas iguais: uma MultiMesh desenha a cuba inteira de uma vez
		var p := _peca(ing)
		var caixa := Vitrine.caixa_de(p)
		var lugares: Array[Transform3D] = []
		for k in n:
			var camada := int(k / 4)
			var canto := k % 4
			var desloc := Vector3((canto % 2 - 0.5) * 0.065, 0.0, (int(canto / 2) - 0.5) * 0.07) * _escala_peca
			if camada % 2 == 1:
				desloc = desloc.rotated(Vector3.UP, PI / 4.0) * 0.7  # a de cima assenta nos vãos
			p.position = desloc + Vector3(0, ESPESSURA + camada * caixa.size.y * p.scale.y * 0.8 - caixa.position.y * p.scale.y, 0)
			p.rotation.y = float((k * 73) % 360) * PI / 180.0
			lugares.append(p.transform)
		for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mi.mesh
			mm.instance_count = n
			var dentro := Visuais._transform_ate(mi, p)
			for k in n:
				mm.set_instance_transform(k, lugares[k] * dentro)
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = mi.material_override
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # dentro da cuba não se vê
			pecas.add_child(mmi)
		p.free()


func _peca(ing: String) -> Node3D:
	var id: String = MODELO_NA_CUBA.get(ing, ing)
	var dados: Dictionary = Dados.produtos.get(ing, {})
	var cor := Color(str(dados.get("cor_placeholder", "#999999")))
	var v := Visuais.modelo("produto", id, Jogo.ramo, Vector3(LARGURA_PECA, 0.03, LARGURA_PECA), {"forma": "cilindro", "cor": cor})
	if v.name == "Placeholder" and id != ing:
		v.free()
		v = Visuais.modelo("produto", ing, Jogo.ramo, Vector3(LARGURA_PECA, 0.03, LARGURA_PECA), {"forma": "cilindro", "cor": cor})
	var caixa := Vitrine.caixa_de(v)
	var lado := maxf(maxf(caixa.size.x, caixa.size.z), 0.001)
	v.scale *= LARGURA_PECA * _escala_peca / lado
	return v


func _material_fundo() -> Material:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.9
	return m


func _exit_tree() -> void:
	if Eventos.estoque_mudou.is_connected(atualizar):
		Eventos.estoque_mudou.disconnect(atualizar)
