class_name Dicas
extends Node
## Dicas no momento certo, depois do tutorial da primeira partida: quando uma situação aparece pela primeira vez (um
## pedido que usa o fogão, a primeira sujeira, a caixa na calçada...), um cartãozinho diz o que fazer, uma seta mostra
## onde e o jogo confere sozinho quando foi feito. Uma por vez, sem parar nada; cada uma se aprende uma vez só.
## Pra criar outra: uma linha em LISTA, o texto dica_<id> (e _toque/_teclas se mudar) e os casos em _quando, _alvo e _feito.

const LISTA := [
	# id, ícone. Na ordem de importância: a primeira que servir aparece.
	["lixo", "acao_lixo"], ["estacao", "chapeu_chef"], ["forno", "acao_forno"], ["fritadeira", "acao_fritar"], ["fogao", "acao_fogao"],
	["bebida", "acao_servir"], ["mesa", "acao_servir"], ["louca", "conquista_louca_brilhando"], ["sujeira", "vassoura"], ["lixo_areia", "lixo_copo"], ["reposicao", "estoque_vazio"],
	["caixa", "estoque_cheio"], ["delivery", "icone_mapa"], ["pilotar", "icone_mapa"], ["obra", "novo"], ["melhoria", "estrela_xp"], ["cardapio", "livro_receitas"],
	["tema", "conquista_freguesia"],
	["v_caixa", "moeda"], ["v_chamou", "app_vendas"], ["v_buscar", "estoque_cheio"], ["v_repor", "estoque_vazio"], ["v_comprar", "app_fornecedores"], ["v_setor", "app_mercadoria"], ["v_estacao", "est_montagem"],
	["equipe", "chapeu_bone"], ["moto", "icone_mapa"], ["camera", "camera_inclinada"], ["charme", "flor"], ["ajuda", "info"]]
## As que só fazem sentido onde tem cozinha (as "v_" são das lojas de prateleira).
const SO_COZINHA := ["lixo", "estacao", "forno", "fritadeira", "fogao", "bebida", "mesa", "louca", "reposicao", "delivery", "melhoria", "cardapio", "tema"]
const DURA := 32.0
const DESCANSO := 9.0  # s entre uma dica e outra
const VEZES := 3

var loja: Loja
var atual := ""
var _cartao: PanelContainer
var _icone: TextureRect
var _texto: Label
var _seta: Sprite3D
var _aro: MeshInstance3D
var _borda: Apontador
var _realce: Panel
var _t := 0.0
var _resta := 0.0
var _pausa := 6.0
var _mostradas: Dictionary = {}  # nesta sessão
var _marca: Dictionary = {}  # como estava quando a dica apareceu
var _saindo := false
var _guia := ""  # assunto do "Me mostre" (TelaAjuda): a seta fica até o jogador chegar lá


static func ligadas() -> bool:
	return bool(Dados.cfg("tutorial", true)) and Jogo.dicas_ligadas


func _ready() -> void:
	name = "Dicas"
	_cartao = PanelContainer.new()
	_cartao.name = "CartaoDica"
	var sb := Tema.cartao().duplicate()
	if sb is StyleBoxFlat:
		sb.border_color = Color("#2FA6A0")
		sb.set_border_width_all(4)
	_cartao.add_theme_stylebox_override("panel", sb)
	_cartao.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_cartao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao.position = Vector2(20, 318)
	_cartao.custom_minimum_size = Vector2(390, 0)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao.add_child(h)
	_icone = PainelReceita.imagem("novo", 58)
	_icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_icone)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	_texto = Tema.rotulo("", 20)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size = Vector2(250, 0)
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_texto)
	var x := Tema.botao_icone("fechar", dispensar, 56.0)  # alvo pro dedo
	Tema.pintar_botao(x, Tema.ALERTA.darkened(0.1))
	x.name = "Dispensar"
	x.focus_mode = Control.FOCUS_NONE
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(x)
	_cartao.visible = false
	loja.ui.add_child(_cartao)
	_realce = Panel.new()
	var rb := StyleBoxFlat.new()
	rb.bg_color = Color(1, 1, 1, 0)
	rb.border_color = Color("#FFD23F")
	rb.set_border_width_all(6)
	rb.set_corner_radius_all(18)
	_realce.add_theme_stylebox_override("panel", rb)
	_realce.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_realce.visible = false
	loja.ui.add_child(_realce)
	_borda = Apontador.new()
	loja.ui.add_child(_borda)
	_seta = Sprite3D.new()
	_seta.name = "SetaDica"
	_seta.texture = Visuais.icone("seta_baixo")
	_seta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_seta.no_depth_test = true
	_seta.render_priority = 10
	_seta.pixel_size = 0.0011
	_seta.visible = false
	loja.add_child(_seta)
	_aro = MiniJogo.anel(0.55, 0.05, Color("#FFD23F", 0.8), 2)
	_aro.visible = false
	loja.add_child(_aro)
	Eventos.desbloqueio.connect(func(_a, _b): _marca["liberou"] = true)
	Dados.idioma_mudou.connect(_escrever)
	Acesso.mudou.connect(func(_k): _escrever())


# --- "Me mostre" (TelaAjuda) ------------------------------------------------------------------------

## Onde fica cada assunto do "Como jogar" (null = não tem um lugar só, ou a loja ainda não tem).
static func lugar_de(p_loja: Loja, assunto: String) -> Variant:
	if p_loja == null:
		return null
	var o: Variant = null
	match assunto:
		"atender": o = p_loja.caixa
		"fogo": o = p_loja.chapa
		"montar": o = p_loja.bancada
		"estacoes":
			for e in p_loja.estacoes.values():
				if is_instance_valid(e):
					o = e
					break
		"bebida": o = p_loja.maquinas_bebida[0] if not p_loja.maquinas_bebida.is_empty() else null
		"limpeza": o = p_loja.suporte_vassoura
		"estoque", "crescer":
			for c in p_loja.pecas:
				if c is Computador:
					o = c
					break
		"cidade": o = p_loja.moto if p_loja.dia_zero == null else null
	return o if is_instance_valid(o) else null


## Acende a seta no lugar do assunto, mesmo com as dicas desligadas: foi o jogador que pediu.
func guiar(assunto: String) -> void:
	if lugar_de(loja, assunto) == null:
		return
	_guia = assunto
	_abrir("guia", "seta_baixo")


## "Rever as dicas": tudo volta a aparecer como na primeira vez.
func recomecar() -> void:
	_mostradas.clear()
	_pausa = 3.0


func _process(delta: float) -> void:
	_t += delta
	if _saindo:
		return
	var livre := ligadas() and not (is_instance_valid(loja.ajuda) and loja.ajuda.aberta()) and loja.dia_zero == null and Jogo.tutorial_feito and not is_instance_valid(loja.tutorial) and not loja.tem_tela_aberta() and loja.modo_obra == null
	if _guia != "":
		livre = not loja.tem_tela_aberta() and loja.modo_obra == null
	if atual == "":
		_pausa -= delta
		if _pausa <= 0.0 and livre:
			_pausa = 0.5  # confere duas vezes por segundo, não todo quadro
			for d in LISTA:
				var id: String = d[0]
				if not Jogo.dicas_vistas.has(id) and int(_mostradas.get(id, 0)) < VEZES and _quando(id):
					_abrir(id, d[1])
					break
		return
	if _feito(atual):
		_acertou()
		return
	_cartao.visible = livre
	_cartao.position.y = loja.hud.topo_dos_cartoes()  # a missão pode chegar com a dica já aberta
	_resta -= delta
	if _resta <= 0.0 or (_guia == "" and not ligadas()):
		_fechar(25.0)
		return
	var a = _alvo(atual) if _cartao.visible else null
	_seta.visible = a is Vector3
	_borda.alvo = a if a is Vector3 else null
	_aro.visible = a is Vector3
	_realce.visible = a is Control and (a as Control).is_visible_in_tree()
	if a is Vector3:
		_seta.global_position = (a as Vector3) + Vector3.UP * (0.12 * absf(sin(_t * 4.0)))
		_aro.global_position = Vector3(a.x, loja.altura_do_chao(a) + 0.03, a.z)
		_aro.scale = Vector3(1, 0.15, 1) * (1.0 + 0.08 * sin(_t * 4.0))
	elif _realce.visible:
		var r := (a as Control).get_global_rect().grow(6.0 + 4.0 * sin(_t * 5.0))
		_realce.global_position = r.position
		_realce.size = r.size


func _abrir(id: String, icone: String) -> void:
	atual = id
	_resta = DURA
	_mostradas[id] = int(_mostradas.get(id, 0)) + 1
	_marca = {"cestas": _cestas(), "limpas": loja.sujeiras.duplicate(), "sujos": _sujos(), "mao": loja.jogador.segurando, "moto": loja.moto.global_position,
		"equipe": Jogo.funcionarios.size(), "vista": loja.camera_jogo.modo, "encomendas": Jogo.encomendas.size(), "setores": (Mercadoria.estado()["setores"] as Array).size() if Negocio.atual().eh_varejo() else 0, "ajudas": TelaAjuda.abertas, "obras": int(Jogo.contadores.get("obras_feitas", 0))}
	_escrever()
	_icone.texture = Visuais.icone(icone)
	_cartao.modulate.a = 0.0
	_cartao.visible = true
	_cartao.size = Vector2.ZERO
	_cartao.position.y = loja.hud.topo_dos_cartoes()
	var tw := _cartao.create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not Acesso.calma:
		_cartao.position.x = -120.0
	tw.tween_property(_cartao, "position:x", 20.0, 0.35)
	tw.tween_property(_cartao, "modulate:a", 1.0, 0.2)
	Visuais.tocar("pop_ui", -6.0)


## O texto da dica que está na tela (de novo quando o idioma ou o tamanho da letra muda).
func _escrever() -> void:
	if atual == "" or _saindo:
		return
	var id := atual
	var chave := "dica_" + id
	var outra := chave + ("_toque" if Jogo.usar_toque() else "_teclas")
	_texto.text = Dados.t(outra if Dados.textos.has(outra) else chave, {"usar": Dados.t("dica_usar_toque" if Jogo.usar_toque() else "dica_usar_teclas"),
		"alvo": _nome_do_alvo(id)})
	_cartao.size = Vector2.ZERO


## Fez: um "Isso!" e a dica nunca mais aparece.
func _acertou() -> void:
	if _guia == "":
		Jogo.dicas_vistas[atual] = true
	_saindo = true
	_esconder_setas()
	_texto.text = Dados.t("dica_feito")
	_icone.texture = Visuais.icone("certo")
	Visuais.tocar("encaixe_bom", -8.0)
	await get_tree().create_timer(1.1).timeout
	_saindo = false
	_fechar(DESCANSO)


func dispensar() -> void:
	if atual != "" and not _saindo:
		if _guia == "":
			Jogo.dicas_vistas[atual] = true
		_fechar(DESCANSO)


func _esconder_setas() -> void:
	_seta.visible = false
	_aro.visible = false
	_realce.visible = false
	_borda.alvo = null


func _fechar(descanso: float) -> void:
	atual = ""
	_guia = ""
	_pausa = descanso
	_cartao.visible = false
	_esconder_setas()


# --- O que cada dica olha -------------------------------------------------------------------------

func _pedidos() -> Array:
	return loja.tickets.filter(func(t): return is_instance_valid(t)).map(func(c): return c.pedido if c is Cliente else c.get("pedido") if c is Dictionary else c)


func _pedido_com(cond: Callable) -> Pedido:
	for c in loja.esperando:
		if is_instance_valid(c) and c.estado == "esperando" and c.pedido.responsavel in ["", "jogador"] and cond.call(c.pedido):
			return c.pedido
	return null


func _pega(ing: String) -> bool:  # algum pedido leva isso?
	return _pedido_com(func(p: Pedido): return p.esperado(Dados.ramo(Jogo.ramo)).has(ing)) != null


## A estação de fogão de prato que um pedido usa e que o jogador ainda não estreou.
func _estacao_nova() -> EstacaoChef:
	for id in loja.estacoes:
		var e = loja.estacoes[id]
		if is_instance_valid(e) and not Jogo.dicas_vistas.has("usou_" + id) and _pedido_com(func(p: Pedido): return PratosChef.eh_receita(p.receita) and PratosChef.estacao_da_receita(p.receita) == id) != null:
			return e
	return null


func _sujos() -> int:
	return loja.pratos_na_mesa.filter(func(p): return is_instance_valid(p) and p.sujo).size()


func _faltando() -> String:
	for ing in AppEstoque.do_cardapio(loja):
		if int(Jogo.estoque_estacao.get(ing, 0)) + int(Jogo.estoque_reserva.get(ing, 0)) <= 2:
			return ing
	return ""


## Lixo da praia que o jogador já jogou fora, de perto ou de longe.
func _cestas() -> int:
	return int(Jogo.contadores.get("cestas_praia", 0)) + int(Jogo.contadores.get("lixo_na_lixeira", 0))


func _quando(id: String) -> bool:
	var j := loja.jogador
	var aberta := Jogo.fase == "aberta"
	if (id in SO_COZINHA) if Negocio.atual().eh_varejo() else id.begins_with("v_"):
		return false
	match id:
		"v_caixa": return aberta and j.mao_vazia() and _fregues("caixa") != null
		"v_chamou": return aberta and j.mao_vazia() and _fregues("chamando") != null
		"v_buscar": return j.segura("mercadoria") or (loja as LojaVarejo).busca_do_jogador() != null
		"v_repor": return j.mao_vazia() and _movel_vazio() != null
		"v_comprar": return Mercadoria.ocupado() < 25 and (Mercadoria.estado()["pedidos"] as Array).is_empty()
		"v_setor": return Jogo.fase == "fechada" and Mercadoria.dados()["setores"].keys().any(func(s): return Mercadoria.motivo_setor(s) == "")
		"v_estacao": return Jogo.fase == "fechada" and Servicos.feitos_no_ramo() > 0 and Servicos.estacoes_pra_comprar().any(func(p): return Jogo.dinheiro >= float(Dados.peca(p)["preco"]))
		"lixo": return _na_mao_queimado() and is_instance_valid(loja.lixeira)
		"estacao": return j.mao_vazia() and _estacao_nova() != null
		"forno": return is_instance_valid(loja.forno_pizza) and str(j.segurando.get("tipo", "")) in ["pizza"] and str(j.segurando.get("ponto", "cru")) == "cru"
		"fritadeira": return is_instance_valid(loja.fritadeira) and j.mao_vazia() and _pedido_com(func(p: Pedido): return p.fritas) != null and not loja.fritadeira.fritando_algo()
		"fogao": return is_instance_valid(loja.fogao) and j.mao_vazia() and (_pega("frango") or _pega("ovo") or _pega("peixe"))
		"bebida": return j.mao_vazia() and not loja.maquinas_bebida.is_empty() and _pedido_com(func(p: Pedido): return p.bebida != "") != null
		"mesa": return j.segura("lanche") and loja.esperando.any(func(c): return is_instance_valid(c) and c.sentado)
		"louca": return j.mao_vazia() and _sujos() > 0
		"sujeira": return j.mao_vazia() and not loja.sujeiras.is_empty() and loja.esperando.is_empty()
		"lixo_areia": return j.mao_vazia() and not loja.lixo_solto().is_empty() and loja.esperando.is_empty()
		"reposicao": return aberta and _faltando() != "" and loja.entregas.a_caminho.is_empty() and loja.entregas.caixas.is_empty()
		"caixa": return j.mao_vazia() and loja.entregas.caixas.any(func(c): return is_instance_valid(c) and c.linear_velocity.length() < 0.2)
		"delivery": return loja.delivery.ativo() and not loja.delivery.na_cozinha().is_empty()
		"pilotar": return j.moto != null
		"obra": return Jogo.dia >= 2 and Jogo.fase == "fechada" and Jogo.dinheiro >= 250.0 and loja.motivo_obra() == ""
		"melhoria": return Progressao.nivel_rede() >= 2 and _melhoria_a_mao() and loja.esperando.is_empty()
		"cardapio": return Jogo.fase == "fechada" and loja.receitas_possiveis().size() >= 12
		"tema": return Jogo.fase == "fechada" and Jogo.dia >= 3 and not Cardapio.temas_possiveis(loja).is_empty() and Jogo.dinheiro >= Cardapio.custo_tema() * 2.0
		"equipe": return Jogo.dia >= 4 and Jogo.funcionarios.is_empty() and Jogo.dinheiro >= 400.0 and Jogo.fase == "fechada"
		"moto": return Jogo.fase == "fechada" and Jogo.dia >= 2 and j.mao_vazia() and loja.cidade != null and is_instance_valid(loja.moto) and j.global_position.distance_to(loja.moto.global_position) < 14.0
		"charme": return Jogo.dia >= 2 and Jogo.fase == "fechada" and Jogo.dinheiro >= 150.0 and loja.charme_estrelas() < 1.5
		"ajuda": return Jogo.dicas_vistas.size() >= 3
		"camera": return Jogo.dia >= 1 and aberta and int(Jogo.registro.get("atendidos", 0)) >= 2
	return false


## O freguês da loja de prateleira que está esperando o jogador nesse passo.
func _fregues(estado: String) -> ClienteVarejo:
	for c in loja.get_children():
		if c is ClienteVarejo and c.estado == estado and not c.reservado:
			return c
	return null


func _movel_vazio() -> Expositor:
	for o in loja.pecas:
		if o is Expositor and is_instance_valid(o) and o.falta() >= 4:
			return o
	return null


func _na_mao_queimado() -> bool:
	var s: Dictionary = loja.jogador.segurando
	return str(s.get("ponto", "")) == "queimado" or (s.get("pontos_carne", []) as Array).has("queimado")


func _melhoria_a_mao() -> bool:
	for ing in Dados.progressao["ingredientes"]:
		if Jogo.situacao("ingrediente", ing) == "a_venda" and Jogo.estacao_que_falta(ing) == "" and Jogo.preco_progressao("ingrediente", ing) <= Jogo.dinheiro:
			return true
	return false


func _nome_do_alvo(id: String) -> String:
	match id:
		"guia": return Dados.t("ajuda_" + _guia)
		"estacao":
			var e := _estacao_nova()
			return Dados.t("peca_" + str(loja.estacoes.find_key(e))) if e != null else ""
		"reposicao": return Dados.nome_ingrediente(_faltando()) if _faltando() != "" else ""
	return ""


## Onde a seta fica: um ponto do mundo, um botão da tela ou null.
func _alvo(id: String) -> Variant:
	var j := loja.jogador
	match id:
		"guia": return _em_cima(lugar_de(loja, _guia))
		"v_caixa", "v_chamou":
			var f := _fregues("caixa" if id == "v_caixa" else "chamando")
			return f.global_position + Vector3.UP * 2.2 if f != null else null
		"v_buscar":
			for o in loja.pecas:
				if o is EstanteEstoque and not j.segura("mercadoria"):
					return _em_cima(o)
			var quem := _fregues("buscando")
			return quem.global_position + Vector3.UP * 2.2 if quem != null else null
		"v_repor": return _em_cima(_movel_vazio())
		"lixo": return _em_cima(loja.lixeira)
		"estacao": return _em_cima(_estacao_nova())
		"forno": return _em_cima(loja.forno_pizza)
		"fritadeira": return _em_cima(loja.fritadeira)
		"fogao": return _em_cima(loja.fogao)
		"bebida":
			var p := _pedido_com(func(q: Pedido): return q.bebida != "")
			return _em_cima(loja.maquina_do_sabor(p.bebida)) if p != null else null
		"mesa":
			for c in loja.esperando:
				if is_instance_valid(c) and c.sentado:
					return c.global_position + Vector3.UP * 2.2
		"louca":
			for p in loja.pratos_na_mesa:
				if is_instance_valid(p) and p.sujo:
					return p.global_position + Vector3.UP * 0.6
			return _em_cima(loja.pia) if is_instance_valid(loja.pia) else null
		"sujeira":
			if j.mao_vazia() and is_instance_valid(loja.suporte_vassoura):
				return _em_cima(loja.suporte_vassoura)
			return loja.sujeiras[0].global_position + Vector3.UP * 0.7 if not loja.sujeiras.is_empty() and is_instance_valid(loja.sujeiras[0]) else null
		"lixo_areia":
			if j.segura("lixo_praia"):
				return _em_cima((loja as LojaQuiosque).areia.lixeira_perto(j.global_position))
			for l in loja.lixo_solto():
				if is_instance_valid(l):
					return l.global_position + Vector3.UP * 0.7
			return null
		"caixa":
			if j.segura("caixa"):
				return null
			for c in loja.entregas.caixas:
				if is_instance_valid(c):
					return c.global_position + Vector3.UP * 1.1
		"delivery": return loja.delivery.motoboy_livre().alvo.global_position + Vector3.UP * 2.3 if j.segura("lanche") and loja.delivery.motoboy_livre() != null else null
		"moto": return loja.moto.global_position + Vector3.UP * 1.9
		"obra": return loja.hud.botao_obra
		"camera": return loja.hud._bt_camera
		"reposicao", "melhoria", "cardapio", "equipe", "tema", "charme", "v_comprar", "v_setor", "v_estacao":
			for o in loja.pecas:
				if o is Computador:
					return _em_cima(o)
	return null


func _em_cima(o: Variant) -> Variant:
	if o == null or not is_instance_valid(o):
		return null
	return o.global_position + Vector3.UP * (((o as ObjetoLoja).tamanho.y if o is ObjetoLoja else 1.0) + 0.5)


func _feito(id: String) -> bool:
	var j := loja.jogador
	match id:
		"guia":
			var l: Variant = lugar_de(loja, _guia)
			return l == null or Vector2(l.global_position.x - j.global_position.x, l.global_position.z - j.global_position.z).length() < 1.9
		"v_caixa": return _fregues("caixa") == null or loja.tem_tela_aberta()
		"v_chamou": return _fregues("chamando") == null or loja.tem_tela_aberta()
		"v_buscar": return j.mao_vazia() and (loja as LojaVarejo).busca_do_jogador() == null
		"v_repor": return _movel_vazio() == null or j.segura("reposicao")
		"v_comprar": return not (Mercadoria.estado()["pedidos"] as Array).is_empty()
		"v_setor": return (Mercadoria.estado()["setores"] as Array).size() > int(_marca["setores"])
		"charme", "v_estacao": return Jogo.encomendas.size() > int(_marca["encomendas"])
		"ajuda": return int(_marca.get("ajudas", 0)) != TelaAjuda.abertas
		"lixo": return j.mao_vazia()
		"estacao":
			for e_id in loja.estacoes:
				var e = loja.estacoes[e_id]
				if is_instance_valid(e) and not e.preparo.is_empty():
					Jogo.dicas_vistas["usou_" + str(e_id)] = true
					return true
		"forno", "mesa": return j.mao_vazia()
		"fritadeira": return loja.fritadeira == null or loja.fritadeira.fritando_algo()
		"fogao": return loja.fogao == null or not loja.fogao.carnes.is_empty()
		"bebida": return not j.mao_vazia()
		"louca": return _sujos() < int(_marca["sujos"]) or not j.mao_vazia()
		"sujeira": return (_marca["limpas"] as Array).any(func(s): return not is_instance_valid(s))
		"lixo_areia": return _cestas() > int(_marca["cestas"]) or loja.lixo_solto().is_empty() and j.mao_vazia()
		"reposicao": return not loja.entregas.a_caminho.is_empty() or not loja.entregas.caixas.is_empty()
		"caixa": return not j.mao_vazia() or loja.entregas.caixas.is_empty()
		"delivery": return loja.delivery.na_cozinha().is_empty()
		"pilotar": return j.moto == null or loja.moto.global_position.distance_to(_marca["moto"]) > 40.0
		"moto": return j.moto != null
		"obra": return loja.modo_obra != null
		"melhoria": return _marca.has("liberou")
		"cardapio": return not Jogo.cardapio_fora.is_empty()
		"tema": return Jogo.tema_amanha != ""
		"equipe": return Jogo.funcionarios.size() > int(_marca["equipe"])
		"camera": return loja.camera_jogo.modo != str(_marca["vista"])
	return false
