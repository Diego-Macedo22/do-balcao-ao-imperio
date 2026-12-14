class_name EstacaoIngredientes
extends Node3D
## Cubas de ingredientes na bancada (estilo Good Pizza): cada ingrediente tem a sua cuba e dá pra ver
## quanto sobrou pelo volume — cheia, pela metade, quase no fim (uma ou duas peças) ou vazia.
## Enquanto a Marin não manda o suporte com as cubas ("cozinha/cubas_ingredientes", com pontos
## "cuba0".."cubaN"), o suporte de inox é montado aqui mesmo.

const COLUNAS := 3
const TAM_CUBA := Vector2(0.17, 0.18)  # x, z (m)
const FUNDO_CUBA := 0.045  # altura das paredinhas
const ESPESSURA := 0.006
const MAX_PECAS := 8  # com a cuba cheia (2x2 em duas camadas)
const LARGURA_PECA := 0.075
## Na cuba o ingrediente aparece inteiro (alface em pé de alface, não em folha).
const MODELO_NA_CUBA := {"alface": "alface_inteira"}

var ingredientes: Array = []
var _cubas: Dictionary = {}  # ing -> {"no": Node3D, "fundo": MeshInstance3D, "n": int}


func montar(p_ingredientes: Array) -> void:
	ingredientes = p_ingredientes
	var linhas := int(ceil(float(ingredientes.size()) / COLUNAS))
	var largura := COLUNAS * TAM_CUBA.x + 0.02
	var fundo := linhas * TAM_CUBA.y + 0.02
	# moldura de inox
	var moldura := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(largura, 0.012, fundo)
	moldura.mesh = caixa
	moldura.position = Vector3(largura / 2.0, 0.006, fundo / 2.0)
	moldura.material_override = Visuais.material(Color("#C9CED3"))
	add_child(moldura)
	for i in ingredientes.size():
		var ing: String = ingredientes[i]
		var centro := Vector3(0.01 + (i % COLUNAS + 0.5) * TAM_CUBA.x, 0.0, 0.01 + (int(i / COLUNAS) + 0.5) * TAM_CUBA.y)
		var cuba := Node3D.new()
		cuba.name = "Cuba_" + ing
		cuba.position = centro
		add_child(cuba)
		# bandeja: fundo fino + quatro paredinhas (o ingrediente fica dentro, à vista)
		var interno := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(TAM_CUBA.x - 0.012, ESPESSURA, TAM_CUBA.y - 0.012)
		interno.mesh = m
		interno.position.y = ESPESSURA / 2.0
		interno.material_override = _material_cuba(false)
		cuba.add_child(interno)
		var mat_borda := Visuais.material(Color("#DDE2E6"))
		for lado in 4:
			var parede := MeshInstance3D.new()
			var pm := BoxMesh.new()
			var ao_longo_x := lado < 2
			pm.size = Vector3(TAM_CUBA.x - 0.006 if ao_longo_x else ESPESSURA, FUNDO_CUBA, ESPESSURA if ao_longo_x else TAM_CUBA.y - 0.006)
			parede.mesh = pm
			var meio := Vector2((TAM_CUBA.x - 0.006) / 2.0, (TAM_CUBA.y - 0.006) / 2.0)
			parede.position = Vector3(0.0 if ao_longo_x else (meio.x if lado == 2 else -meio.x), FUNDO_CUBA / 2.0,
				(meio.y if lado == 0 else -meio.y) if ao_longo_x else 0.0)
			parede.material_override = mat_borda
			cuba.add_child(parede)
		_cubas[ing] = {"no": cuba, "fundo": interno, "n": -1, "pecas": Node3D.new()}
		cuba.add_child(_cubas[ing]["pecas"])
	if not Eventos.estoque_mudou.is_connected(atualizar):
		Eventos.estoque_mudou.connect(atualizar)
	atualizar()


func tamanho() -> Vector2:
	return Vector2(COLUNAS * TAM_CUBA.x + 0.02, int(ceil(float(ingredientes.size()) / COLUNAS)) * TAM_CUBA.y + 0.02)


## Quantas peças aparecem: proporcional ao estoque, mas nunca zero se ainda tem alguma coisa.
static func pecas_visiveis(estoque: int, capacidade: int) -> int:
	if estoque <= 0:
		return 0
	return clampi(int(ceil(float(estoque) / maxf(capacidade, 1) * MAX_PECAS)), 1, MAX_PECAS)


func atualizar() -> void:
	var cap := int(Dados.ramo(Jogo.ramo).get("capacidade_estacao", 20))
	for ing in _cubas:
		var c: Dictionary = _cubas[ing]
		var n := pecas_visiveis(int(Jogo.estoque_estacao.get(ing, 0)), cap)
		if n == int(c["n"]):
			continue
		c["n"] = n
		var pecas: Node3D = c["pecas"]
		for filho in pecas.get_children():
			filho.queue_free()
		(c["fundo"] as MeshInstance3D).material_override = _material_cuba(n == 0)
		for k in n:
			var p := _peca(ing)
			var camada := int(k / 4)
			var canto := k % 4
			var desloc := Vector3((canto % 2 - 0.5) * 0.065, 0.0, (int(canto / 2) - 0.5) * 0.07)
			if camada % 2 == 1:
				desloc = desloc.rotated(Vector3.UP, PI / 4.0) * 0.7  # a de cima assenta nos vãos
			var caixa := Vitrine.caixa_de(p)
			p.position = desloc + Vector3(0, ESPESSURA + camada * caixa.size.y * p.scale.y * 0.8 - caixa.position.y * p.scale.y, 0)
			p.rotation.y = float((k * 73) % 360) * PI / 180.0
			pecas.add_child(p)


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
	v.scale *= LARGURA_PECA / lado
	return v


func _material_cuba(vazia: bool) -> Material:
	# vazia: o fundo fica avermelhado, dá pra ver de longe que acabou
	return Visuais.material(Color("#E0605A") if vazia else Color("#8E979F"))


func _exit_tree() -> void:
	if Eventos.estoque_mudou.is_connected(atualizar):
		Eventos.estoque_mudou.disconnect(atualizar)
