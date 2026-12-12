class_name Chapa
extends ObjetoLoja
## Estação própria da lanchonete. A carne continua fritando mesmo com o jogador longe (pode queimar).
## A montagem em andamento também fica guardada aqui.

var carne_na_chapa := false
var tempo_carne := 0.0
var montagem: Array = []  # ingredientes de baixo pra cima
var pontos_carne: Array = []  # ponto de cada carne colocada na montagem
var _carne_visual: Node3D
var _pilha_visual: Node3D
var _avisou_queimando := false


func preparar() -> void:
	_carne_visual = Visuais.modelo("produto", "carne", Jogo.ramo, Vector3(0.13, 0.03, 0.13),
		{"forma": "cilindro", "cor": Color(str(Dados.produtos["carne"]["cor_placeholder"]))})
	_carne_visual.position = Vector3(-0.35, tamanho.y, 0.05)
	_carne_visual.visible = false
	add_child(_carne_visual)
	Eventos.estoque_mudou.connect(_atualizar_pilha)


func limites() -> Dictionary:
	return Dados.ramo(Jogo.ramo).get("chapa", {"cru_ate": 4.0, "queima_depois": 9.0})


func ponto_atual() -> String:
	if not carne_na_chapa:
		return ""
	var lim := limites()
	if tempo_carne < float(lim["cru_ate"]):
		return "cru"
	if tempo_carne <= float(lim["queima_depois"]):
		return "ponto"
	return "queimado"


func _process(delta: float) -> void:
	if not carne_na_chapa:
		return
	tempo_carne += delta
	var lim := limites()
	var t := clampf(tempo_carne / float(lim["queima_depois"]), 0.0, 1.3)
	var cor := Color("#C77B6B").lerp(Color("#7A4128"), minf(t, 1.0))
	if t > 1.0:
		cor = Color("#2B1A12")
	var mi := _carne_visual.find_child("*", true, false)
	if mi is MeshInstance3D:
		(mi as MeshInstance3D).material_override = Visuais.material(Color(snappedf(cor.r, 0.05), snappedf(cor.g, 0.05), snappedf(cor.b, 0.05)))
	if not _avisou_queimando and tempo_carne > float(lim["queima_depois"]) - 1.5 and not loja.montagem_aberta():
		_avisou_queimando = true
		Eventos.avisar(Dados.t("aviso_carne_queimando"), "ruim")


func acao(j: Jogador) -> String:
	if j.segura("caixa"):
		var ing := str(j.segurando["ingrediente"])
		if Jogo.estacao_cheia(ing):
			return Dados.t("acao_estacao_cheia", {"ing": Dados.nome_ingrediente(ing)})
		return Dados.t("acao_repor", {"ing": Dados.nome_ingrediente(ing).to_lower()})
	if j.mao_vazia():
		return Dados.t("acao_usar_chapa")
	return Dados.t("acao_mao_cheia")


func interagir(j: Jogador) -> void:
	if j.segura("caixa"):
		var ing := str(j.segurando["ingrediente"])
		if not Jogo.estacao_cheia(ing):
			j.esvaziar_mao()
			Jogo.repor_estacao(ing)
			Visuais.tocar("repor")
	elif j.mao_vazia():
		loja.abrir_montagem(self)


# --- Ações usadas pela tela de montagem ---------------------------------------

func colocar_carne() -> bool:
	if carne_na_chapa or not Jogo.usar_da_estacao("carne"):
		return false
	carne_na_chapa = true
	tempo_carne = 0.0
	_avisou_queimando = false
	_carne_visual.visible = true
	Visuais.tocar("chapa_chiando")
	return true


func tirar_carne() -> void:
	if not carne_na_chapa:
		return
	montagem.append("carne")
	pontos_carne.append(ponto_atual())
	carne_na_chapa = false
	_carne_visual.visible = false
	_atualizar_pilha()


func adicionar(ing: String) -> bool:
	if not Jogo.usar_da_estacao(ing):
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
	_pilha_visual.position = Vector3(0.35, tamanho.y, 0.05)
	add_child(_pilha_visual)
