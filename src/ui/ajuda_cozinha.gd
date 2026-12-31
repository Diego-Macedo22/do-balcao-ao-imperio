class_name AjudaCozinha
extends Tutorial
## Depois das aulas do primeiro dia, a cozinha é do jogador; se ele para no meio de um pedido, um cartão mostra o próximo passo
## com a seta, a mesma animação do professor e o objeto aceso. Some quando o passo é feito, e deixa de aparecer conforme ele
## pega prática (Ritmo.experiencia). Quem decide o passo é o GuiaPedido; aqui só se escolhe do que cuidar primeiro.

const PARADO := 11.0  # s sem nada avançar até oferecer ajuda
const DE_NOVO := 5.0  # logo depois de uma ajuda, a próxima vem mais depressa: ele ainda está se achando
const ATE_EXPERIENCIA := 0.45
const ESPERA := ["", "esperar", "esperar_2", "esperar_fritas"]  # é só esperar: não há o que ensinar
const DEMOS := {"ajuda_anotar": ["usar", "bloquinho"], "ajuda_esfregao": ["usar", "esfregao"], "ajuda_passar": ["usar", "esfregao"], "bebida": ["usar", "acao_servir"]}

var _parado := 0.0
var _limite := PARADO
var _marca := ""
var _passo_agora: Dictionary = {}
var _chave := ""
var _calada := 0.0  # s que ainda fica quieta ("Agora não")
var _confere := 0.0
var _demo: DemoPasso
var _realce: RealceObjeto


func _ready() -> void:
	passos = ["ajuda"]
	super()
	name = "AjudaCozinha"
	_cartao.name = "CartaoAjuda"
	_seta.name = "SetaAjuda"
	_realce = RealceObjeto.new()
	loja.add_child(_realce)
	_realce.name = "RealceAjuda"
	_esconder()


func _montar_cartao() -> void:
	super()
	if Jogo.usar_toque():  # mais largo e mais baixo: o direcional fica embaixo dele
		_cartao.custom_minimum_size.x = Professor.LARGO_TOQUE
		_cartao.offset_right = _cartao.offset_left + Professor.LARGO_TOQUE
	_demo = DemoPasso.new()
	if Jogo.usar_toque():
		_demo.custom_minimum_size.y = 68.0
	var corpo := _texto.get_parent()
	corpo.add_child(_demo)
	corpo.move_child(_demo, _texto.get_index() + 1)
	_ok.visible = false


func _mostrar() -> void:  # a base chama ao nascer: aqui ele nasce escondido
	pass


func aberta() -> bool:
	return _cartao != null and _cartao.visible


## O que fazer agora, na ordem em que faz falta. {} = nada a dizer.
func calcular() -> Dictionary:
	var j := loja.jogador
	var p := _pedido_da_vez()
	var quem := _dono(p)
	var tipo := str(j.segurando.get("tipo", ""))
	if tipo in ["esfregao", "spray"]:
		var manchas := loja.sujeiras.filter(func(s): return is_instance_valid(s) and s.eh_mancha())
		return {"id": "ajuda_passar", "alvo": manchas[0]} if not manchas.is_empty() else {"id": "guardar_vassoura", "alvo": loja.suporte_vassoura}
	if tipo == "vassoura":
		var lixo := _lixo()
		return {"id": "varrer", "alvo": lixo[0]} if not lixo.is_empty() else {"id": "guardar_vassoura", "alvo": loja.suporte_vassoura}
	if tipo in ["dinheiro", "louca", "caixa"]:
		return GuiaPedido.mao_cheia(loja)
	if tipo in ["lixo_praia", "saco_lixo"] and loja is LojaQuiosque:
		var areia := (loja as LojaQuiosque).areia
		return {"id": "ajuda_coleta", "alvo": areia.coleta} if tipo == "saco_lixo" else {"id": "ajuda_cesta", "alvo": areia.lixeira_perto(j.global_position)}
	var s := GuiaPedido.passo(loja, p, quem) if p != null and tipo != "movel" else {}
	if not s.is_empty() and not str(s["id"]) in ESPERA:
		return s
	if tipo != "" :
		return {}
	var c := loja.cliente_aguardando_anotacao()
	if c != null:
		return {"id": "ajuda_anotar", "alvo": c}
	if not Jogo.funcionarios.is_empty():
		return {}  # dinheiro, louça e chão a equipe também faz
	for d in loja.dinheiros:
		if is_instance_valid(d):
			return {"id": "dinheiro", "alvo": d}
	if is_instance_valid(loja.pia):
		for prato in loja.pratos_na_mesa:
			if is_instance_valid(prato) and prato.sujo:
				return {"id": "louca", "alvo": prato}
		if loja.pia.suja > 0:
			return {"id": "lavar", "alvo": loja.pia}
	for l in loja.lixo_solto():
		if is_instance_valid(l):
			return {"id": "ajuda_catar", "alvo": l}
	for e in loja.estacoes.values():
		if is_instance_valid(e) and (e as EstacaoChef).suja >= EstacaoChef.PEDE_PANO and (e as EstacaoChef).pede_pano():
			return {"id": "ajuda_bancada", "alvo": e}
	if is_instance_valid(loja.suporte_vassoura):
		if not _lixo().is_empty():
			return {"id": "vassoura", "alvo": _gancho("vassoura")}
		if not loja.sujeiras.is_empty():
			return {"id": "ajuda_esfregao", "alvo": _gancho("balde_esfregao")}
	return {}


func _lixo() -> Array:
	return loja.sujeiras.filter(func(s): return is_instance_valid(s) and not s.eh_mancha())


func _gancho(id: String) -> Node3D:
	var g = loja.suporte_vassoura._ganchos.get(id)
	return g if is_instance_valid(g) else loja.suporte_vassoura


## O pedido que o jogador anotou primeiro. Só os de bancada: massa, pizza e prato de chef têm o próprio passo a passo.
func _pedido_da_vez() -> Pedido:
	if Jogo.ramo == "quiosque":
		for t in loja.tickets:
			if t is Pedido and _dono(t) != null:
				return t
		return null
	if Jogo.ramo != "lanchonete":
		return null
	for t in loja.tickets:
		if t is Pedido and Dados.ramo("lanchonete")["cardapio"].has(t.receita) and not PratosChef.eh_receita(t.receita) and _dono(t) != null:
			return t
	return null


func _dono(p: Pedido) -> Cliente:
	for c in loja.clientes:
		if p != null and is_instance_valid(c) and c.pedido == p:
			return c
	return null


## Muda quando alguma coisa anda: a mão, o passo, a louça, o chão. Só andar pela loja não conta: quem está perdido anda.
func _onde_parou() -> String:
	var a = _passo_agora.get("alvo")
	return "%s|%s|%s|%d|%d|%d" % [_passo_agora.get("id", ""), a.get_instance_id() if a is Node and is_instance_valid(a) else 0, loja.jogador.segurando.get("tipo", ""),
		loja.sujeiras.size() + loja.lixo_solto().size(), loja.pia.suja if is_instance_valid(loja.pia) else 0, loja.tickets.size()]


func _pode() -> bool:
	return Dicas.ligadas() and Jogo.tutorial_feito and loja.professor() == null and not is_instance_valid(loja.tutorial) and Jogo.fase in ["aberta", "fechando"] \
		and Ritmo.experiencia() < ATE_EXPERIENCIA and loja.jogador.moto == null and not loja.jogador.bloqueado and not loja.voce_longe()


func _process(delta: float) -> void:
	_t += delta
	_calada -= delta
	var livre := not loja.tem_tela_aberta() and loja.modo_obra == null
	_confere -= delta
	if _confere <= 0.0:
		_confere = 0.25
		if not _pode() or _calada > 0.0:
			_parado = 0.0
			_esconder()
			return
		_passo_agora = calcular()
		var m := _onde_parou()
		if m != _marca:
			_marca = m
			_limite = DE_NOVO if aberta() else PARADO
			_parado = 0.0
			_esconder()
	if _passo_agora.is_empty() or not livre:
		_esconder()
		return
	_parado += delta
	if _parado < _limite or (is_instance_valid(loja.dicas) and loja.dicas.atual != ""):
		return
	if not aberta():
		_abrir()
	_cartao.position.y = loja.hud.topo_dos_cartoes()
	var justo := _cartao.get_combined_minimum_size()  # o texto que quebra linha só sabe a altura depois de desenhado
	if _cartao.size.y > justo.y + 1.0:
		_cartao.size.y = justo.y
	_demo.frac = float(_passo_agora.get("frac", 0.0))
	var alvo = _passo_agora.get("alvo")
	if not alvo is Node3D or not is_instance_valid(alvo):
		_seta.visible = false
		_borda.alvo = null
		_realce.alvo = null
		return
	var onde: Vector3 = _em_cima(alvo, 0.55) if alvo is ObjetoLoja else (alvo as Node3D).global_position + Vector3.UP * (3.25 if alvo is Cliente else 0.7)
	_seta.visible = true
	_borda.alvo = onde
	_realce.alvo = alvo if not alvo is Cliente and not alvo is Sujeira else null
	_seta.global_position = onde + Vector3.UP * (0.12 * absf(sin(_t * 4.0)))


func _abrir() -> void:
	_cartao.visible = true
	_escrever()
	Visuais.tocar("pop_ui", -6.0)
	if not Acesso.calma:
		_cartao.pivot_offset = _cartao.size / 2.0
		_cartao.scale = Vector2(0.9, 0.9)
		_cartao.create_tween().tween_property(_cartao, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)


func _esconder() -> void:
	_cartao.visible = false
	_seta.visible = false
	_borda.alvo = null
	if _realce != null:
		_realce.alvo = null


func _escrever() -> void:
	if _passo_agora.is_empty() or _demo == null:
		return
	var id := str(_passo_agora["id"])
	var c := id if id.begins_with("ajuda_") else GuiaPedido.chave(_passo_agora)
	var ing := str(_passo_agora.get("ing", ""))
	var dono := _dono(_pedido_da_vez())
	var dados := {"ing": Dados.nome_ingrediente(ing).to_lower() if ing != "" else "", "nome": "", "prato": Dados.nome_receita(dono.pedido.receita) if dono != null else ""}
	_titulo.text = Dados.t(c + "_t", dados)
	_texto.text = Dados.t(c + "_toque" if Jogo.usar_toque() and Dados.textos.has(c + "_toque") else c, dados)
	_icone.texture = Visuais.icone("mao_gesto")
	_ok.visible = false
	_agir.visible = false
	_pular.text = Dados.t("ajuda_esconder")
	_pular.visible = true
	var d: Array = DEMOS.get(id, Professor.DEMOS.get(id, []))
	if Proteina.onde(ing) in ["fogao", "fritadeira"] and id == "chapa":
		d = ["levar", "@", str(PainelReceita.PASSO_DO_FOGO[Proteina.onde(ing)])]
	_demo.mostrar(str(d[0]) if not d.is_empty() else "", _desenho(d, 1, ing), _desenho(d, 2, ing))
	_cartao.offset_top = loja.hud.topo_dos_cartoes()
	_cartao.size = Vector2.ZERO


func _desenho(d: Array, k: int, ing: String) -> Texture2D:
	if d.size() <= k or str(d[k]) == "":
		return null
	match str(d[k]):
		"&": return Visuais.icone("bloquinho")
		"@": return Visuais.icone(PainelReceita.icone_de(ing if ing != "" else "pao"))
	return Visuais.icone(str(d[k]))


## "Agora não": some por um minuto e meio.
func pular_tutorial() -> void:
	_calada = 90.0
	_esconder()


func _exit_tree() -> void:
	for n in [_seta, _borda, _cartao, _realce]:
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			n.queue_free()
