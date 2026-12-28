class_name EstacaoEmbalagem
extends ObjetoLoja
## Balcão de Embalagem: atrás, a estante com as caixas de pizza (P, M, G), a caixinha, o saco e o pote; na frente, o lugar de embalar.
## Mirar numa pilha abre aquela embalagem (e já põe dentro o que você tem na mão). Depois é fechar e levar. Pizza maior que a caixa só
## entra dobrada, e o freguês repara. Também aceita comida arremessada, se couber.

const TAMPO := 0.8
const FUNDO_Z := -0.27
const LUGAR := Vector3(0, TAMPO + 0.002, 0.08)
const CORPO := Color("#E8D5B5")
const MADEIRA := Color("#A8703F")
# x, largura e altura da pilha de cada uma na estante
const PILHAS := {
	"caixa_p": [-0.60, 0.20, 0.20], "caixa_m": [-0.355, 0.25, 0.25], "caixa_g": [-0.065, 0.30, 0.30],
	"caixinha": [0.205, 0.19, 0.2], "saco": [0.405, 0.17, 0.26], "pote": [0.605, 0.19, 0.24]}

var aberta := ""  # embalagem no lugar de embalar ("" = nenhuma)
var lanche: Dictionary = {}  # o que está dentro dela
var fechada := false
var _visual: Node3D
var _pilhas := {}  # id -> Node3D


static func eh_daqui(id: String) -> bool:
	return id == "estacao_embalagem"


func montar(p_loja: Node, _categoria: String, id: String, p_tamanho: Vector3, _opcoes: Dictionary = {}, _interagivel := true) -> ObjetoLoja:
	loja = p_loja
	tamanho = p_tamanho
	name = "EstacaoEmbalagem"
	collision_layer = 1 | 2
	collision_mask = 0
	var forma := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(p_tamanho.x, TAMPO, p_tamanho.z)
	forma.shape = b
	forma.position.y = TAMPO / 2.0
	add_child(forma)
	var sombra := SombraContato.da_peca(p_tamanho, {})
	if sombra != null:
		add_child(sombra)
	visual = desenho(id)
	add_child(visual)
	for k: String in PILHAS:
		_pilhas[k] = visual.get_node(k)
		var m: Array = PILHAS[k]
		PontoToque.criar(self, Vector3(m[1], m[2] + 0.04, 0.16), Vector3(m[0], TAMPO + m[2] / 2.0, FUNDO_Z),
			func(): return _acao_pilha(k), func(j): _na_pilha(j, k))
	add_to_group(Arremessaveis.ALVO)
	return self


static func desenho(_id: String) -> Node3D:
	var r := Node3D.new()
	r.name = "Visual"
	var c := Node3D.new()
	c.name = "Corpo"
	r.add_child(c)
	var B := EmbalagemVisual._bloco
	B.call(c, Vector3(1.46, TAMPO - 0.1, 0.62), Vector3(0, (TAMPO - 0.1) / 2.0 + 0.05, -0.01), CORPO)
	B.call(c, Vector3(1.38, 0.05, 0.56), Vector3(0, 0.025, -0.01), Color("#5B4636"))
	B.call(c, Vector3(1.5, 0.05, 0.7), Vector3(0, TAMPO - 0.025, 0), MADEIRA)
	B.call(c, Vector3(1.465, 0.09, 0.625), Vector3(0, 0.6, -0.01), EmbalagemVisual.FAIXA)
	B.call(c, Vector3(1.5, 0.36, 0.025), Vector3(0, TAMPO + 0.18, -0.337), MADEIRA)
	B.call(c, Vector3(1.5, 0.05, 0.02), Vector3(0, TAMPO + 0.025, FUNDO_Z + 0.09), MADEIRA)
	for s: float in [-1.0, 1.0]:
		B.call(c, Vector3(0.025, 0.36, 0.17), Vector3(s * 0.737, TAMPO + 0.18, -0.26), MADEIRA)
	# rolo de fita e carimbo na ponta do tampo
	var fita := EmbalagemVisual._tubo(c, 0.05, 0.05, 0.035, Vector3(0.62, TAMPO + 0.05, 0.2), EmbalagemVisual.KRAFT_CLARO)
	fita.rotation.z = PI / 2.0
	_juntar(c)
	for k: String in PILHAS:
		var p := _pilha(k)
		p.name = k
		p.position = Vector3(PILHAS[k][0], TAMPO, FUNDO_Z)
		r.add_child(p)
	return r


static func _juntar(n: Node3D) -> void:
	Visuais.juntar(n, n.find_children("*", "MeshInstance3D", true, false))


static func _pilha(k: String) -> Node3D:
	var r := Node3D.new()
	var alto: float = PILHAS[k][2]
	if k.begins_with("caixa_"):  # desmontadas, em pé, com a tampa pra frente
		for i in 4:
			EmbalagemVisual._bloco(r, Vector3(alto, alto, 0.014), Vector3(0, alto / 2.0, -0.036 + i * 0.022), EmbalagemVisual.KRAFT if i % 2 == 0 else EmbalagemVisual.KRAFT_CLARO)
		var f := EmbalagemVisual._tubo(r, alto * 0.33, alto * 0.33, 0.004, Vector3(0, alto * 0.53, 0.039), EmbalagemVisual.FAIXA)
		f.rotation.x = PI / 2.0
		_juntar(r)
		EmbalagemVisual._letra(r, Embalagens.letra(k.trim_prefix("caixa_")), Vector3(0, alto * 0.53, 0.044), alto * 0.5, Vector3.ZERO)
		return r
	match k:
		"caixinha":
			for i in 3:
				var c := EmbalagemVisual.criar("caixinha")
				c.scale = Vector3(0.8, 0.45, 0.66)
				c.position.y = i * 0.068
				r.add_child(c)
		"saco":
			for i in 3:
				var s := EmbalagemVisual._bloco(r, Vector3(0.15, 0.24, 0.012), Vector3(0, 0.12, -0.03 + i * 0.03), EmbalagemVisual.KRAFT if i % 2 == 0 else EmbalagemVisual.KRAFT_CLARO)
				s.rotation.x = -0.06
			EmbalagemVisual._bloco(r, Vector3(0.152, 0.045, 0.014), Vector3(0, 0.06, 0.034), EmbalagemVisual.FAIXA)
		"pote":
			for i in 5:
				EmbalagemVisual._tubo(r, 0.068, 0.085, 0.05, Vector3(0, 0.025 + i * 0.038, 0), EmbalagemVisual.PAPEL if i % 2 == 0 else EmbalagemVisual.FILME)
			EmbalagemVisual._tubo(r, 0.086, 0.086, 0.012, Vector3(0, 0.208, 0), EmbalagemVisual.FAIXA)
	_juntar(r)
	return r


# --- As pilhas -------------------------------------------------------------------------------------

func _acao_pilha(k: String) -> String:
	var j: Jogador = loja.jogador
	if not lanche.is_empty():
		return "!" + Dados.t("emb_acao_ocupada")
	if j.segura("lanche") and not j.segurando.has("embalagem"):
		match Embalagens.cabe(k, j.segurando):
			"": return Dados.t("emb_acao_por", {"nome": Embalagens.nome(k)})
			"dobra": return Dados.t("emb_acao_dobrar", {"nome": Embalagens.nome(k), "t": Embalagens.letra(Embalagens.tamanho(j.segurando))})
			"tudo": return "!" + Dados.t("emb_nao_cabe_tudo")
		return "!" + Dados.t("emb_nao_serve", {"nome": Embalagens.nome(k)})
	if not (j.mao_vazia() or j.bandeja_com_espaco()):
		return "!" + Dados.t("acao_mao_cheia")
	if aberta == k:
		return Dados.t("emb_acao_guardar")
	return Dados.t("emb_acao_abrir", {"nome": Embalagens.nome(k), "v": Dados.reais(float(Embalagens.tipo(k)["custo"]))})


func _na_pilha(j: Jogador, k: String) -> void:
	if _acao_pilha(k).begins_with("!"):
		return
	var com_lanche := j.segura("lanche")
	if aberta == k and not com_lanche:  # desistiu: volta pra pilha
		_limpar()
		Visuais.tocar("caixa_abre", -8.0)
		return
	if aberta != k:
		abrir(k)
	if com_lanche:
		guardar(j.esvaziar_mao())


## Abre a embalagem no lugar de embalar: sai da pilha, desdobra e a tampa sobe.
func abrir(k: String, paga := true) -> void:
	_limpar()
	aberta = k
	if paga:
		Embalagens.gastar(k)
	pulinho(k)
	_visual = EmbalagemVisual.criar(k, true)
	_visual.position = LUGAR
	add_child(_visual)
	Visuais.tocar("caixa_abre", -4.0)
	var t := EmbalagemVisual.tampa(_visual)
	if k.begins_with("caixa_"):
		EmbalagemVisual.dobrar(_visual)
		return
	_visual.scale = Vector3(1, 0.08, 1)
	var tw := _visual.create_tween()
	tw.tween_property(_visual, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if t != null:
		t.rotation.x = 0.0
		tw.parallel().tween_property(t, "rotation:x", -EmbalagemVisual.ABRE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func pulinho(k: String) -> void:
	var p: Node3D = _pilhas.get(k)
	if p == null or not is_inside_tree():
		return
	var tw := p.create_tween()
	tw.tween_property(p, "position:y", TAMPO + 0.05, 0.08)
	tw.tween_property(p, "position:y", TAMPO, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


# --- O lugar de embalar --------------------------------------------------------------------------------

func acao(j: Jogador) -> String:
	if aberta == "":
		if j.segura("lanche") and not j.segurando.has("embalagem"):
			return "!" + Dados.t("emb_acao_escolha")
		if j.segura("embalagem"):
			return Dados.t("emb_acao_por_vazia")
		return "!" + Dados.t("emb_acao_mire") if j.mao_vazia() else ""
	if lanche.is_empty():
		if j.segura("lanche") and not j.segurando.has("embalagem"):
			return _acao_pilha(aberta)
		return Dados.t("emb_acao_pegar_vazia") if j.mao_vazia() else ""
	if not fechada:
		if j.segura("bebida") and str(lanche.get("bebida", "")) == "" and Embalagens.familia(lanche) != "lanche":
			return Dados.t("emb_acao_bebida")
		return Dados.t("emb_acao_fechar")
	if j.mao_vazia() or j.bandeja_com_espaco():
		return Dados.t("emb_acao_levar")
	return "!" + Dados.t("acao_mao_cheia")


func interagir(j: Jogador) -> void:
	if acao(j) == "" or acao(j).begins_with("!"):
		return
	if aberta == "":
		abrir(str(j.esvaziar_mao().get("id", "caixa_m")), false)
	elif lanche.is_empty():
		if j.segura("lanche"):
			guardar(j.esvaziar_mao())
		else:
			var id := aberta
			_limpar()
			j.segurar({"tipo": "embalagem", "id": id})
			Visuais.tocar("caixa_abre", -8.0)
	elif not fechada:
		if j.segura("bebida") and str(lanche.get("bebida", "")) == "" and Embalagens.familia(lanche) != "lanche":
			lanche["bebida"] = str(j.esvaziar_mao().get("sabor", ""))
			_redesenhar()
			Visuais.tocar("repor")
		else:
			fechar()
	else:
		var l := lanche
		_limpar()
		j.receber_lanche(l)
		Visuais.tocar("embrulhar_som")


## A comida cai dentro da embalagem aberta. Pizza maior que a caixa: dobra, estufa e avisa.
func guardar(item: Dictionary) -> bool:
	if aberta == "" or not lanche.is_empty() or not Embalagens.cabe(aberta, item) in ["", "dobra"]:
		return false
	Embalagens.por(item, aberta)
	lanche = item
	fechada = false
	_redesenhar()
	EmbalagemVisual.dobrar(_visual)  # as abas sobem em volta da pizza
	var c := _visual.get_node("Comida") as Node3D
	var y := c.position.y
	c.position.y = y + 0.2
	var tw := c.create_tween()
	tw.tween_property(c, "position:y", y, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if item["embalagem"]["dobrada"]:
		c.scale = Vector3(1.4, 0.6, 1.4)
		tw.parallel().tween_property(c, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		Visuais.tocar("erro_pedido", -6.0)
		Eventos.avisar(Dados.t("emb_aviso_dobrou"), "ruim")
	else:
		Visuais.tocar("prato_colocado")
		if Embalagens.folga(item) > 0:
			Eventos.avisar(Dados.t("emb_aviso_sobra"))
	return true


func fechar() -> void:
	if lanche.is_empty() or fechada:
		return
	fechada = true
	lanche["embalagem"]["fechada"] = true
	Visuais.tocar("embrulhar_som")
	var t := EmbalagemVisual.tampa(_visual)
	if t == null:  # o saco: dobra a boca
		_redesenhar()
		_visual.scale = Vector3(1.1, 0.85, 1.1)
		_visual.create_tween().tween_property(_visual, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	var tw := t.create_tween()
	tw.tween_property(t, "rotation:x", 0.0, 0.18).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_redesenhar()
		Efeitos.poeira(loja, to_global(LUGAR)))


func _redesenhar() -> void:
	if _visual != null:
		remove_child(_visual)
		_visual.queue_free()
	_visual = EmbalagemVisual.do_lanche(lanche)
	_visual.position = LUGAR
	add_child(_visual)


func _limpar() -> void:
	aberta = ""
	lanche = {}
	fechada = false
	if _visual != null:
		_visual.queue_free()
		_visual = null


# --- Arremesso ---------------------------------------------------------------------------------------

func aceita_arremesso(item: Dictionary) -> bool:
	if str(item.get("tipo", "")) == "embalagem":
		return aberta == ""
	return str(item.get("tipo", "")) == "lanche" and not item.has("embalagem") and aberta != "" and lanche.is_empty() \
		and Embalagens.cabe(aberta, item) == ""


func ponto_de_encaixe(_item: Dictionary) -> Vector3:
	return to_global(LUGAR + Vector3(0, 0.05, 0))


func receber_arremesso(item: Dictionary, _quem: Node) -> bool:
	if not aceita_arremesso(item):
		return false
	if str(item["tipo"]) == "embalagem":
		abrir(str(item.get("id", "caixa_m")), false)
		return true
	return guardar(item)
