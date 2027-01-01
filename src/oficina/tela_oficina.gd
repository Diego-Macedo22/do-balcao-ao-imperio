class_name TelaOficina
extends TelaBase
## A tela da bancada de serviço: escolhe a encomenda (ou atende quem está esperando), joga os passos no PalcoMini e recebe.
## Usado: examina, testa e negocia o preço.

var bancada: BancadaServico
var cliente: ClienteServico
var trabalho: Dictionary = {}
var palco: PalcoMini
var cabelo: PalcoCabelo  # o passo "cabelo" tem palco próprio: o freguês na cadeira
var unhas: PalcoUnhas  # e o passo "unhas" também: a mão (ou os pés) em cima da mesa
var estilo: PalcoEstilo  # os passos "cosplay" e "moda": o provador
var _ui: Dictionary = {}
var _camera: Camera3D
var _barra: HFlowContainer
var _n_op := -1
var _neg: PechinchaUsado
var _oferta := 0.0
var _conversa: Array = []  # a pechincha até aqui: ["ele"|"eu", fala]
var _pista := ""  # o que o jeito dele entrega
var _usado: Dictionary = {}  # restaurando este


func montar() -> void:
	_fundo.color = Color(0, 0, 0, 0.0)
	conteudo.custom_minimum_size.x = 760
	var lado := VBoxContainer.new()
	add_child(lado)
	_ui = {"lado": lado}
	_barra = HFlowContainer.new()
	_barra.name = "Opcoes"
	_barra.alignment = FlowContainer.ALIGNMENT_CENTER
	_barra.add_theme_constant_override("h_separation", 12)
	_barra.add_theme_constant_override("v_separation", 10)
	_barra.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_barra.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_barra.offset_left = 40
	_barra.offset_right = -40
	_barra.offset_bottom = -18
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_barra)


func _ready() -> void:
	super._ready()
	_camera = PalcoMini.de_verdade(get_viewport().get_camera_3d())
	if not trabalho.is_empty():
		_jogar()
	elif cliente != null:
		_recado_do_cliente()
	else:
		_lista()


# --- Escolher -------------------------------------------------------------------------------------

func _painel(sim: bool) -> void:
	_centro.visible = sim
	_encaixar.call_deferred()


func _estrelas(n: int) -> String:
	return "★".repeat(n) + "☆".repeat(4 - n)


func _lista() -> void:
	_painel(true)
	limpar_conteudo()
	var minha := bancada.estacao()
	titulo.text = Dados.t("of_titulo") if minha == "bancada_servico" else Dados.t("obj_" + minha)
	var rol := AppKit.rolagem(conteudo)
	(rol.get_parent() as Control).custom_minimum_size = Vector2(760, 460)
	var enc := Servicos.encomendas().filter(func(e): return Servicos.estacao_de(e["id"]) == minha)
	if minha == VitrineTema.ESTACAO:
		var v := VitrineTema.atual()
		AppKit.cartao(rol, Color("#FFF1C9")).add_child(AppKit.paragrafo(Dados.t("vit_vazia") if v.is_empty() else Dados.t("vit_em_cartaz",
			{"setor": Dados.t("setor_" + str(v["setor"])), "n": VitrineTema.faltam(), "p": roundi((VitrineTema.puxa(str(v["setor"])) - 1.0) * 100.0)}), 20, Tema.DESTAQUE))
		enc = [{"id": VitrineTema.SERVICO, "feito": not v.is_empty() and not Jogo.demo}]
	if minha == Higiene.ESTACAO:
		AppKit.cartao(rol, Color("#FFF1C9")).add_child(AppKit.paragrafo(Dados.t("hig_estoque", {"n": Higiene.limpos(), "u": Higiene.usados()}), 20, Tema.DESTAQUE))
		enc = [{"id": Higiene.SERVICO, "feito": Higiene.usados() == 0 and not Jogo.demo}]
	_agenda(rol)
	if minha == Encontro.ESTACAO and Encontro.tem_arena():
		TelaEncontro.cartao(rol, loja)
	if minha == "est_joias":
		Joias.caderno(rol)
	var dia := EventosRamo.hoje()
	if not dia.is_empty() and str(dia["estacao"]) == minha:
		AppKit.cartao(rol, Color("#FFF1C9")).add_child(AppKit.paragrafo("🎉 " + Dados.t("of_evento_paga", {"nome": Dados.t("ev_" + str(dia["id"])), "p": roundi((float(dia["mult"]) - 1.0) * 100.0)}), 20, Tema.DESTAQUE))
	if minha == Higiene.ESTACAO and enc[0]["feito"]:
		rol.add_child(AppKit.paragrafo(Dados.t("hig_nada"), 20))
	elif minha != VitrineTema.ESTACAO and enc.all(func(e): return e["feito"]):
		rol.add_child(AppKit.paragrafo(Dados.t("of_sem_encomenda"), 20))
	if enc.is_empty() and minha != "bancada_servico":  # o que esta estação faz, e o que ainda falta praticar
		for id: String in Servicos.da_estacao(minha):
			var ficha := AppKit.cartao(rol)
			var fh := AppKit.linha(ficha, 12)
			fh.add_child(_foto(id, 64.0))
			var fv := AppKit.coluna(fh, 2)
			var livre := Servicos.liberado(id)
			fv.add_child(AppKit.rot(Servicos.nome(id), 20, Tema.DESTAQUE if livre else Tema.fraco(0.5)))
			fv.add_child(AppKit.paragrafo(Dados.t("sv_%s_desc" % id) if livre else Dados.t("of_falta_pratica", {"n": int(Servicos.servico(id)["precisa"]) - Servicos.feitos_no_ramo()}), 16, Tema.fraco(0.8)))
	for e: Dictionary in enc:
		_cartao(rol, e)
	if Servicos.da_estacao(minha).any(PedidoEstilo.eh):
		_estante(rol, PedidoEstilo.tipo(Servicos.da_estacao(minha).filter(PedidoEstilo.eh)[0]))
	for u: Dictionary in Servicos.usados():
		if u["novo"] or minha != str(u.get("onde", _onde_restaura())):
			continue
		var c := AppKit.cartao(rol, Color("#E7F0E2"))
		var h := AppKit.linha(c, 12)
		var v := AppKit.coluna(h, 2)
		v.add_child(AppKit.rot(Dados.t("of_restaurar", {"nome": Dados.t(str(u["nome"]))}), 22))
		v.add_child(AppKit.paragrafo(Dados.t("of_restaurar_sub", {"v": Dados.reais(float(u["vale"]))}), 16, Tema.fraco(0.8)))
		AppKit.botao(h, Dados.t("of_fazer"), _restaurar.bind(u), Tema.SUCESSO, Vector2(150, 58), 20)


## Salão: os horários de hoje, pra marcar os que dá conta. A mesma lista em qualquer estação.
func _agenda(rol: Control) -> void:
	var lista := AgendaSalao.hoje()
	if lista.is_empty():
		return
	var agora := loja.hora_atual() if Jogo.fase == "aberta" else 0.0
	var c := AppKit.coluna(AppKit.cartao(rol, Color("#FFF1C9")), 6)
	c.name = "Agenda"
	c.add_child(AppKit.rot("📅 " + Dados.t("agenda_titulo", {"n": AgendaSalao.da_casa()}), 22, Tema.DESTAQUE))
	c.add_child(AppKit.paragrafo(Dados.t("agenda_como"), 16, Tema.fraco(0.8)))
	for a: Dictionary in lista:
		var h := AppKit.linha(c, 10)
		h.add_child(_foto(str(a["servico"]), 44.0))
		var v := AppKit.coluna(h, 0)
		v.add_child(AppKit.rot("%s · %s" % [AgendaSalao.relogio(a["hora"]), a["nome"]], 20))
		v.add_child(AppKit.paragrafo("%s   R$ %s" % [Servicos.nome(a["servico"]), Dados.reais(AgendaSalao.valor(a))], 16, Tema.fraco(0.85)))
		var pode := AgendaSalao.pode_marcar(a, agora)
		var marcado: bool = a["estado"] == "marcado"
		var texto: String = "agenda_marcar" if pode else ("agenda_passou" if a["estado"] == "pedido" else "agenda_" + {"furou": "furado"}.get(a["estado"], str(a["estado"])))
		var b := AppKit.botao(h, Dados.t(texto), func():
			if AgendaSalao.pode_marcar(a, loja.hora_atual() if Jogo.fase == "aberta" else 0.0):
				AgendaSalao.marcar(a)
			else:
				AgendaSalao.desmarcar(a)
			_lista(), Tema.SUCESSO if pode else Tema.CREME, Vector2(170, 52), 18)
		b.name = "Horario_%d" % lista.find(a)
		b.disabled = not pode and not marcado


## Provador: a febre da semana, as coleções do acervo e o álbum de quem já passou por aqui.
func _estante(rol: Control, tipo: String) -> void:
	var c := AppKit.cartao(rol, Color("#EFE6F7"))
	c.name = "Estante"
	c.add_child(AppKit.paragrafo("🔥 " + Dados.t("prov_febre_" + str(PedidoEstilo.febre(tipo)[0])), 19, Tema.DESTAQUE))
	var h := AppKit.linha(c, 10)
	AppKit.botao(h, Dados.t("prov_colecoes"), _colecoes.bind(tipo), Tema.CREME, Vector2(330, 58), 20).name = "Colecoes"
	AppKit.botao(h, Dados.t("prov_album", {"n": PedidoEstilo.paginas(tipo), "total": PedidoEstilo.banco(tipo).size()}), _album.bind(tipo, 0), Tema.CREME, Vector2(330, 58), 20).name = "Album"


func _colecoes(tipo: String) -> void:
	_painel(true)
	limpar_conteudo()
	titulo.text = Dados.t("prov_colecoes")
	PalcoEstilo.lista_de_colecoes(conteudo, tipo, _colecoes.bind(tipo))
	AppKit.botao(conteudo, Dados.t("prov_voltar"), _lista, Tema.SUCESSO, Vector2(260, 60), 20).name = "Voltar"


## Seis por página: quem já foi vestido aparece com a melhor roupa; o resto, só uma silhueta de interrogação.
func _album(tipo: String, pagina: int) -> void:
	const CABE := 6
	_painel(true)
	limpar_conteudo()
	var todos := PedidoEstilo.banco(tipo).keys()
	var tenho: Dictionary = Estilo.estado()["album"]
	todos.sort_custom(func(a, b): return int(tenho.has(tipo + ":" + a)) * 1000 - PedidoEstilo.banco(tipo).keys().find(a) > int(tenho.has(tipo + ":" + b)) * 1000 - PedidoEstilo.banco(tipo).keys().find(b))
	var ultima := (todos.size() - 1) / CABE
	titulo.text = Dados.t("prov_album", {"n": PedidoEstilo.paginas(tipo), "total": todos.size()})
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	conteudo.add_child(g)
	for q: String in todos.slice(pagina * CABE, (pagina + 1) * CABE):
		var ficha: Dictionary = tenho.get(tipo + ":" + q, {})
		var c := AppKit.cartao(g, Color("#FFF8E8") if not ficha.is_empty() else Color("#E4DDD6"), 8)
		c.custom_minimum_size = Vector2(270, 226)
		var p := {"tipo": tipo, "qual": q}
		if ficha.is_empty():
			var i := AppKit.rot("?", 90, Tema.fraco(0.35))
			i.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			i.custom_minimum_size.y = 168
			c.add_child(i)
		else:
			p["modelo"] = ficha["modelo"]
			p["fem"] = not PedidoCabelo.masculino(str(ficha["modelo"]))
			c.add_child(RetratoEstilo.criar(p, ficha["look"], Vector2(250, 168)))
		var l := AppKit.rot(PedidoEstilo.chave(p, "quem" if tipo == "cosplay" else "nome") if not ficha.is_empty() else "???", 17, Tema.DESTAQUE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l)
		var s := AppKit.rot("%d%% · %d×" % [roundi(float(ficha["melhor"]) * 100.0), int(ficha["n"])] if not ficha.is_empty() else Dados.t("prov_rar_%d" % int(PedidoEstilo.banco(tipo)[q]["rar"])), 15, PalcoEstilo.cor_rar(int(PedidoEstilo.banco(tipo)[q]["rar"])))
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(s)
	var h := AppKit.linha(conteudo, 10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for d: int in [-1, 0, 1]:
		var b := AppKit.botao(h, ["◀", Dados.t("prov_voltar"), "▶"][d + 1], _lista if d == 0 else _album.bind(tipo, clampi(pagina + d, 0, ultima)), Tema.SUCESSO if d == 0 else Tema.CREME, Vector2(220 if d == 0 else 110, 58), 22)
		b.name = ["PaginaVolta", "Voltar", "PaginaVai"][d + 1]
		b.disabled = d != 0 and clampi(pagina + d, 0, ultima) == pagina


## Restaurar usado é limpeza: na estação que limpa, se a loja tem uma; senão na bancada.
func _onde_restaura() -> String:
	for id: String in Servicos.estacoes():
		if Dados.peca(id).get("restaura", false):
			return id
	return "bancada_servico"


func _cartao(pai: Control, e: Dictionary) -> void:
	var id := str(e["id"])
	var s := Servicos.servico(id)
	var c := AppKit.cartao(pai)
	var h := AppKit.linha(c, 12)
	h.add_child(_foto(id, 78.0))
	var v := AppKit.coluna(h, 2)
	v.add_child(AppKit.rot(Servicos.nome(id), 22, Tema.DESTAQUE if not e["feito"] else Tema.fraco(0.5)))
	v.add_child(AppKit.paragrafo(Dados.t("sv_%s_desc" % id), 16, Tema.fraco(0.85)))
	v.add_child(AppKit.rot("%s   %s" % [_estrelas(Servicos.estrelas(id)), Dados.t("of_negociar") if s["quem"] == "usado" else ("R$ " + Dados.reais(Servicos.valor(id)) if s["quem"] != "casa" else "")], 17, AppKit.VERDE))
	var b := AppKit.botao(h, Dados.t("of_feito" if e["feito"] else "of_fazer"), func():
		trabalho = Servicos.criar(id)
		trabalho["encomenda"] = e
		_jogar(), Tema.SUCESSO, Vector2(150, 58), 20)
	b.name = "Fazer_" + id
	b.disabled = e["feito"]


func _foto(id: String, lado: float) -> TextureRect:
	var f := TextureRect.new()
	f.texture = Visuais.icone(Servicos.icone(id))
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	f.custom_minimum_size = Vector2(lado, lado)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return f


func _recado_do_cliente() -> void:
	_painel(true)
	limpar_conteudo()
	var id := cliente.servico
	titulo.text = "#%d · %s" % [cliente.numero, cliente.nome_perfil()]
	var lh := AppKit.linha(AppKit.cartao(conteudo), 14)
	lh.add_child(_foto(id, 120.0))
	var c := AppKit.coluna(lh, 6)
	c.add_child(AppKit.paragrafo("“%s”" % cliente.fala_do_servico(), 24, Tema.DESTAQUE))
	c.add_child(AppKit.paragrafo(Dados.t("sv_%s_desc" % id), 18, Tema.fraco(0.85)))
	if not cliente.quer_vender():
		c.add_child(AppKit.rot("%s   R$ %s" % [_estrelas(Servicos.estrelas(id)), Dados.reais(Servicos.valor(id))], 20, AppKit.VERDE))
	if Higiene.recado(id) != "":
		c.add_child(AppKit.rot(Higiene.recado(id), 18, AppKit.VERDE if Higiene.limpos() > 0 else Tema.ALERTA))
	if not cliente.cabelo.is_empty():
		c.add_child(AppKit.rot("⏱ " + Dados.t("cab_tempo", {"n": PedidoCabelo.minutos(cliente.cabelo)}), 18, Tema.fraco(0.8)))
		if not cliente.cabelo["livre"]:
			lh.add_child(RetratoCabelo.criar(str(cliente.cabelo["modelo"]), cliente.cabelo["alvo"], Vector2(170, 170)))
	if not cliente.unhas.is_empty():
		c.add_child(AppKit.rot("⏱ " + Dados.t("cab_tempo", {"n": PedidoUnhas.minutos(cliente.unhas)}), 18, Tema.fraco(0.8)))
		lh.add_child(RetratoUnhas.criar(cliente.unhas["parte"], cliente.unhas["alvo"], cliente.unhas["pele"], Vector2(210, 160)))
	if not cliente.estilo.is_empty():
		c.add_child(AppKit.rot("%s   %s" % ["★".repeat(int(cliente.estilo["dif"])) + "☆".repeat(3 - int(cliente.estilo["dif"])), Dados.t("prov_rar_%d" % int(cliente.estilo["rar"]))], 18, PalcoEstilo.cor_rar(int(cliente.estilo["rar"]))))
	var h := AppKit.linha(conteudo, 12)
	AppKit.botao(h, Dados.t("of_aceitar"), func():
		trabalho = Servicos.criar(id)
		_jogar(), Tema.SUCESSO, Vector2(300, 70), 24).name = "Aceitar"
	AppKit.botao(h, Dados.t("of_ver_encomendas"), func():
		if cliente != null and is_instance_valid(cliente):  # dois toques seguidos, ou ele já foi embora
			cliente.reservado = false
		cliente = null
		_lista(), Tema.CREME, Vector2(300, 70), 20)


func _restaurar(u: Dictionary) -> void:
	_usado = u
	trabalho = {"id": "", "passos": [["esfregar", {"n": 7, "ferramenta": "pano", "cor": "#6B5A48", "base": "joia_" + str(u["joia"]["tipo"]) if u.has("joia") else str(u.get("modelo", "caixa_presente")), "txt": "polir" if u.has("joia") else "",
		"cores": [Joias.MATERIAIS[u["joia"]["material"]]["cor"], Joias.PEDRAS.get(u["joia"]["pedra"], {}).get("cor", "#FFFFFF")] if u.has("joia") else ["#E8E2D6", "#3A3D45"]}]], "notas": [], "i": 0, "dif": 0.4}
	_jogar()


# --- Jogar ----------------------------------------------------------------------------------------

func _jogar() -> void:
	_painel(false)
	bancada.livre(true)
	if loja.hud != null:
		loja.hud.mostrar_tickets(false)
	_seguir()


func _seguir() -> void:
	var i := int(trabalho["i"])
	if i >= trabalho["passos"].size():
		_acabou()
		return
	var p: Array = trabalho["passos"][i]
	if p[0] == "cabelo":
		var pedido: Dictionary = cliente.cabelo if cliente != null and is_instance_valid(cliente) and not cliente.cabelo.is_empty() else trabalho.get("cabelo", {})
		if pedido.is_empty():
			pedido = PedidoCabelo.avulso(trabalho["id"])
		trabalho["cabelo"] = pedido
		cabelo = PalcoCabelo.new()
		cabelo.iniciar(self, bancada, pedido, _camera if is_instance_valid(_camera) else null, cliente)
		cabelo.acabou.connect(_passou)
		return
	if p[0] == "unhas":
		var pedido: Dictionary = cliente.unhas if cliente != null and is_instance_valid(cliente) and not cliente.unhas.is_empty() else trabalho.get("unhas", {})
		if pedido.is_empty():
			pedido = PedidoUnhas.avulso(trabalho["id"])
		trabalho["unhas"] = pedido
		unhas = PalcoUnhas.new()
		unhas.iniciar(self, bancada, pedido)
		unhas.acabou.connect(_passou)
		return
	if p[0] in ["cosplay", "moda"]:
		var pedido: Dictionary = cliente.estilo if cliente != null and is_instance_valid(cliente) and not cliente.estilo.is_empty() else trabalho.get("estilo", {})
		if pedido.is_empty():
			pedido = PedidoEstilo.avulso(trabalho["id"])
		trabalho["estilo"] = pedido
		estilo = PalcoEstilo.new()
		estilo.iniciar(self, bancada, pedido)
		estilo.acabou.connect(_passou)
		return
	if estilo != null and is_instance_valid(estilo):  # ainda vem passo depois da roupa
		estilo.sair()
		estilo = null
	var m := Servicos.mini(p[0])
	m.passo = "of_" + p[0]
	m.cfg = p[1]
	var velho := palco
	palco = PalcoMini.new()
	palco.volta = _camera if is_instance_valid(_camera) else null
	palco.iniciar(self, _ui, bancada, m)
	m.tapete()
	if velho != null:
		velho.sair()
	palco.acabou.connect(_passou)


func _passou(nota: String) -> void:
	if _fechando:
		return
	trabalho["notas"].append(nota)
	trabalho["i"] = int(trabalho["i"]) + 1
	_seguir()


func _process(_delta: float) -> void:
	var ops: Array = palco.mini.opcoes() if palco != null and is_instance_valid(palco) and is_instance_valid(palco.mini) and palco.mini is MiniOficina else []
	if ops.hash() == _n_op:
		return
	_n_op = ops.hash()
	Forma.remover_filhos(_barra)
	for i in ops.size():
		var b := Tema.botao(str(ops[i][0]), func(): palco.mini.escolher(i), Vector2(190, 68))
		Tema.letra(b, 21)
		Tema.pintar_botao(b, Tema.DESTAQUE)
		b.focus_mode = Control.FOCUS_NONE
		b.name = "Op_%d" % i
		_barra.add_child(b)


## Fecha o palco e volta a mostrar a loja (o painel do fim fica por cima dela).
func _tirar_palco() -> void:
	if palco != null and is_instance_valid(palco):
		palco.sair()
	palco = null
	if cabelo != null and is_instance_valid(cabelo):
		cabelo.sair()
	cabelo = null
	if unhas != null and is_instance_valid(unhas):
		unhas.sair()
	unhas = null
	if estilo != null and is_instance_valid(estilo):
		estilo.sair()
	estilo = null


func _acabou() -> void:
	_tirar_palco()
	if not _usado.is_empty():
		Servicos.restaurar(_usado, Servicos.nota(trabalho))
		Eventos.avisar(Dados.t("of_restaurou", {"nome": Dados.t(str(_usado["nome"])), "v": Dados.reais(float(_usado["vale"]))}), "bom")
		_usado = {}
		_lista()
		return
	if str(Servicos.servico(trabalho["id"]).get("quem", "")) == "usado":
		_negociar()
		return
	var n := Servicos.nota(trabalho)
	var paga := Servicos.terminar(trabalho)
	if trabalho["id"] == VitrineTema.SERVICO:
		var cv: Dictionary = trabalho["passos"][0][1]
		VitrineTema.montar(str(cv["setor"]), cv["itens"], n)
		Eventos.avisar(Dados.t("vit_pronta", {"setor": Dados.t("setor_" + str(cv["setor"])), "n": VitrineTema.DURA[n]}), "bom")
	if trabalho["id"] == Higiene.SERVICO:
		trabalho["kits"] = Higiene.esterilizou(n)
	if cliente != null and is_instance_valid(cliente):
		cliente.servico_pronto(n, paga, float((trabalho.get("cabelo", trabalho.get("unhas", trabalho.get("estilo", {}))) as Dictionary).get("satisfacao", -1.0)))
		cliente = null
	else:
		Jogo.receber(paga)
		if trabalho.has("encomenda") and not Jogo.demo:
			trabalho["encomenda"]["feito"] = true
	Visuais.tocar("caixa_registradora", -4.0)
	_resultado(n, paga)


func _resultado(n: String, paga: float) -> void:
	_painel(true)
	limpar_conteudo()
	titulo.text = Dados.t("chef_nota_" + n)
	var id := str(trabalho["id"])
	var c := AppKit.cartao(conteudo)
	c.add_child(AppKit.rot(Servicos.nome(id), 24, Tema.DESTAQUE))
	if trabalho.has("cabelo"):
		_antes_e_depois(c, trabalho["cabelo"])
	elif trabalho.has("unhas"):
		_antes_e_depois(c, trabalho["unhas"])
	elif trabalho.has("estilo"):
		_ficha_do_estilo(c, trabalho["estilo"])
	for i in (0 if trabalho.has("cabelo") or trabalho.has("unhas") or trabalho.has("estilo") else trabalho["passos"].size()):
		AppKit.par(c, Dados.t("mini_of_" + str(trabalho["passos"][i][0])), Dados.t("mira_" + str(trabalho["notas"][i])), Tema.TEXTO, 19)
	if _joia().has("joia"):  # quem só avaliou descobre no recibo o que a peça era
		var j: Dictionary = _joia()["joia"]
		AppKit.par(c, Dados.t("jo_era"), Joias.descreve(j["tipo"], j["material"], j["pedra"]) + " · R$ " + Dados.reais(Joias.valor(j)), Tema.DESTAQUE, 19)
	if trabalho.has("kits"):
		AppKit.par(c, Dados.t("hig_prontos"), "+%d  (%d/%d)" % [trabalho["kits"], Higiene.limpos(), Higiene.TOTAL], AppKit.VERDE, 24)
	else:
		AppKit.par(c, Dados.t("of_recebeu"), "R$ " + Dados.reais(paga), AppKit.VERDE, 24)
	AppKit.par(c, Dados.t("of_sua_pratica"), _estrelas(Servicos.estrelas(id)), Tema.DESTAQUE, 22)
	var h := AppKit.linha(conteudo, 12)
	AppKit.botao(h, Dados.t("of_outra"), _lista, Tema.CREME, Vector2(300, 66), 22).name = "Outra"
	AppKit.botao(h, Dados.t("fechar"), fechar, Tema.SUCESSO, Vector2(300, 66), 22).name = "Pronto"


## O cliente vestido, quem ele era e o que valeu em cada parte do conjunto.
func _ficha_do_estilo(c: Control, p: Dictionary) -> void:
	var h := AppKit.linha(c, 18)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(RetratoEstilo.criar(p, p["look"], Vector2(210, 250)))
	var v := AppKit.coluna(h, 4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var cos: bool = p["tipo"] == "cosplay"
	v.add_child(AppKit.rot(PedidoEstilo.chave(p, "quem" if cos else "nome"), 22, Tema.DESTAQUE))
	v.add_child(AppKit.rot("%s %d%%" % [Dados.t("cab_satisfacao"), roundi(float(p["satisfacao"]) * 100.0)], 22, AppKit.VERDE))
	for q: String in Estilo.PARTES:
		var x := float(p["notas"][q])
		v.add_child(AppKit.rot("%s %s" % ["✔" if x >= 0.8 else ("~" if x >= 0.5 else "✖"), Dados.t("prov_q_" + q)], 18, Tema.TEXTO if x >= 0.5 else Tema.ALERTA))
	if float(p["notas"]["criatividade"]) >= 0.4:
		v.add_child(AppKit.rot("★ " + Dados.t("prov_q_criatividade"), 18, Tema.DESTAQUE))


## O cabelo (ou as unhas) que entrou, o que saiu e o que o freguês achou de cada coisa que pediu.
func _antes_e_depois(c: Control, p: Dictionary) -> void:
	var h := AppKit.linha(c, 18)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for par: Array in [["cab_antes", p["inicio"]], ["cab_depois", p["final"]]]:
		var v := AppKit.coluna(h, 0)
		if p.has("parte"):
			v.add_child(RetratoUnhas.criar(p["parte"], par[1], p["pele"], Vector2(250, 190), p["manchas" if par[0] == "cab_antes" else "manchas_final"]))
		else:
			v.add_child(RetratoCabelo.criar(str(p["modelo"]), par[1], Vector2(210, 200), par[0] == "cab_depois"))
		var l := AppKit.rot(Dados.t(par[0]), 19, Tema.DESTAQUE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var v := AppKit.coluna(h, 4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(AppKit.rot("%s %d%%" % [Dados.t("cab_satisfacao"), roundi(float(p["satisfacao"]) * 100.0)], 24, AppKit.VERDE))
	for q: String in p["notas"]:
		var x := float(p["notas"][q])
		if q == "preso" and not PedidoCabelo.lista(p).has("preso"):
			continue
		v.add_child(AppKit.rot("%s %s" % ["✔" if x >= 0.86 else ("~" if x >= 0.55 else "✖"), Dados.t(("un_q_" if p.has("parte") else "cab_q_") + q)], 18, Tema.TEXTO if x >= 0.55 else Tema.ALERTA))


# --- Negociar -------------------------------------------------------------------------------------

## O estado de verdade do usado (0 a 1) e quantos argumentos o jogador juntou examinando.
func _estado_do_usado() -> Array:
	var e := 1.0
	var achou := 0
	for p: Array in trabalho["passos"]:
		var cfg: Dictionary = p[1]
		match p[0]:
			"lupa":
				e -= 0.09 * int(cfg.get("marcas", 0))
				achou += int(cfg.get("achou", 0))
			"teste":
				e -= {"perfeito": 0.0, "chiado": 0.35, "trava": 0.5, "nao_liga": 0.7}[cfg["boot"]]
				achou += int(cfg["boot"] != "perfeito" and cfg.get("veredito", "") == cfg["boot"]) * 2
			"conferir":
				e -= 0.0 if cfg["resposta"] == "completo" else 0.18
				achou += int(cfg["resposta"] != "completo" and cfg.get("veredito", "") == cfg["resposta"])
	return [clampf(e, 0.15, 1.0), achou]


func _negociar() -> void:
	if _joia().has("joia"):
		BalcaoCompra.abrir(self, Joias.pechincha(_joia(), Servicos.nota(trabalho), loja._rng))
		return
	var s := Servicos.servico(trabalho["id"])
	var est := _estado_do_usado()
	# um em cada tantos é uma peça rara, e nem todo dono sabe disso
	var raro: bool = trabalho.get("raro", loja._rng.randf() < float(s.get("raro", 0.12)))
	BalcaoCompra.abrir(self, PechinchaUsado.nova(float(s.get("vale", 100)), est[0], est[1], loja._rng, PechinchaUsado.CONHECE[Servicos.nota(trabalho)], raro))


## O passo da joalheria deste trabalho ({} = não é joia).
func _joia() -> Dictionary:
	return trabalho["passos"][0][1] if not (trabalho.get("passos", []) as Array).is_empty() and trabalho["passos"][0][0] == "avaliar" else {}


## O que o exame mostrou, no cartão azul da pechincha.
func _por_laudo(a: Control) -> void:
	if _joia().has("joia"):
		Joias.por_laudo(a, _joia())
		return
	for i in trabalho["passos"].size():
		AppKit.par(a, Dados.t("mini_of_" + str(trabalho["passos"][i][0])), _laudo(trabalho["passos"][i]), Tema.TEXTO, 17)
	# quem examinou bem sabe quanto vale; quem passou batido vê uma faixa larga
	var folga: float = {"perfeito": 0.05, "bom": 0.16, "torto": 0.32}[Servicos.nota(trabalho)]
	AppKit.par(a, Dados.t("of_neg_vale"), "R$ %s a %s" % [Dados.reais(roundf(_neg.vale * (1.0 - folga))), Dados.reais(roundf(_neg.vale * (1.0 + folga)))], AppKit.VERDE, 19)


func _laudo(p: Array) -> String:
	var cfg: Dictionary = p[1]
	match p[0]:
		"lupa": return Dados.t("of_achados", {"n": int(cfg.get("achou", 0))})
		"teste": return Dados.t("of_boot_" + str(cfg.get("veredito", "perfeito")))
		"conferir": return Dados.t("of_caixa_" + str(cfg.get("veredito", "completo")))
	return ""


func _oferecer() -> void:
	if Jogo.dinheiro < _oferta:
		Eventos.avisar(Dados.t("sem_dinheiro"), "ruim")
		return
	_conversa.append(["eu", Dados.t("pz_ofereco_%d" % (1 + loja._rng.randi() % 3), {"v": Dados.reais(_oferta)})])
	var r := _neg.oferecer(_oferta)
	if r == "aceitou":
		_conversa.append(["ele", BalcaoCompra.fala(r, _neg, loja._rng)])
		_fim_negocio(true)
		return
	if r == "embora":
		_fim_negocio(false)
		return
	_conversa.append(["ele", BalcaoCompra.fala(r, _neg, loja._rng)])
	Visuais.tocar("resmungo_bravo" if r == "ofendido" else "resmungo_medio", -6.0)
	BalcaoCompra.desenhar(self)


func _fim_negocio(comprou: bool) -> void:
	if comprou:
		Jogo.gastar(_oferta)
		if _joia().has("joia"):
			Joias.guardar(_joia(), _oferta)
		else:
			Servicos.guardar_usado("sv_%s_item" % trabalho["id"], _neg.vale)
		Servicos.terminar(trabalho)
		Visuais.tocar("caixa_registradora", -4.0)
	else:
		if not _neg.foi_embora:
			_conversa.append(["eu", Dados.t("pz_desisto")])
		_neg.foi_embora = true
		_conversa.append(["ele", BalcaoCompra.fala("embora" if _neg.estado == "embora" else "tchau", _neg, loja._rng)])
	BalcaoCompra.desenhar(self)
	if cliente != null and is_instance_valid(cliente):
		# comprou: quem saiu ganhando o que queria sai mais contente; não comprou: conta se a conversa foi boa
		cliente.negocio_fechado(3.9 + 0.8 * _neg.clima if comprou else 2.6 + 1.2 * _neg.clima)
		cliente = null


# --- Entrada e saída ------------------------------------------------------------------------------

func _sobre_opcao(p: Vector2) -> bool:
	return _barra.get_children().any(func(b): return not b.is_queued_for_deletion() and (b as Control).get_global_rect().has_point(p))


func _input(event: InputEvent) -> void:
	if palco == null or _fechando or (event is InputEventMouseButton and event.pressed and _sobre_opcao(event.position)):
		return
	if palco.entrada(event):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		fechar()


func fechar() -> void:
	_guardar()
	super.fechar()


func _guardar() -> void:
	_tirar_palco()
	if loja != null and is_instance_valid(loja) and loja.hud != null:
		loja.hud.mostrar_tickets(true)
	if is_instance_valid(bancada):
		bancada.livre(false)
	if cliente != null and is_instance_valid(cliente):
		cliente.reservado = false
	cliente = null


func _exit_tree() -> void:
	_guardar()
