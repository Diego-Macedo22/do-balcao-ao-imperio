class_name BancadaMontagem
extends ObjetoLoja
## Onde o lanche é montado. A carne vem da chapa na mão; os outros ingredientes ficam nos potinhos
## da bancada (estoque da estação). Mão vazia abre a tela de montagem. A montagem fica guardada aqui.

var montagem: Array = []  # ingredientes de baixo pra cima
var pontos_carne: Array = []  # ponto de cada carne posta na montagem
var _pilha_visual: Node3D


func preparar() -> void:
	if visual.name == "Placeholder":
		_placeholder_bancada()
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
	if j.mao_vazia():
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
	elif j.mao_vazia():
		loja.abrir_montagem(self)


# --- Montagem (tela, jogador e testes) ------------------------------------------------

func adicionar_carne(ponto: String) -> void:
	montagem.append("carne")
	pontos_carne.append(ponto)
	_atualizar_pilha()


func adicionar(ing: String) -> bool:
	if ing == "carne" or not Jogo.usar_da_estacao(ing):
		return false
	montagem.append(ing)
	_atualizar_pilha()
	return true


func descartar() -> void:
	montagem.clear()
	pontos_carne.clear()
	_atualizar_pilha()


func embrulhar() -> Dictionary:
	var lanche := {"tipo": "lanche", "ingredientes": montagem.duplicate(), "pontos_carne": pontos_carne.duplicate()}
	descartar()
	return lanche


func _atualizar_pilha() -> void:
	if _pilha_visual != null:
		_pilha_visual.queue_free()
	_pilha_visual = LancheVisual.criar(montagem, Jogo.ramo)
	# em cima da tábua (na bancada da Marin ela fica à esquerda; no placeholder, à direita)
	var x := 0.2 if visual.name == "Placeholder" else -0.22
	_pilha_visual.position = Vector3(x, tamanho.y + 0.03, 0.05)
	add_child(_pilha_visual)
