class_name Bigode
extends Intruso
## O Seu Bigode em pessoa. Ele acha que é um gênio do crime; o bigode discorda (nenhum disfarce cobre). Vem com um plano e um disfarce:
##   receita   entra, espia a cozinha e fotografa a receita que você faz melhor. Se virar a esquina com a foto, a lanchonete dele passa
##             uns dias vendendo a cópia (dá pra ir lá e trocar a receita: InteriorRival);
##   sabotar   puxa a tomada da câmera ou do alarme, leva uma caixa da calçada ou ensaboa o chão;
##   recrutar  oferece emprego pra alguém da equipe (quem está feliz bota ele pra correr);
##   boato     na calçada, de megafone, espanta quem ia entrar;
##   aprontar  deixa uma trapaça no lugar (EstragoBigode), a que combina com o ramo da loja.
## Só age quando ninguém está olhando. Puxar o bigode dele desmascara; daí é correr atrás, segurar ou acertar alguma coisa nele.
##
## Quando ele vem (e as aparições e os golpes, que não são deste arquivo) é com a AgendaBigode.
##
## Memória (Jogo.extra "bigode"): planos {id: {tentou, deu}}, disfarces {id: {usou, pego}}, copias, vergonha (até que dia não apronta),
## rancor, respeito, e o que a AgendaBigode guarda.

static var _cfg := {}

var plano := ""
var estrago := ""  # o que ele vai deixar no lugar (plano "aprontar")
var disfarce := ""
var descoberto := false
var levando := {}  # o que ele conseguiu (vale quando virar a esquina)
var _seg: Seguranca
var _paradas := 2
var _feito := 0.0
var _roupa: Node3D
var _escondido := false  # planta ou caixa: anda por baixo
var _alvo: Node = null
var _alvo_pos := Vector3.ZERO
var _onde := {}  # EstragoBigode.lugar
var _ouviram: Array = []
var _megafone: Node3D
var _caixa: Node3D
var _conta := 0.0


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = Dados._ler("res://data/bigode.json")
	return _cfg


static func memoria() -> Dictionary:
	var e := Jogo.extra("bigode")
	e.merge({"planos": {}, "disfarces": {}, "copias": [], "vergonha": 0, "rancor": 0, "ultimo": 0, "boato_ate": 0, "respeito": 0, "rancor_dia": 0,
		"hoje": {}, "hist": [], "vezes": {}, "ultima": 0, "ultima_trapaca": 0, "venceu": -1, "apanhou": -1, "panfletos": 0, "prova": 0,
		"golpe": {}, "golpe_id": "", "golpe_ultimo": 0, "frustrados": 0, "trofeu": false})
	return e


static func _conta_de(grupo: String, id: String, chaves: Array) -> Dictionary:
	var g: Dictionary = memoria()[grupo]
	if not g.has(id):
		g[id] = {}
		for c in chaves:
			g[id][c] = 0
	return g[id]


# --- Quando ele vem -------------------------------------------------------------------------------

## Já dá pra aprontar? (aparecer, ele aparece antes: AgendaBigode)
static func anda_por_ai() -> bool:
	return DiaEspecial.rival_aberto() and Jogo.dia >= int(AgendaBigode.num("trapaca_dia")) and not Escola.ainda_aprendendo()


## A chance de ter trapaça hoje: cresce com os dias e com o rancor, cai depois de uma, com a loja protegida e com o respeito.
## Pego, ele passa uns dias só espiando de longe. O sócio só "ajuda", de vez em quando.
static func chance() -> float:
	if not anda_por_ai() or Jogo.dia < int(memoria()["vergonha"]):
		return 0.0
	var m := memoria()
	var c := clampf(AgendaBigode.num("trapaca") + AgendaBigode.num("por_dia") * (Jogo.dia - AgendaBigode.num("trapaca_dia")) + AgendaBigode.num("por_rancor") * int(m["rancor"]),
		0.0, AgendaBigode.num("trapaca_max"))
	match AgendaBigode.fase():
		"respeito": c *= AgendaBigode.num("respeito_tira")
		"socio": c = 0.15
	if int(m["ultima_trapaca"]) == Jogo.dia - 1:
		c *= AgendaBigode.num("repete")
	return c * (1.0 - Seguranca.protecao() * AgendaBigode.num("tira_protecao")) * Acesso.confusao


## O plano da vez: o que é possível agora, puxado pro que já deu certo e pra longe do que já deu vexame.
static func escolher_plano(loja: Loja) -> String:
	if Projetos.socio_do_bigode():
		return "aprontar"  # agora ele "ajuda"
	var urna := {}
	var total := 0.0
	for p: String in cfg()["planos"]:
		if not _possivel(p, loja) or (p != "aprontar" and AgendaBigode.recente("t:" + p, 3)):
			continue
		var m := _conta_de("planos", p, ["tentou", "deu"])
		var peso := float(cfg()["planos"][p]["peso"]) + 1.5 * int(m["deu"]) - 0.9 * (int(m["tentou"]) - int(m["deu"]))
		if bool(cfg()["planos"][p]["dentro"]):
			peso *= 1.0 - Seguranca.protecao() * 0.006
		urna[p] = maxf(peso, 0.3)
		total += urna[p]
	var r := randf() * total
	for p: String in urna:
		r -= urna[p]
		if r <= 0.0:
			return p
	return "boato"


static func _possivel(p: String, loja: Loja) -> bool:
	match p:
		"receita": return melhor_receita() != ""
		"recrutar": return loja.funcionarios_nos.any(func(f): return is_instance_valid(f) and f.visible)
		"boato": return Jogo.reputacao >= 2.5
	return true


## A receita que mais saiu bem feita (só onde tem cozinha) e que ele ainda não copiou.
static func melhor_receita() -> String:
	var ja := copias().map(func(c): return str(c["receita"]))
	var melhor := ""
	var cardapio: Dictionary = Dados.ramo(Jogo.ramo).get("cardapio", {})
	for r: String in Jogo.maestria:
		if cardapio.has(r) and not ja.has(r) and int(Jogo.maestria[r]) >= 3 and (melhor == "" or int(Jogo.maestria[r]) > int(Jogo.maestria[melhor])):
			melhor = r
	return melhor


static func escolher_disfarce(p: String) -> String:
	var lista: Array = (cfg()["disfarces"] as Array).filter(func(d): return p in ["receita", "sabotar", "aprontar"] or not d in ["planta", "caixa"])
	lista.sort_custom(func(a, b): return _queimado(a) < _queimado(b))
	return lista[randi() % mini(3, lista.size())]


static func _queimado(d: String) -> int:
	return int(_conta_de("disfarces", d, ["usou", "pego"])["pego"])


# --- O que fica depois ----------------------------------------------------------------------------

static func copias() -> Array:
	return (memoria()["copias"] as Array).filter(func(c): return int(c["ate"]) >= Jogo.dia)


## Cópia à venda e boato fresco tiram um pouco de gente da sua porta.
static func mult_intervalo(loja: Loja) -> float:
	var m := 1.0
	if not copias().is_empty() and not Projetos.socio_do_bigode():
		m *= float(cfg()["copia"]["intervalo"])
	if int(memoria()["boato_ate"]) >= Jogo.dia:
		m *= float(cfg()["boato"]["resto"])
	if loja.seguranca != null:
		for g in loja.seguranca.gente:
			if not is_instance_valid(g):
				continue
			if g is Bigode and g.estado == "boato":
				m *= float(cfg()["boato"]["intervalo"])
			elif g is PontaBigode or g is GolpeBigode:
				m *= g.mult()
	return m * EstragoBigode.mult(loja)


## Você foi lá e trocou a receita dele (InteriorRival): a cópia sai do cardápio com vergonha.
static func estragar_copias() -> Array:
	var c := copias()
	memoria()["copias"] = []
	AgendaBigode.irritar()
	return c


# --- Chegar ---------------------------------------------------------------------------------------

static func entrar(p_loja: Loja, p_plano := "", p_disfarce := "", p_estrago := "") -> Bigode:
	var b := Bigode.new()
	b.name = "SeuBigode"
	b.plano = p_plano if (cfg()["planos"] as Dictionary).has(p_plano) else escolher_plano(p_loja)
	if b.plano == "aprontar":
		b.estrago = p_estrago if (cfg()["estragos"] as Dictionary).has(p_estrago) else AgendaBigode.escolher_estrago(Jogo.ramo)
	b.disfarce = p_disfarce if p_disfarce in cfg()["disfarces"] else escolher_disfarce(b.plano)
	b._seg = p_loja.seguranca
	p_loja.add_child(b)
	b.montar(p_loja, "seu_bigode")
	b._vestir()
	b.anda = float(cfg()["anda"])
	b.corre = float(cfg()["corre"])
	b.global_position = p_loja.nascer + Vector3([-6.0, 6.0].pick_random(), 0, 0)
	memoria()["ultima_trapaca"] = Jogo.dia
	AgendaBigode.veio("e:" + b.estrago if b.estrago != "" else "t:" + b.plano)
	var m := _conta_de("planos", b.plano, ["tentou", "deu"])
	m["tentou"] = int(m["tentou"]) + 1
	var d := _conta_de("disfarces", b.disfarce, ["usou", "pego"])
	d["usou"] = int(d["usou"]) + 1
	if b.plano == "boato":
		var p: Vector3 = p_loja.porta_entrada
		b.ir(Vector3(p.x + [-2.4, 2.4].pick_random(), b.global_position.y, minf(p.z + 2.2, p_loja.nascer.z)))
	elif b.estrago != "" and EstragoBigode.na_calcada(b.estrago):
		b._ir_pro_alvo()  # o que ele quer está na porta: nem entra
	else:
		b.ir(p_loja.ponto_livre_perto(p_loja.porta_entrada + Vector3(0, 0, -1.6)))
	return b


func pensar(delta: float) -> void:
	if _escondido and not descoberto:
		_andar_escondido(delta)
	match estado:
		"entrando":
			if chegou():
				if plano == "boato":
					mudar("boato")
					_por_megafone()
				else:
					mudar("rondando")
					_passear()
		"rondando":
			if chegou() and _t > (1.0 if _escondido else 2.5):
				_paradas -= 1
				if _paradas <= 0:
					_ir_pro_alvo()
				else:
					_passear()
		"indo":
			if chegou():
				mudar("agindo")
				_conta = 0.0
		"agindo":
			_agir(delta)
		"boato":
			_espalhar(delta)
		"de_fininho":
			if chegou():
				sair(false)
				estado = "fugindo"  # na rua ele apressa o passo, mas ainda dá pra alcançar
				correndo = true


## Embaixo do vaso ou da caixa ele só anda quando ninguém olha.
func _andar_escondido(delta: float) -> void:
	var visto := _seg._jogador_ve(self)
	set_meta("congelado", visto)
	anda = 0.0 if visto else 1.1
	_solto = 0.0
	if _roupa != null and not visto and not chegou() and not Acesso.calma:
		_roupa.position.y = absf(sin(_t * 9.0)) * 0.06
		_roupa.rotation.z = sin(_t * 9.0) * 0.05
	elif _roupa != null:
		_roupa.position.y = lerpf(_roupa.position.y, 0.0, minf(1.0, delta * 20.0))
		_roupa.rotation.z = 0.0


func _passear() -> void:
	mudar("rondando")
	var p: Vector3 = loja.ponto_pedido + loja.frente_balcao * randf_range(1.8, 4.5) + Vector3(randf_range(-2.8, 2.8), 0, 0)
	ir(loja.ponto_livre_perto(Vector3(p.x, loja.chao_em(p), p.z)))
	if not _escondido and randf() < 0.6:
		falar(Dados.t("big_fala_%s" % disfarce), 3.0)


func _ir_pro_alvo() -> void:
	mudar("indo")
	_alvo = null
	match plano:
		"aprontar":
			_onde = EstragoBigode.lugar(loja, estrago)
			_alvo_pos = _onde["pos"]
			ir(_onde["agir"])
			return
		"receita":
			_alvo = loja.janela_entrega() if loja.janela_entrega() != null else loja.caixa
		"recrutar":
			var gente := loja.funcionarios_nos.filter(func(f): return is_instance_valid(f) and f.visible and not f is Vigia)
			_alvo = gente.pick_random() if not gente.is_empty() else null
		"sabotar":
			var tomadas := loja.pecas.filter(func(o): return is_instance_valid(o) and o is PecaSeguranca and o.id_peca in ["camera_seguranca", "alarme_loja"] and not o.pifada())
			var cxs := loja.entregas.caixas.filter(func(c): return is_instance_valid(c) and Entregas.eh_ingrediente(c.id))
			_alvo = tomadas.pick_random() if not tomadas.is_empty() else (cxs.pick_random() if not cxs.is_empty() else null)
	_alvo_pos = (_alvo as Node3D).global_position if _alvo != null else loja.ponto_pedido + loja.frente_balcao * 2.2
	var p := _alvo_pos
	if plano == "receita":
		p = loja.ponto_pedido + loja.frente_balcao * 0.7 + Vector3(1.0, 0, 0)
	ir(loja.ponto_livre_perto(Vector3(p.x, loja.chao_em(p), p.z)))


func _agir(delta: float) -> void:
	olhar_pra(_alvo_pos, delta)
	if _t > 28.0:  # ninguém tira o olho dele: fica pra próxima
		falar(Dados.t("big_fala_desiste"), 3.0)
		_sair_de_fininho()
		return
	if plano != "recrutar" and _seg.olhando_pra(self):
		if fmod(_t, 4.0) < delta and not _escondido:
			falar(Dados.t("seg_assobio"), 2.0)
		return
	_conta -= delta
	if _conta <= 0.0:
		_conta = 2.2
		falar(Dados.t("bg_e_%s_faz" % estrago if estrago != "" else "big_plano_%s_%d" % [plano, 1 + int(_feito / 2.2) % 3]), 2.1)
	_feito += delta
	if _feito >= float(cfg()["tempo_agir"]):
		_conseguiu()


func _conseguiu() -> void:
	match plano:
		"receita":
			levando = {"tipo": "receita", "receita": melhor_receita()}
			_clarao()
			falar(Dados.t("big_fala_foto"), 2.6)
		"sabotar":
			_sabotar()
		"recrutar":
			_recrutar()
		"aprontar":
			EstragoBigode.por(loja, estrago, _onde)
			levando = {"tipo": "estrago", "coisa": estrago}
			falar(Dados.t("big_fala_missao"), 2.4)
	if _seg.gravando(global_position) and plano != "recrutar":
		memoria()["prova"] = Jogo.dia  # a câmera filmou: dá pra pendurar no Varal
		Eventos.avisar(Dados.t("bg_aviso_prova"), "bom")
		_seg.piscar_cameras(global_position)
	if not descoberto:
		_sair_de_fininho()


func _clarao() -> void:
	Visuais.tocar_em("camera_troca", global_position, 3.0)
	if Acesso.calma:
		return
	var l := OmniLight3D.new()
	l.omni_range = 5.0
	l.light_energy = 4.0
	l.position = Vector3(0, 1.2, -0.4)
	add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.35)
	tw.tween_callback(l.queue_free)


func _sabotar() -> void:
	if _alvo is PecaSeguranca and is_instance_valid(_alvo):
		_alvo.entrada()["pifou"] = true
		_alvo.ver_estado()
		Efeitos.poeira(loja, _alvo.global_position)
		Visuais.tocar_em("interruptor", global_position, 2.0)
		levando = {"tipo": "sabotagem", "coisa": _alvo.id_peca}
	elif _alvo is CaixaEntrega and is_instance_valid(_alvo):
		var s := Saque.pegar(loja, {"tipo": "caixa", "no": _alvo})
		levando = {"tipo": "caixa", "saque": s, "coisa": s.get("nome", "")}
		_caixa = Saque.visual(s)
		_caixa.position = Vector3(0, 0.62, -0.34)
		add_child(_caixa)
	else:
		for k in 3:
			var p := global_position + Vector3(randf_range(-1.1, 1.1), 0, randf_range(-1.1, 1.1))
			loja.sujar(p, "molho")
		Visuais.tocar_em("ingrediente_agua", global_position, 0.0)
		levando = {"tipo": "sabotagem", "coisa": "chao"}


func _recrutar() -> void:
	if not is_instance_valid(_alvo) or not _alvo is Funcionario:
		return
	var f := _alvo as Funcionario
	var c: Dictionary = cfg()["recrutar"]
	if Carreira.felicidade(f.dados) >= float(c["leal"]):
		f.susto(0.0)
		_dizer_por(f, Dados.t("big_leal_%d" % (1 + randi() % 2)))
		Acontecimentos.registrar("bigode_recusado", {"nome": f.nome()})
		desmascarar("equipe")
	else:
		f.dados["felicidade"] = maxf(Carreira.felicidade(f.dados) - float(c["tira"]), 5.0)
		_dizer_por(f, Dados.t("big_balancou"))
		levando = {"tipo": "proposta", "nome": f.nome()}


func _dizer_por(quem: Node3D, texto: String) -> void:
	var l := Label3D.new()
	l.text = texto
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = 0.004
	l.font_size = Tema.tamanho(34)
	l.outline_size = 12
	l.width = 480
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position.y = 2.3
	quem.add_child(l)
	l.create_tween().tween_callback(l.queue_free).set_delay(3.4)


func _sair_de_fininho() -> void:
	mudar("de_fininho")
	ir(loja.nascer + Vector3([-2.0, 2.0].pick_random(), 0, 0.6))


# --- Boato na calçada -----------------------------------------------------------------------------

func _por_megafone() -> void:
	_megafone = Node3D.new()
	var c := CylinderMesh.new()
	c.bottom_radius = 0.15
	c.top_radius = 0.045
	c.height = 0.3
	c.radial_segments = 12
	c.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = Visuais.material(Color("#E0413A"))
	mi.rotation.x = PI / 2.0
	_megafone.add_child(mi)
	_megafone.position = Vector3(0, 0.86, -0.56)
	add_child(_megafone)


func _espalhar(delta: float) -> void:
	var c: Dictionary = cfg()["boato"]
	olhar_pra(loja.nascer, delta)
	if _megafone != null and not Acesso.calma:
		_megafone.scale = Vector3.ONE * (1.0 + 0.08 * sin(_t * 12.0))
	_conta -= delta
	if _conta <= 0.0:
		_conta = 4.5
		falar(Dados.t("big_boato_%d" % (1 + randi() % 5)), 4.0, "bravo")
	for cl in loja.clientes:
		if is_instance_valid(cl) and not _ouviram.has(cl.numero) and cl.global_position.distance_to(global_position) < float(c["raio"]):
			_ouviram.append(cl.numero)
			cl.paciencia = maxf(cl.paciencia * 0.9, 1.0)
			if randf() < 0.6:
				cl.falar(Dados.t("big_ouviu_%d" % (1 + randi() % 3)), 2.8, "surpreso")
	if _t > float(c["dura"]):
		if not _ouviram.is_empty():
			levando = {"tipo": "boato", "ouviram": _ouviram.size()}
		falar(Dados.t("big_fala_missao"), 2.6)
		sair(false)


# --- Disfarces ------------------------------------------------------------------------------------

func _vestir() -> void:
	_roupa = Node3D.new()
	_roupa.name = "Disfarce"
	add_child(_roupa)
	_escondido = disfarce in ["planta", "caixa"]
	if _escondido:
		_corpo.visible = false
	var cabeca := Figurino.na_cabeca(_corpo) if not _escondido else null
	match disfarce:
		"planta":
			var v := Vitrine.modelo_peca("planta_vaso")
			v.scale *= 1.25
			_roupa.add_child(v)
			Figurino.cara_escondida(_roupa, Vector3(0, 0.26, -0.27))
		"caixa":
			var cx := Visuais.modelo("prop", "caixa_papelao", "", Vector3(0.32, 0.22, 0.26), {"cor": Color("#B08A5A")})
			cx.scale *= 2.7
			_roupa.add_child(cx)
			Figurino.cara_escondida(_roupa, Vector3(0, 0.27, -0.38))
		_:
			if cabeca == null:
				return
			match disfarce:
				"turista":
					Figurino.chapeu(cabeca, Color("#E9D29A"), 0.66, 0.24)
					Figurino.oculos(cabeca, Color("#16181F"))
				"vovo":
					Figurino.coque(cabeca)
					Figurino.oculos(cabeca, Color("#C9A24A"), true)
				"fiscal":
					Figurino.chapeu(cabeca, Color("#26324A"), 0.5, 0.2)
					var p := Visuais.modelo("prop", "bloquinho_pedido", "", Vector3(0.2, 0.26, 0.04), {"cor": Color("#F1EFEA")})
					p.position = Vector3(0.3, 0.5, -0.36)
					_roupa.add_child(p)


func _tirar_disfarce() -> void:
	if is_instance_valid(_roupa):
		_roupa.queue_free()
	_roupa = null
	Figurino.tirar(_corpo)
	if _escondido:
		_corpo.visible = true
	_escondido = false
	Efeitos.poeira(loja, global_position + Vector3(0, 0.8, 0))
	Visuais.tocar_em("puf", global_position, 2.0)


# --- Ser pego -------------------------------------------------------------------------------------

func acao(j: Jogador) -> String:
	if _acabou or not ao_alcance(j, 2.2):
		return ""
	if not descoberto:
		return Dados.t("big_acao_puxar_folha" if disfarce == "planta" else ("big_acao_levantar" if disfarce == "caixa" else "big_acao_puxar"))
	return Dados.t("seg_acao_segurar") if not levando.is_empty() or estado == "fugindo" else ""


func interagir(j: Jogador) -> void:
	if not ao_alcance(j, 2.2):
		return
	if not descoberto:
		desmascarar("jogador")
	elif not levando.is_empty() or estado == "fugindo":
		segurado("jogador")


func desmascarar(quem: String) -> void:
	if descoberto or _acabou:
		return
	descoberto = true
	var d := _conta_de("disfarces", disfarce, ["usou", "pego"])
	d["pego"] = int(d["pego"]) + 1
	_tirar_disfarce()
	if is_instance_valid(_megafone):
		_megafone.queue_free()
	olhar_pra(loja.jogador.global_position)
	falar(Dados.t("big_fala_descoberto_%d" % (1 + randi() % 3)), 3.0, "surpreso")
	Acontecimentos.registrar("bigode_desmascarado", {"disfarce": disfarce, "plano": plano, "quem": quem}, Acontecimentos.testemunhas(loja, global_position))
	Progressao.ganhar("rival")
	if estrago != "" and levando.is_empty() and quem == "jogador":
		Eventos.avisar(Dados.t("bg_e_pego"), "bom")
	_seg._aplaudir(global_position)
	tonto = 0.7  # o susto dá uma chance de segurar
	anda = float(cfg()["anda"])


func _acordar() -> void:
	super()
	if estado != "fugindo" and estado != "saindo":
		sair(true)
	correndo = true


func segurado(quem: String) -> void:
	if _acabou or estado == "saindo":
		return
	if not descoberto:
		desmascarar(quem)
	tonto = 0.0
	var tinha := not levando.is_empty()
	_perder_o_que_leva()
	estado = "fugindo"
	falar(Dados.t("big_fala_segurado_%d" % (1 + randi() % 3)), 3.4, "bravo")
	var e := memoria()
	e["vergonha"] = Jogo.dia + 1 + int(cfg()["vergonha_dias"])
	AgendaBigode.irritar()
	AgendaBigode.respeitar(1)
	if Jogo.rival.size() > 0:
		Jogo.rival["prevenido"] = Jogo.dia + 1  # no bolso dele estava o plano de amanhã
	Acontecimentos.registrar("bigode_pego", {"plano": plano, "quem": quem, "com_prova": tinha}, Acontecimentos.testemunhas(loja, global_position))
	Jogo.contar("bigode_pego", 1)
	Progressao.ganhar("pegar_ladrao")
	_seg._aplaudir(global_position)
	sair(false)


func _perder_o_que_leva() -> void:
	if levando.is_empty():
		return
	match str(levando["tipo"]):
		"caixa":
			Saque.largar(loja, levando["saque"], global_position + global_basis.z * 0.5)
			if is_instance_valid(_caixa):
				_caixa.queue_free()
		"receita":
			Efeitos.rajada(loja, global_position + Vector3(0, 1.0, 0), Color("#FFF7E0"), 14, 0.09, 2.6)
			Visuais.tocar_em("anotar", global_position, 2.0)
		"sabotagem":
			for o in loja.pecas:  # ele mesmo religa, de cara feia
				if is_instance_valid(o) and o is PecaSeguranca and o.id_peca == str(levando["coisa"]) and o.pifada():
					o.entrada().erase("pifou")
					o.ver_estado()
	levando = {}


func apanhou(_item: Dictionary, _forca: float, quem: Node) -> void:
	if not descoberto:
		desmascarar("jogador" if quem is Jogador else "equipe")
	_perder_o_que_leva()
	JeitoBigode.apanhou(self, quem)
	memoria()["vergonha"] = maxi(int(memoria()["vergonha"]), Jogo.dia + int(cfg()["vergonha_dias"]))
	tonto = maxf(tonto, 1.2)


## Virou a esquina: o plano deu certo?
func escapou() -> void:
	if levando.is_empty():
		return
	var m := _conta_de("planos", plano, ["tentou", "deu"])
	m["deu"] = int(m["deu"]) + 1
	memoria()["venceu"] = Jogo.dia
	match str(levando["tipo"]):
		"receita":
			var r := str(levando["receita"])
			if r != "":
				(memoria()["copias"] as Array).append({"receita": r, "ate": Jogo.dia + int(cfg()["copia"]["dias"])})
				Acontecimentos.registrar("receita_copiada", {"receita": r})
				if loja.rival != null:
					loja.rival.atualizar()
				Eventos.avisar(Dados.t("big_aviso_copiou", {"receita": Dados.nome_receita(r)}), "ruim")
		"caixa":
			Saque.perder(levando["saque"])
			Acontecimentos.registrar("sabotagem", {"coisa": levando["coisa"]})
		"sabotagem":
			Acontecimentos.registrar("sabotagem", {"coisa": levando["coisa"]})
		"estrago":
			Acontecimentos.registrar("bigode_trapaca", {"coisa": levando["coisa"]})
		"proposta":
			Acontecimentos.registrar("bigode_proposta", {"nome": levando["nome"]})
		"boato":
			memoria()["boato_ate"] = Jogo.dia + 1
			Acontecimentos.registrar("bigode_boato", {"ouviram": levando["ouviram"]})


func desfazer() -> void:
	if str(levando.get("tipo", "")) == "caixa":
		_perder_o_que_leva()
	levando = {}
	_acabou = true
	queue_free()
