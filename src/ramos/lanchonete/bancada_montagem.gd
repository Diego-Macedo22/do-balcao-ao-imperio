class_name BancadaMontagem
extends ObjetoLoja
## Onde o lanche é montado. A carne vem da chapa na mão; os outros ingredientes ficam nos potinhos
## da bancada (estoque da estação). Mão vazia abre a tela de montagem. A montagem fica guardada aqui.
## Pão e tomate chegam inteiros na tábua e só entram no lanche depois da faquinha: o pão vira
## base (vai pra pilha) e topo (fica de lado até embrulhar); o tomate vira fatia. A batata também
## chega inteira: cortada, vira palitos que ficam ao lado da tábua até alguém levar pra fritadeira.

const TEMPO_CORTE := 0.75
const ESCALA_BATATA_INTEIRA := 0.5  # a batata da Marin tem 32 cm: na tábua fica do tamanho de uma batata
# lugares no tampo (x, z) relativos ao centro da tábua da Marin (x -0.25)
const TABUA_X := -0.25
const LUGAR_PILHA := Vector2(-0.11, -0.06)
const LUGAR_CORTE := Vector2(0.2, 0.12)
const LUGAR_TOPO := Vector2(0.22, -0.2)
const LUGAR_FACA := Vector2(0.05, 0.31)  # descansando na beirada da frente, à vista
const LUGAR_FRITAS := Vector2(0.4, 0.02)  # entre a tábua e os potinhos
const LUGAR_PALITOS := Vector2(0.42, 0.2)  # na frente das fritas, deitados no sentido da bancada

var montagem: Array = []  # ingredientes de baixo pra cima
var pontos_carne: Array = []  # ponto de cada carne posta na montagem
var na_tabua := ""  # ingrediente inteiro esperando a faquinha
var fritas := ""  # ponto da porção de fritas que vai junto ("" = sem fritas)
var cortando := false
var palitos := false  # batata cortada esperando ir pra fritadeira
var _pilha_visual: Node3D
var _tabua_visual: Node3D
var _topo_visual: Node3D
var _fritas_visual: Node3D
var _palitos_visual: Node3D
var _faca: Node3D
var _geracao := 0  # descartar no meio do corte cancela o corte


func preparar() -> void:
	if visual.name == "Placeholder":
		_placeholder_bancada()
	_faca = Node3D.new()
	_faca.name = "Faquinha"
	var f := Visuais.modelo("loja", "faquinha", Jogo.ramo, Vector3(0.45, 0.02, 0.04), {"cor": Color("#C9CED3")})
	_faca.add_child(f)
	add_child(_faca)
	_faca.position = _no_tampo(LUGAR_FACA)
	_atualizar_pilha()


## Placeholder até a Marin mandar a bancada: tábua de corte e potinhos dos ingredientes no tampo.
func _placeholder_bancada() -> void:
	var tabua := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.42, 0.03, 0.32)
	tabua.mesh = m
	tabua.material_override = Visuais.material(Color("#C89B62"))
	tabua.position = Vector3(0.2, tamanho.y + 0.015, 0.05)
	visual.add_child(tabua)
	var ings: Array = Dados.ramo(Jogo.ramo).get("ingredientes", []).filter(func(i): return i != "carne")
	for i in ings.size():
		var pote := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.06
		c.bottom_radius = 0.05
		c.height = 0.07
		c.radial_segments = 10
		c.rings = 1
		pote.mesh = c
		var cor := Color(str(Dados.produtos.get(ings[i], {}).get("cor_placeholder", "#999999")))
		pote.material_override = Visuais.material(cor)
		pote.position = Vector3(-0.5 + (i % 3) * 0.14, tamanho.y + 0.035, -0.12 + int(i / 3) * 0.15)
		visual.add_child(pote)


func acao(j: Jogador) -> String:
	if j.segura("caixa"):
		var ing := str(j.segurando["ingrediente"])
		if Jogo.estacao_cheia(ing):
			return Dados.t("acao_estacao_cheia", {"ing": Dados.nome_ingrediente(ing)})
		return Dados.t("acao_repor", {"ing": Dados.nome_ingrediente(ing).to_lower()})
	if j.segura("carne"):
		if str(j.segurando.get("ponto", "")) == "queimado":
			return Dados.t("acao_carne_queimada_lixo")
		return Dados.t("acao_carne_no_lanche")
	if j.segura("fritas"):
		if str(j.segurando.get("ponto", "")) == "queimado":
			return Dados.t("acao_fritas_queimadas_lixo")
		if fritas != "":
			return Dados.t("acao_ja_tem_fritas")
		return Dados.t("acao_fritas_no_lanche")
	if j.mao_vazia():
		if palitos:
			return Dados.t("acao_pegar_palitos")
		return Dados.t("acao_montar_lanche")
	return Dados.t("acao_mao_cheia")


func interagir(j: Jogador) -> void:
	if j.segura("caixa"):
		var ing := str(j.segurando["ingrediente"])
		if not Jogo.estacao_cheia(ing):
			j.esvaziar_mao()
			Jogo.repor_estacao(ing)
			Visuais.tocar("repor")
	elif j.segura("carne"):
		if str(j.segurando.get("ponto", "")) == "queimado":
			Eventos.avisar(Dados.t("aviso_carne_queimada_lixo"), "ruim")
			return
		adicionar_carne(str(j.esvaziar_mao().get("ponto", "ponto")))
	elif j.segura("fritas"):
		if str(j.segurando.get("ponto", "")) == "queimado":
			Eventos.avisar(Dados.t("aviso_fritas_queimadas_lixo"), "ruim")
			return
		if fritas == "":
			por_fritas(str(j.esvaziar_mao().get("ponto", "ponto")))
	elif j.mao_vazia():
		if palitos:
			j.segurar(pegar_palitos())
			return
		loja.abrir_montagem(self)


# --- Montagem (tela, jogador e testes) ------------------------------------------------

func adicionar_carne(ponto: String) -> void:
	montagem.append("carne")
	pontos_carne.append(ponto)
	_atualizar_pilha()


## O que a tela chama ao tocar num ingrediente: os que precisam de faca vão inteiros pra tábua.
func escolher(ing: String) -> bool:
	if cortando or na_tabua != "":
		return false
	if not precisa_cortar(ing):
		return adicionar(ing)
	if ing == "pao" and montagem.has("pao"):
		return false
	if eh_de_fritar(ing) and palitos:
		return false
	if not Jogo.usar_da_estacao(ing):
		return false
	na_tabua = ing
	_atualizar_tabua()
	return true


func precisa_cortar(ing: String) -> bool:
	return ing in Dados.ramo(Jogo.ramo).get("cortar", [])


func eh_de_fritar(ing: String) -> bool:
	return ing in Dados.ramo(Jogo.ramo).get("fritar", [])


## Tira os palitos de batata de perto da tábua (pra levar à fritadeira).
func pegar_palitos() -> Dictionary:
	if not palitos:
		return {}
	palitos = false
	_atualizar_palitos()
	return {"tipo": "batata_palito"}


## Passa a faquinha no que está na tábua; quando termina, o pedaço entra no lanche.
func cortar() -> void:
	if na_tabua == "" or cortando:
		return
	cortando = true
	var g := _geracao
	var ing := na_tabua
	Visuais.tocar("cortar")
	var tw := _faca.create_tween()
	var alvo := _no_tampo(LUGAR_CORTE)
	var descanso := _no_tampo(LUGAR_FACA)
	tw.tween_property(_faca, "position", alvo + Vector3(-0.05, 0.25, 0), 0.12)
	if ing == "pao":
		# corte deitado, no meio do pão, indo e voltando
		var meio := alvo + Vector3(0, 0.06, 0)
		for i in 2:
			tw.tween_property(_faca, "position", meio + Vector3(0.12, 0, 0), 0.11)
			tw.tween_property(_faca, "position", meio + Vector3(-0.12, 0, 0), 0.11)
	else:
		# picando de cima pra baixo, andando pro lado
		for i in 3:
			var x := -0.06 + 0.06 * i
			tw.tween_property(_faca, "position", alvo + Vector3(x, 0.02, 0), 0.07)
			tw.tween_property(_faca, "position", alvo + Vector3(x, 0.16, 0), 0.07)
	tw.tween_property(_faca, "position", descanso, 0.12)
	await get_tree().create_timer(TEMPO_CORTE).timeout
	if g != _geracao or not is_inside_tree():
		return
	cortando = false
	na_tabua = ""
	if eh_de_fritar(ing):
		palitos = true
		_atualizar_palitos()
	else:
		montagem.append(ing)
	_atualizar_tabua()
	_atualizar_pilha()


func por_fritas(ponto_fritas: String) -> void:
	fritas = ponto_fritas
	_atualizar_fritas()


func adicionar(ing: String) -> bool:
	if ing == "carne" or not Jogo.usar_da_estacao(ing):
		return false
	montagem.append(ing)
	_atualizar_pilha()
	return true


func descartar() -> void:
	montagem.clear()
	pontos_carne.clear()
	na_tabua = ""
	fritas = ""
	_atualizar_fritas()
	_geracao += 1
	if cortando:
		cortando = false
		_faca.position = _no_tampo(LUGAR_FACA)
	_atualizar_tabua()
	_atualizar_pilha()


func embrulhar() -> Dictionary:
	var lanche := {"tipo": "lanche", "ingredientes": montagem.duplicate(), "pontos_carne": pontos_carne.duplicate(),
		"fritas": fritas}
	descartar()
	return lanche


func _atualizar_pilha() -> void:
	if _pilha_visual != null:
		_pilha_visual.queue_free()
	_pilha_visual = LancheVisual.criar(montagem, Jogo.ramo)
	_pilha_visual.position = _no_tampo(LUGAR_PILHA)
	add_child(_pilha_visual)
	# o topo do pão espera de lado, pra fechar quando embrulhar
	if _topo_visual != null:
		_topo_visual.queue_free()
		_topo_visual = null
	if montagem.has("pao"):
		_topo_visual = Visuais.modelo("produto", "pao_cima", Jogo.ramo, Vector3(0.3, 0.1, 0.3),
			{"forma": "cilindro", "cor": Color("#E3B26B")})
		_topo_visual.position = _no_tampo(LUGAR_TOPO)
		add_child(_topo_visual)


func _atualizar_fritas() -> void:
	if _fritas_visual != null:
		_fritas_visual.queue_free()
		_fritas_visual = null
	if fritas == "":
		return
	_fritas_visual = Fritadeira.porcao_visual(fritas)
	_fritas_visual.position = _no_tampo(LUGAR_FRITAS)
	add_child(_fritas_visual)


func _atualizar_palitos() -> void:
	if _palitos_visual != null:
		_palitos_visual.queue_free()
		_palitos_visual = null
	if not palitos:
		return
	_palitos_visual = Visuais.modelo("produto", "batata_palito", Jogo.ramo, Vector3(0.3, 0.05, 0.25),
		{"cor": Fritadeira.COR_CRUA})
	_palitos_visual.rotation.y = PI / 2
	_palitos_visual.position = _no_tampo(LUGAR_PALITOS)
	add_child(_palitos_visual)


func _atualizar_tabua() -> void:
	if _tabua_visual != null:
		_tabua_visual.queue_free()
		_tabua_visual = null
	if na_tabua == "":
		return
	var cor := Color(str(Dados.produtos.get(na_tabua, {}).get("cor_placeholder", "#999999")))
	_tabua_visual = Visuais.modelo("produto", na_tabua, Jogo.ramo, Vector3(0.26, 0.14, 0.26),
		{"forma": "cilindro", "cor": cor})
	if na_tabua == "batata" and _tabua_visual.name != "Placeholder":
		_tabua_visual.scale = Vector3.ONE * ESCALA_BATATA_INTEIRA
	_tabua_visual.position = _no_tampo(LUGAR_CORTE)
	add_child(_tabua_visual)


## Ponto no tampo a partir de um lugar relativo à tábua (no placeholder a tábua fica em x 0.2).
func _no_tampo(lugar: Vector2) -> Vector3:
	var tabua := 0.2 if visual.name == "Placeholder" else TABUA_X
	return Vector3(tabua + lugar.x, tamanho.y + 0.03, lugar.y)
