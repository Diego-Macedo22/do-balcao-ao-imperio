class_name TutorialVarejo
extends Tutorial
## Os primeiros passos na loja de prateleira, com quem entende do ramo do lado (MentorLoja). O roteiro é o mesmo esqueleto
## (conhecer, montar, comprar, encher a prateleira, abrir, atender, cobrar, bancada, números), mas o que pedir, onde ir e o que
## dizer vem do ramo: data/primeiros_passos.json e os textos tut_<ramo>_<passo> (sem eles vale tut_<passo>).
## Tudo termina fazendo. Nos passos de comprar, "Arrumar pra mim" põe a sugestão do mentor.

const MONTAR := ["v_ver", "v_moveis", "v_comprar", "v_encher", "v_abrir", "v_atender", "v_vender", "v_bancada", "v_computador", "fim"]
const PRONTA := ["v_ver", "v_abrir", "v_atender", "v_vender", "v_encher", "v_bancada", "v_computador", "fim"]
const ENCHER := 8  # quantas peças o jogador põe na prateleira até valer (o mentor termina o resto)
const LARGO_TOQUE := 530.0
const PERTO := 2.4  # m: chegou perto do que o mentor está mostrando

static var _planos := {}

var mentor: MentorLoja
var _lista: RichTextLabel
var _ajudar: Button
var _nome: Label
var _abriu_bancada := false
var _atendeu := false
var _vistos := {}
var _ensinando_controles := true
var _expostas_antes := -1
var _repos := 0
var _anunciado := ""


func _init() -> void:
	_fim_dura = 14.0  # tem a lista do que vem depois
	passos = MONTAR if abrindo() else PRONTA
	icones = {"v_ver": "camera_primeira", "v_moveis": "grupo_moveis", "v_comprar": "app_fornecedores", "v_encher": "estoque_cheio", "v_abrir": "relogio",
		"v_atender": "bloquinho", "v_vender": "moeda", "v_bancada": "acao_mexer", "v_computador": "interface", "fim": "estrela"}


static func plano(ramo := Jogo.ramo) -> Dictionary:
	if _planos.is_empty():
		_planos = JSON.parse_string(FileAccess.get_file_as_string("res://data/primeiros_passos.json"))
	return _planos.get(ramo, {})


static func abrindo() -> bool:
	return bool(Jogo.extra("preparo").get("abrindo", false))


static func expostas() -> int:
	var n := 0
	for e: Dictionary in Mercadoria.expositores():
		for v: Dictionary in Mercadoria.vagas(e):
			n += Mercadoria.na_vaga(v)
	return n


func _ready() -> void:
	if not plano().is_empty():
		mentor = MentorLoja.new()
		mentor.loja = loja
		mentor.ramo = Jogo.ramo
		loja.add_child(mentor)
		var frente := -loja.jogador.global_basis.z
		mentor.global_position = loja.ponto_livre_perto(loja.jogador.global_position + frente * 1.9)
	super()


func _montar_cartao() -> void:
	super()
	var v := _cartao.get_child(0) as VBoxContainer
	if mentor != null:
		_icone.custom_minimum_size = Vector2(74, 74)
		_nome = Tema.rotulo("", 16, Tema.fraco(0.75))
		var topo := _titulo.get_parent()
		topo.remove_child(_titulo)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		topo.add_child(col)
		col.add_child(_nome)
		col.add_child(_titulo)
		if DisplayServer.get_name() != "headless":
			var foto := Vitrine.new(Vector2i(160, 160))
			add_child(foto)
			foto.foto_pronta.connect(func(_id: String, _tex: Texture2D):
				if _festa <= 0.0:
					_escrever())
			foto.fotografar(["mentor:" + Jogo.ramo])
	_lista = RichTextLabel.new()
	_lista.bbcode_enabled = true
	_lista.fit_content = true
	_lista.scroll_active = false
	_lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lista.custom_minimum_size.x = 360
	_lista.add_theme_font_size_override("normal_font_size", 19)
	_lista.add_theme_color_override("default_color", Tema.TEXTO)
	v.add_child(_lista)
	v.move_child(_lista, _ok.get_index())
	_ajudar = Tema.botao("", func(): arrumar_pra_mim(id_passo()), Vector2(0, 48))
	_ajudar.name = "Ajudar"
	Tema.pintar_botao(_ajudar, Tema.CREME)
	Tema.letra(_ajudar, 18)
	_ajudar.focus_mode = Control.FOCUS_NONE
	v.add_child(_ajudar)
	v.move_child(_ajudar, _agir.get_index() + 1)
	if Jogo.usar_toque():  # mais largo e mais baixo, com a lista e os botões do lado do texto: o direcional fica embaixo dele
		_cartao.custom_minimum_size.x = LARGO_TOQUE
		_cartao.offset_right = _cartao.offset_left + LARGO_TOQUE
		_pular.custom_minimum_size.y = 40.0
		_agir.custom_minimum_size.y = 46.0
		_ajudar.custom_minimum_size.y = 44.0
		_icone.custom_minimum_size = Vector2(56, 56)
		var corpo := HBoxContainer.new()
		corpo.add_theme_constant_override("separation", 14)
		v.add_child(corpo)
		v.move_child(corpo, _texto.get_index())
		for lado: Array in [[_texto, _ok], [_lista, _agir, _ajudar]]:
			var c := VBoxContainer.new()
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			c.add_theme_constant_override("separation", 6)
			corpo.add_child(c)
			for x: Control in lado:
				x.get_parent().remove_child(x)
				c.add_child(x)
				x.custom_minimum_size.x = 0.0
		_texto.add_theme_font_size_override("font_size", 18)
		_lista.add_theme_font_size_override("normal_font_size", 17)
		_ok.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## O texto do ramo, se ele tiver um; senão o de toda loja de prateleira.
func chave(id: String) -> String:
	var do_ramo := "tut_%s_%s" % [Jogo.ramo, id]
	return do_ramo if Dados.textos.has(do_ramo) else "tut_" + id


func _escrever() -> void:
	super()
	if _lista == null:
		return
	var id := id_passo()
	var festa := _festa > 0.0
	if _nome != null:
		_nome.text = Dados.t("mentor_" + Jogo.ramo)
		if not festa and Vitrine.fotos.has("mentor:" + Jogo.ramo):
			_icone.texture = Vitrine.fotos["mentor:" + Jogo.ramo]
	if id == "v_ver" and not festa:
		var agora := _por_ver()
		if _ensinando_controles:
			_texto.text = Dados.t("prof_andar_toque" if Jogo.usar_toque() else "prof_andar")
		elif agora != "":
			_texto.text = Dados.t("tut_ver_" + agora)
	_ajudar.visible = not festa and id in ["v_moveis", "v_comprar"]
	_ajudar.text = Dados.t("tut_v_ajudar")
	_atualizar_lista()


func _atualizar_lista() -> void:
	var linhas: Array = []
	if _festa <= 0.0:
		for x: Array in itens_da_lista(id_passo()):
			var tem := mini(int(x[1]), int(x[2]))
			var ok := tem >= int(x[2])
			linhas.append(("[color=#2E7D4F]✔ %s[/color]" if ok else "○ %s") % str(x[0]) + ("" if ok or int(x[2]) == 1 else "  [b]%d/%d[/b]" % [tem, x[2]]))
	var novo := "\n".join(linhas)
	_lista.visible = novo != ""
	if _lista.text != novo:
		_lista.text = novo
		_cartao.size = Vector2.ZERO


## O que o passo pede, linha por linha: [nome, tem, precisa].
func itens_da_lista(id: String) -> Array:
	var p := plano()
	match id:
		"v_ver":
			return _pontos().map(func(x): return [Dados.t("obj_" + x) if Dados.textos.has("obj_" + x) else Dados.t("peca_" + x), int(_vistos.has(x)), 1])
		"v_moveis":
			return (p.get("moveis", []) as Array).map(func(g): return [Dados.t("tut_movel_" + str(g["nome"])), quantos(g["de"]), int(g["n"])])
		"v_comprar":
			return (p.get("produtos", []) as Array).map(func(s):
				return [Dados.t("setor_" + str(s[0])) if str(s[0]) != "" else Dados.t("tut_produtos"), do_setor(str(s[0])), int(s[1])])
		"v_encher":
			return [[Dados.t("tut_na_prateleira"), _repos, mini(ENCHER, maxi(_repos + (loja as LojaVarejo).falta_expor(), 1))]]
		"fim":
			return Caminho.proximas(3).map(func(m): return [Caminho.texto(m), 0, 1])
	return []


static func quantos(ids: Array) -> int:
	return (Jogo.layout["pecas"] as Array).filter(func(e): return str(e["id"]) in ids).size()


## Quantas peças do setor a loja tem, no estoque ou expostas ("" = de tudo).
static func do_setor(s: String) -> int:
	var n := 0
	for id: String in Mercadoria.produtos():
		if s == "" or str(Mercadoria.produto(id)["setor"]) == s:
			n += Mercadoria.total(id)
	return n


# --- A visita ------------------------------------------------------------------------------------

## Os lugares que o mentor mostra, só os que a loja tem.
func _pontos() -> Array:
	var r := (plano().get("ver", []) as Array).filter(func(id): return _peca(id) != null)
	if r.size() < 3 and _peca("mesa_computador") != null:
		r.append("mesa_computador")
	return r


func _peca(id: String) -> ObjetoLoja:
	for o in loja.pecas:
		if is_instance_valid(o) and o is ObjetoLoja and (o as ObjetoLoja).id_peca == id:
			return o
	return null


func _por_ver() -> String:
	for id: String in _pontos():
		if not _vistos.has(id):
			return id
	return ""


# --- Os passos -----------------------------------------------------------------------------------

func _feito(id: String) -> bool:
	var l := loja as LojaVarejo
	match id:
		"v_ver": return _por_ver() == "" or Jogo.fase != "fechada"
		"v_moveis", "v_comprar": return itens_da_lista(id).all(func(x): return int(x[1]) >= int(x[2])) and loja.modo_obra == null and not loja.tem_tela_aberta()
		"v_encher": return _repos >= ENCHER or (l.falta_expor() == 0 and (_repos > 0 or not l.jogador.segura("reposicao")))
		"v_abrir": return Jogo.fase != "fechada"
		"v_atender": return _atendeu or int(Jogo.registro.get("atendidos", 0)) > 0
		"v_vender": return int(Jogo.registro.get("atendidos", 0)) > 0
		"v_bancada": return _abriu_bancada or l.bancada_servico() == null
		"v_computador": return _abriu_computador
	return super(id)


func _process(delta: float) -> void:
	var l := loja as LojaVarejo
	var id := id_passo()
	if loja._tela_aberta is TelaOficina:
		_abriu_bancada = true
	if id in ["v_moveis", "v_comprar"]:
		_abriu_computador = false  # passear no computador nesta hora não conta pro passo dele
	if id == "v_ver" and _festa <= 0.0:
		if _t == 0.0:  # o ramo posiciona o jogador depois de montar o cartão
			_inicio = l.jogador.global_position
		if _ensinando_controles and l.jogador.global_position.distance_to(_inicio) >= 0.8:
			_ensinando_controles = false
			_escrever()
		var agora := _por_ver()
		var o := _peca(agora)
		if o != null and Vector2(o.global_position.x - l.jogador.global_position.x, o.global_position.z - l.jogador.global_position.z).length() < PERTO + maxf(o.tamanho.x, o.tamanho.z) / 2.0:
			_parado_aqui += delta
			if _parado_aqui > 1.6 or _t < 0.2:  # dá tempo de ler o que é antes de marcar
				_parado_aqui = 0.0
				_vistos[agora] = true
				Visuais.tocar("pop_ui", -3.0)
				if _por_ver() != "":
					_escrever()
	if id == "v_encher":
		var agora_n := expostas()
		if _expostas_antes >= 0 and agora_n > _expostas_antes:
			_repos += agora_n - _expostas_antes
		_expostas_antes = agora_n
	if id in ["v_atender", "v_vender"]:
		# ninguém na loja: não faz o iniciante esperar
		_vazia = _vazia + delta if l.clientes.is_empty() and Jogo.fase == "aberta" else 0.0
		if _vazia > 3.0:
			_vazia = 0.0
			l._novo_cliente()
		if l._tela_aberta is TelaAtendimentoVarejo:
			_atendendo = l._tela_aberta.get("cliente")
		elif _atendendo != null:
			_atendeu = _atendeu or not is_instance_valid(_atendendo) or _atendendo.estado != "chamando"
			_atendendo = null
		for c in l.clientes:  # o primeiro freguês sempre quer ajuda, e a boa ajuda convence
			if is_instance_valid(c) and c is ClienteVarejo and not c is ClienteServico:
				var cv := c as ClienteVarejo
				if id == "v_atender" and cv.estado in ["entrando", "olhando"] and l.chamando() == null:
					cv.f["ajuda"] = true
				cv.ajuda = maxf(cv.ajuda, 0.9)
				cv.decidido = true  # a primeira venda não depende de sorte
	if _festa <= 0.0 and Engine.get_process_frames() % 20 == 0:
		_atualizar_lista()
	super(delta)
	# o cartão com lista e botões cresce: sobe o que precisar pra caber inteiro na tela
	var topo := loja.hud.topo_dos_cartoes()
	_cartao.position.y = maxf(minf(topo, loja.hud.size.y - _cartao.size.y - 44.0), loja.hud.pe_do_quadro() + 8.0)
	if mentor != null and is_instance_valid(mentor):
		var alvo: Variant = _alvo(id_passo())
		if alvo != null:
			mentor.mostrar(alvo)


var _parado_aqui := 0.0
var _vazia := 0.0
var _atendendo: ClienteVarejo = null


## Cliente com conserto na mão só depois que a bancada foi apresentada.
func segura_servico() -> bool:
	return passos.has("v_bancada") and passo < passos.find("v_bancada")


func _alvo(id: String) -> Variant:
	var l := loja as LojaVarejo
	match id:
		"v_ver": return _em_cima(_peca(_por_ver()), 0.45)
		"v_abrir": return _em_cima(loja.porta, 0.6)
		"v_encher":
			if not l.jogador.segura("reposicao"):
				var e := l.estante_perto(l.jogador.global_position)
				return _em_cima(e, 0.4) if e != null and l.jogador.mao_vazia() else null
			var melhor: Expositor = null
			for m: Expositor in l.moveis_de_expor():
				if melhor == null or m.falta() > melhor.falta():
					melhor = m
			return _em_cima(melhor, 0.4)
		"v_atender", "v_vender":
			var c := l.chamando(l.jogador.global_position)
			if c != null:
				return c.global_position + Vector3.UP * 2.6
			var b := l.busca_do_jogador()
			if b != null:
				if l.jogador.segura("mercadoria"):
					return b.global_position + Vector3.UP * 2.6
				return _em_cima(l.estante_perto(l.jogador.global_position), 0.4)
			for x in l.clientes:  # pegou sozinho e já foi pro caixa: cobrar também é atender
				if is_instance_valid(x) and x.estado == "caixa":
					return _em_cima(loja.caixa, 0.6)
			return _em_cima(loja.caixa, 0.6) if id == "v_vender" else null
		"v_bancada": return _em_cima(l.bancada_servico(), 0.3)
		"v_computador": return super("computador")
	return super(id)


func atalho(id: String) -> void:
	match id:
		"v_moveis":
			if loja.abrir_obra():
				loja.modo_obra._catalogo("varejo")
		"v_comprar":
			loja.abrir_computador("fornecedores")


# --- "Arrumar pra mim" ---------------------------------------------------------------------------

func arrumar_pra_mim(id: String) -> void:
	var n := por_kit() if id == "v_moveis" else comprar_sugestao()
	if n <= 0:
		Eventos.avisar(Dados.t("tut_v_ajudar_nada"), "ruim")
	else:
		Visuais.tocar("repor", -2.0)
	_escrever()


## Os móveis da sugestão que ainda faltam, no lugar em que ficam na loja pronta. Paga o preço de cada um; o que não cabe
## (o jogador já pôs outra coisa ali) ou não dá pra pagar fica pra ele. Devolve quantos entraram.
func por_kit() -> int:
	var c := loja.construcao
	if c == null or c.carregando() or not loja.jogador.mao_vazia():
		return 0
	var tem := {}
	for e: Dictionary in Jogo.layout["pecas"]:
		tem[str(e["id"])] = int(tem.get(str(e["id"]), 0)) + 1
	var modelos := {}
	for e: Dictionary in Dados.layout_inicial(Jogo.ramo)["pecas"]:
		modelos[str(e["id"])] = (modelos.get(str(e["id"]), []) as Array) + [e]
	modelos.merge({"parede_calcados": [{"pos": [-3.35, 0, -1.5], "giro": 0}]})
	var postos := 0
	for id: String in plano().get("kit", []):
		if int(tem.get(id, 0)) > 0:
			tem[id] = int(tem[id]) - 1
			continue
		if not Jogo.movel_liberado(id) or Jogo.dinheiro < float(Dados.peca(id).get("preco", 0)) + _reserva():
			continue
		for e: Dictionary in modelos.get(id, []):
			var p: Array = e["pos"]
			if (Jogo.layout["pecas"] as Array).any(func(x): return str(x["id"]) == id and Vector2(float(x["pos"][0]) - float(p[0]), float(x["pos"][2]) - float(p[2])).length() < 0.4):
				continue
			var t: Array = Dados.peca(id)["tamanho"]
			c.id = id
			c.objeto = null
			c.tamanho = Vector3(t[0], t[1], t[2])
			c.sem_jogador = true
			var m := c.validar(Transform3D(Basis(Vector3.UP, deg_to_rad(float(e["giro"]) if e.get("giro") != null else 0.0)), Vector3(p[0], p[1], p[2])))
			var na_parede := m == "motivo_ocupado" and c.culpado != null and Paredes.eh(c.culpado)  # encostado nela, como na loja pronta
			c.id = ""
			c.sem_jogador = false
			if (m == "" or na_parede) and Jogo.gastar(float(Dados.peca(id).get("preco", 0)), "compras"):
				var novo := {"id": id, "pos": [p[0], p[1], p[2]], "giro": float(e["giro"]) if e.get("giro") != null else 0.0}
				(Jogo.layout["pecas"] as Array).append(novo)
				var obj := loja.colocar_peca(novo)
				Efeitos.poeira(loja, Vector3(p[0], p[1], p[2]))
				if obj != null and obj.visual != null and not Acesso.calma:
					Efeitos.pulinho(obj.visual, 0.1)
				postos += 1
				break
	if postos > 0:
		loja.layout_mudou()
		loja.jogador.global_position = loja.ponto_livre_perto(loja.jogador.global_position) + Vector3(0, 0.05, 0)
	return postos


## O que tem que sobrar pra primeira leva de produtos.
func _reserva() -> float:
	return 900.0


## A primeira leva pronta: um pouco de cada setor que o passo pede, e o que mais der com pouco mais da metade do dinheiro.
func comprar_sugestao() -> int:
	var antes := do_setor("")
	for s: Array in plano().get("produtos", []):
		var ids := Mercadoria.produtos().filter(func(id): return str(s[0]) == "" or str(Mercadoria.produto(id)["setor"]) == str(s[0]))
		ids.sort_custom(func(a, b): return Mercadoria.custo(a) < Mercadoria.custo(b))
		for id: String in ids:
			if do_setor(str(s[0])) >= int(s[1]):
				break
			_pedir({id: maxi(Mercadoria.lote(id), mini(int(s[1]), maxi(Mercadoria.tamanhos(id).size(), 3)))})
	var geral := Fornecedores.sugestao(3.0, Jogo.dinheiro * 0.5, 0.75)
	for f: String in geral:
		Fornecedores.pedir(f, geral[f])
	return do_setor("") - antes


func _pedir(quer: Dictionary) -> void:
	for id: String in quer:
		var forn := Fornecedores.melhor_fornecedor(id, true)
		if forn == "":
			continue
		var n := ceili(float(quer[id]) / Mercadoria.lote(id)) * Mercadoria.lote(id)
		var itens := {}
		for k: String in Fornecedores.grade_de_compra(id, n):
			itens[k] = int(itens.get(k, 0)) + 1
		Fornecedores.pedir(forn, itens)


func _comemorar() -> void:
	var feito := str(passos[passo - 1])
	if abrindo() and passos.find("v_encher") >= 0 and passo > passos.find("v_encher"):
		Jogo.extra("preparo")["abrindo"] = false  # daqui pra frente o fornecedor tem prazo
	if feito == "v_encher":
		Mercadoria.repor_tudo()  # o mentor termina de encher e guarda o carrinho: a mão fica livre pro primeiro cliente
		if loja.jogador.segura("reposicao"):
			loja.jogador.esvaziar_mao()
	if mentor != null and is_instance_valid(mentor):
		mentor.comemorar()
	super()


func pular_tutorial() -> void:
	if abrindo():
		Jogo.extra("preparo").erase("abrindo")
		Mercadoria.organizar()
		Mercadoria.repor_tudo()
	super()


func _concluir() -> void:
	if mentor != null and is_instance_valid(mentor):
		mentor.ir_embora()
	Caminho.comecar()
	super()
