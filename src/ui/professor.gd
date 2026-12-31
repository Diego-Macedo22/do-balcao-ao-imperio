class_name Professor
extends Tutorial
## O professor da cozinha: a família vem como cliente e ensina, uma coisa de cada vez. Cada passo tem uma frase curta, a
## animação do gesto com o controle certo (DemoPasso), o objeto aceso (RealceObjeto) e termina quando o jogador FAZ; não tem
## botão de continuar. O passo sai do estado da cozinha (GuiaPedido), então dá pra errar, fazer fora de ordem e refazer.
##
## Primeiro dia: conhecer a cozinha → mãe (o lanche) → vó (a mesa e a louça) → tio (quase sozinho, e a limpeza). Dali em
## diante cada visita é um Professor de um capítulo só (Loja.comecar_aula). Quem vem e quando: data/familia.json, Escola.
## Textos: prof_<passo>_t (título) e prof_<passo>[_toque] em data/textos/familia_<idioma>.json.
##
## Enquanto ele está na loja: o relógio espera (ate_que_horas), só entra quem ele chama, a comida não queima (Escola.segura_fogo).

const FIM := 6.0  # s
const LARGO_TOQUE := 500.0
const TRAVOU := 13.0  # s parado num passo até o professor voltar a ajudar quem está tentando sozinho
## passo -> [gesto, de, para] do DemoPasso ("@" = o desenho do ingrediente do passo, "&" = a cara da visita)
const DEMOS := {"estacao": ["ir", "", "chapeu_chef"], "conhecer_bar": ["ir", "", "chapeu_chef"], "conhecer_fogareiro": ["ir", "", "chapeu_chef"], "andar": ["andar"], "conhecer_bancada": ["ir", "", "hamburguer"], "conhecer_chapa": ["ir", "", "acao_chapa"], "conhecer_balcao": ["ir", "", "bloquinho"],
	"abrir": ["usar", "obra_porta"], "vem": ["ir", "", "&"], "anotar": ["usar", "bloquinho"], "pao": ["levar", "pao", "acao_cortar"], "por": ["levar", "@", "hamburguer"],
	"cortar": ["usar", "acao_cortar"], "chapa": ["levar", "carne_cru", "acao_chapa"], "esperar": ["esperar", "carne_cru", "acao_virar"], "esperar_2": ["esperar", "carne_cru", "carne_ponto"],
	"virar": ["virar", "carne_ponto"], "tirar": ["usar", "carne_ponto"], "tirar_queimada": ["usar", "carne_queimado"], "lixo": ["levar", "carne_queimado", "acao_lixo"],
	"levar_carne": ["levar", "carne_ponto", "hamburguer"], "embrulhar": ["usar", "acao_servir"], "sobra": ["usar", "acao_lixo"], "entregar": ["levar", "hamburguer", "&"],
	"batata": ["levar", "batata", "acao_cortar"], "pegar_palitos": ["usar", "batata"], "fritar": ["levar", "batata", "acao_fritar"], "esperar_fritas": ["esperar", "batata", "fritas"],
	"tirar_fritas": ["usar", "fritas"], "levar_fritas": ["levar", "fritas", "hamburguer"], "dinheiro": ["usar", "moeda"], "guardar": ["levar", "moeda", "lab_dinheiro"],
	"louca": ["usar", "prato_raso"], "pia": ["levar", "prato_raso", "conquista_louca_brilhando"], "lavar": ["usar", "conquista_louca_brilhando"], "vassoura": ["usar", "vassoura"], "varrer": ["varrer", "vassoura"],
	"guardar_vassoura": ["usar", "vassoura"]}
const SEM_FESTA := ["", "vem", "esperar", "esperar_2", "esperar_fritas", "comendo", "conversa"]  # terminam sozinhos: não têm o que comemorar

var visitas: Array = []  # as visitas deste Professor, em ordem (vazio = o primeiro dia)
var revisao := false  # o primeiro dia já foi: é visita (nova ou repetida)
var cliente: Cliente = null
var _visita := -1  # -1 = conhecendo a cozinha
var _chamou := false
var _entregue := false
var _sujou := false
var _conheceu := {}
var _id := ""
var _passo_agora: Dictionary = {}
var _parado := 0.0  # s neste passo
var _respiro := 0.0  # s de conversa entre uma visita e outra
var _demo: DemoPasso
var _capitulo: Label
var _realce: RealceObjeto
var _mao: MaoGuia


func _ready() -> void:
	if visitas.is_empty():
		visitas = Escola.do_primeiro_dia()
	if revisao or Escola.estado().get("boas_vindas", false):
		_visita = 0
	passos = ([] if revisao else ["cozinha"]) + visitas + ["fim"]
	passo = 0 if revisao or _visita < 0 else 1
	icones = {}
	super()
	_realce = RealceObjeto.new()
	loja.add_child(_realce)
	_mao = MaoGuia.new()
	loja.ui.add_child(_mao)
	_atualizar(0.0)


func _montar_cartao() -> void:
	super()
	if Jogo.usar_toque():  # mais largo e mais baixo: o direcional fica embaixo dele
		_cartao.custom_minimum_size.x = LARGO_TOQUE
		_cartao.offset_right = _cartao.offset_left + LARGO_TOQUE
		_pular.custom_minimum_size.y = 44.0
	_capitulo = Tema.rotulo("", 16, Tema.fraco(0.8))
	var topo := _titulo.get_parent()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(v)
	v.add_child(_capitulo)
	_titulo.reparent(v)
	_icone.custom_minimum_size = Vector2(68, 68)
	_demo = DemoPasso.new()
	if Jogo.usar_toque():
		_demo.custom_minimum_size.y = 68.0
	var corpo := _texto.get_parent()
	corpo.add_child(_demo)
	corpo.move_child(_demo, _texto.get_index() + 1)
	if Jogo.usar_toque():  # do lado do retrato: duas linhas de texto não aumentam o cartão
		_texto.custom_minimum_size.x = 380.0
		_texto.reparent(v)
	_ok.visible = false


# --- O passo de agora ---------------------------------------------------------------------------------

func id_passo() -> String:
	return _id


## A visita que está na loja ("" = nenhuma).
func quem() -> String:
	return str(visitas[_visita]) if _visita >= 0 and _visita < visitas.size() else ""


func rosto() -> Texture2D:
	return Escola.retrato(quem()) if quem() != "" else Visuais.icone("hamburguer")


## Até que fração do dia o relógio pode andar agora: no primeiro dia cada capítulo leva até uma hora; nas visitas ele espera.
func ate_que_horas() -> float:
	if revisao:
		return 0.0
	return float(Escola.visita(quem()).get("hora", 0.5)) if quem() != "" else 0.03


func _calcular() -> Dictionary:
	if _visita < 0:
		return _da_cozinha()
	if _visita >= visitas.size():
		return {"id": "fim"}
	if Jogo.fase == "fechada":
		return {"id": "abrir", "alvo": loja.porta}
	if not _chamou:
		if Jogo.fase != "aberta":
			return {"id": ""}  # fechou no meio da aula: continua amanhã
		if _respiro > 0.0:
			return {"id": "conversa"}
		_chamou = true
		cliente = loja.chamar_visita(quem())
	if not _entregue:
		if not is_instance_valid(cliente) or cliente.estado in ["comendo", "saindo"]:
			_entregue = true
		elif cliente.pedido.responsavel == "":
			if not loja.jogador.mao_vazia() and not loja.jogador.segura("bloquinho"):
				return GuiaPedido.mao_cheia(loja)
			return {"id": "anotar", "alvo": cliente} if cliente.chegou() and cliente.estado == "balcao" else {"id": "vem", "alvo": null}
		else:
			return GuiaPedido.passo(loja, cliente.pedido, cliente)
	return _depois_de_servir()


func _da_cozinha() -> Dictionary:
	if not _conheceu.has("andar"):
		if loja.jogador.global_position.distance_to(_inicio) < 0.8:
			return {"id": "andar"}
		_conheceu["andar"] = true
	for par in [["bancada", loja.bancada], ["chapa", loja.chapa], ["fogareiro", loja.estacoes.get("fogareiro_praia")], ["bar", loja.estacoes.get("bar_praia")], ["balcao", loja.balcao]]:
		var o: Node3D = par[1]
		if _conheceu.has(par[0]) or o == null or not is_instance_valid(o):
			continue
		if _perto(o) and _parado > 1.9 and _id == "conhecer_" + par[0]:
			_conheceu[par[0]] = true
			continue
		return {"id": "conhecer_" + par[0], "alvo": o}
	if Jogo.fase == "fechada":
		return {"id": "abrir", "alvo": loja.porta}
	Escola.estado()["boas_vindas"] = true
	_virar_pagina()
	return _calcular()


func _perto(o: Node3D) -> bool:
	var d := (o.global_position - loja.jogador.global_position) * Vector3(1, 0, 1)
	var meia := maxf((o as ObjetoLoja).tamanho.x, (o as ObjetoLoja).tamanho.z) / 2.0 if o is ObjetoLoja else 0.4
	return d.length() < meia + 1.15


## Comeu, pagou e foi embora: o que ele deixou pra trás também se aprende.
func _depois_de_servir() -> Dictionary:
	var j := loja.jogador
	var v := Escola.visita(quem())
	if j.segura("dinheiro"):
		return {"id": "guardar", "alvo": loja.caixa}
	if is_instance_valid(cliente) and cliente.estado == "comendo":
		return {"id": "comendo", "alvo": null}
	for d in loja.dinheiros:
		if is_instance_valid(d):  # de mão cheia, primeiro guarda o que tem nela
			return {"id": "dinheiro", "alvo": d} if j.mao_vazia() else GuiaPedido.mao_cheia(loja)
	if str(v.get("licao", "")) in ["mesa", "fritas"] and is_instance_valid(loja.pia):
		if j.segura("louca"):
			return {"id": "pia", "alvo": loja.pia}
		for p in loja.pratos_na_mesa:
			if is_instance_valid(p) and p.sujo:
				return {"id": "louca", "alvo": p} if j.mao_vazia() else GuiaPedido.mao_cheia(loja)
		if loja.pia.suja > 0:
			return {"id": "lavar", "alvo": loja.pia}
	if bool(v.get("migalhas", false)) and is_instance_valid(loja.suporte_vassoura):
		if not _sujou:
			_sujou = true
			if loja.sujeiras.is_empty():
				loja.derrubar_migalhas()
		var chao := loja.sujeiras.filter(func(s): return is_instance_valid(s) and not s.eh_mancha())
		if not chao.is_empty():
			if j.segura("vassoura"):
				return {"id": "varrer", "alvo": chao[0]}
			return {"id": "vassoura", "alvo": _gancho("vassoura")} if j.mao_vazia() else GuiaPedido.mao_cheia(loja)
		if j.segura("vassoura"):
			return {"id": "guardar_vassoura", "alvo": loja.suporte_vassoura}
	_acabou_a_visita()
	return _calcular()


func _gancho(id: String) -> Node3D:
	var g = loja.suporte_vassoura._ganchos.get(id)
	return g if is_instance_valid(g) else loja.suporte_vassoura


func _acabou_a_visita() -> void:
	Escola.concluir(quem())
	Visuais.tocar("brilho", -6.0)
	_virar_pagina()


func _virar_pagina() -> void:
	_visita += 1
	passo = mini(passo + 1, passos.size() - 1)
	cliente = null
	_chamou = false
	_entregue = false
	_sujou = false
	_respiro = 3.0 if _visita > 0 and _visita < visitas.size() else 0.0


# --- O cartão ---------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	_atualizar(delta)


func _atualizar(delta: float) -> void:
	_parado += delta
	_respiro = maxf(_respiro - delta, 0.0)
	_passo_agora = _calcular()
	if is_queued_for_deletion():
		return
	var id := str(_passo_agora.get("id", ""))
	if id != _id:
		var antes := _id
		_id = id
		_parado = 0.0
		if not antes in SEM_FESTA and loja._tela_aberta == null:
			_festa = 0.55
			Visuais.tocar("encaixe_bom", -8.0)
		else:
			_festa = 0.0
		if id == "fim":
			_fim_t = 0.0
			Visuais.tocar("nivel_subiu", -6.0)
			Efeitos.confete_tela(loja.hud)
		_mostrar_passo()
	if _festa > 0.0:
		_festa -= delta
		if _festa <= 0.0:
			_mostrar_passo()
	if id == "fim":
		_fim_t += delta
		if _fim_t > FIM:
			_concluir()
			return
	if _tentando() and _parado >= TRAVOU and _parado - delta < TRAVOU:
		_mostrar_passo()  # travou: a ajuda volta
	_demo.frac = float(_passo_agora.get("frac", 0.0))
	var livre := loja._tela_aberta == null and loja.modo_obra == null and id != ""
	_cartao.visible = livre
	_cartao.position.y = loja.hud.topo_dos_cartoes()
	var justo := _cartao.get_combined_minimum_size()  # o texto que quebra linha só sabe a altura depois de desenhado
	if _cartao.size.y > justo.y + 1.0:
		_cartao.size.y = justo.y
	var alvo = _passo_agora.get("alvo") if livre and not (_tentando() and _parado < TRAVOU) else null
	var onde = _alvo(id) if alvo != null else null
	_seta.visible = onde is Vector3
	_borda.alvo = onde if onde is Vector3 else null
	_realce.alvo = alvo if alvo is Node3D and not alvo is Cliente else null
	if onde is Vector3:
		_seta.global_position = onde + Vector3.UP * (0.12 * absf(sin(_t * 4.0)))
	_mostrar_mao(alvo, livre, delta)


## No celular, a mão mostra o dedo: no joystick, quando é pra andar, e no botão grande quando o objeto do passo está na mira.
func _mostrar_mao(alvo: Variant, livre: bool, delta: float) -> void:
	if not Jogo.usar_toque() or not livre or _festa > 0.0:
		_mao.esconder()
		return
	if _id == "andar":
		var p: Vector2 = loja.hud._toque.centro_joy()
		_mao.mostrar([p, p + Vector2(0, -80)], null, false, delta)
		return
	var j := loja.jogador
	if alvo is Node3D and j.alvo != null and j.acao_atual != "" and not j.acao_atual.begins_with("!") and (j.alvo == alvo or (alvo as Node).is_ancestor_of(j.alvo)):
		_mao.mostrar([loja.hud._toque._centro_acao()], null, false, delta)
	else:
		_mao.esconder()


## O tio pede pra tentar sozinho: só o objetivo na tela, até o jogador travar.
func _tentando() -> bool:
	return bool(Escola.visita(quem()).get("sozinho", false)) and not _entregue and cliente != null and is_instance_valid(cliente) and cliente.pedido.responsavel != ""


func _mostrar_passo() -> void:
	_escrever()
	if not Acesso.calma and _festa <= 0.0:
		_cartao.pivot_offset = _cartao.size / 2.0
		_cartao.scale = Vector2(0.94, 0.94)
		_cartao.create_tween().tween_property(_cartao, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)


func _mostrar() -> void:  # a base chama uma vez, ao nascer
	pass


func _escrever() -> void:
	if _demo == null or _id == "":
		return
	_pular.text = Dados.t("prof_pular" if not revisao else "prof_pular_visita")
	_pular.visible = _id != "fim"
	_agir.visible = false
	_ok.visible = false
	for i in _bolinhas.get_child_count():
		(_bolinhas.get_child(i) as _Bolinha).definir(1 if i < passo else (0 if i > passo else 2))
	var q := quem()
	_capitulo.text = Dados.t("prof_cap_cozinha") if q == "" else Dados.t("prof_cap_visita", {"nome": Escola.nome(q)})
	_capitulo.visible = _id != "fim"
	_icone.texture = rosto()
	var dados := {"nome": Escola.nome(q) if q != "" else "", "ing": "", "prato": Dados.nome_receita(cliente.pedido.receita) if is_instance_valid(cliente) else ""}
	if str(_passo_agora.get("ing", "")) != "":
		dados["ing"] = Dados.nome_ingrediente(str(_passo_agora["ing"])).to_lower()
	if _festa > 0.0:
		_titulo.text = Dados.t("dica_feito")
		_icone.texture = Visuais.icone("certo")
		return
	if _tentando() and _parado < TRAVOU:
		_titulo.text = Dados.t("prof_sozinho_t")
		_texto.text = Dados.t("prof_sozinho", dados)
		_demo.mostrar("usar", Visuais.icone("prato_" + cliente.pedido.receita))
	else:
		var chave := GuiaPedido.chave(_passo_agora)
		if _id == "fim" and revisao:
			chave = "prof_fim_visita"
		elif _id in ["conversa", "comendo"] and Dados.textos.has("%s_%s" % [chave, q]):
			chave += "_" + q
		elif _id == "anotar" and _visita == 0 and not revisao:
			chave = "prof_anotar_primeiro"
		if Escola.na_praia() and Dados.textos.has(chave + "_praia"):
			chave += "_praia"
		_titulo.text = Dados.t(chave + "_t", dados)
		_texto.text = Dados.t(chave + "_toque" if Jogo.usar_toque() and Dados.textos.has(chave + "_toque") else chave, dados)
		var d: Array = DEMOS.get(_id, [])
		_demo.mostrar(str(d[0]) if not d.is_empty() else "", _desenho(d, 1), _desenho(d, 2))
	_cartao.offset_top = loja.hud.topo_dos_cartoes()
	_cartao.size = Vector2.ZERO


func _desenho(d: Array, k: int) -> Texture2D:
	if d.size() <= k or str(d[k]) == "":
		return null
	match str(d[k]):
		"&": return Escola.retrato(quem()) if quem() != "" else null
		"@": return Visuais.icone(str(_passo_agora.get("ing", "pao")))
	return Visuais.icone(str(d[k]))


func _alvo(_id_passo: String) -> Variant:
	var a = _passo_agora.get("alvo")
	if not a is Node3D or not is_instance_valid(a):
		return null
	if a is Cliente:
		return a.global_position + Vector3.UP * 3.25
	if a is ObjetoLoja:
		return _em_cima(a, 0.55)
	return a.global_position + Vector3.UP * 0.7


# --- Sair ---------------------------------------------------------------------------------------------------

## "Já sei": as visitas que faltavam contam como dadas; quem já está na loja vira um cliente comum, sem pressa.
func pular_tutorial() -> void:
	for id in visitas:
		if not Escola.feita(id):
			Escola.concluir(id)
	Escola.estado()["boas_vindas"] = true
	_concluir()


func _concluir() -> void:
	if is_instance_valid(_realce):
		_realce.queue_free()
	if is_instance_valid(_mao):
		_mao.queue_free()
	loja._proximo_cliente = maxf(loja._proximo_cliente, 6.0)
	super()
