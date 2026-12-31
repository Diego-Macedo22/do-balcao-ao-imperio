class_name EstacaoChef
extends ObjetoLoja
## Estação do Chef: uma boca de fogo e um tampo onde saem os pratos de verdade (sopa, peixe, bacon, prato feito,
## asinhas com molho). Cada prato é uma fila de passos (ramos.json → chef.passos) e cada passo é um minijogo da
## TelaChef. O estado mora aqui: sair no meio guarda tudo, e o que está no fogo continua cozinhando.
## As estações das Cozinhas do Mundo (doces, discos, frituras, sushi, massas, wok) são esta mesma classe em outro
## móvel: `id_peca` diz qual é, e só saem nela as receitas dela (PratosChef.estacao_da_receita).

const BOCA := Vector3(-0.33, 0.80, 0.0)
const PRATO := Vector3(0.27, 0.785, 0.0)
const LUGAR_BEBIDA := Vector3(0.52, 0.785, -0.24)
const LUGAR_ASINHAS := Vector3(0.0, 0.785, -0.22)
const COZEDOR := Vector3(-0.62, 0.74, 0.0)  # tanque de água da Cozinha de Massas
## O que fica na boca do fogo quando ninguém está usando ("" = já faz parte do móvel).
const UTENSILIO := {"estacao_chef": "frigideira_grande", "estacao_doces": "panela_doce", "estacao_discos": "",
	"estacao_frituras": "tacho", "estacao_sushi": "tina_arroz", "estacao_massas": "frigideira_grande", "estacao_wok": "wok",
	"fogareiro_praia": "frigideira_grande", "tacho_praia": "tacho", "brasa_praia": "", "bar_praia": ""}

var preparo: Dictionary = {}  # {} = livre
var bebida := ""
var asinhas: Array = []  # ponto de cada asinha frita esperando o molho
var montagem: Array:  # o que já entrou no prato (o PainelReceita lê)
	get:
		return preparo.get("montagem", [])
var cozinheiro: Funcionario = null  # contratado fazendo um prato aqui
var em_uso := false  # a TelaChef está aberta: quem desenha é o minijogo
var suja := 0.0: set = _sujou  # 0..1, resto de preparo no tampo (LojaQuiosque.usou_estacao); em 1 só se cozinha depois de limpar
var _cena: Node3D
var _bebida_visual: Node3D
var _espera_visual: Node3D
var _chiado: AudioStreamPlayer3D
var _borbulha: AudioStreamPlayer3D


func preparar() -> void:
	if id_peca == PratosMundo.ESTACAO_PADRAO:
		Jogo.liberar_do_chef()
	Jogo.liberar_acompanhamentos(id_peca)
	if id_peca == "bar_praia" and loja is LojaQuiosque:
		(loja as LojaQuiosque).copos.enfeitar(self)
	var t := TrilhoTickets.criar(loja, minf(tamanho.x - 0.1, 0.9), func(p): return PratosChef.estacao_da_receita(p.receita) == id_peca)
	add_child(t)
	t.position = Vector3(0, tamanho.y + TrilhoTickets.ALTURA_BARRA, -tamanho.z / 2.0 + 0.06)
	_desenhar()


# --- Interação ----------------------------------------------------------------------------------

func acao(j: Jogador) -> String:
	if j.segura("caixa"):
		var ing := j.caixa_para()
		if ing == "":
			return Dados.t("acao_estacao_cheia", {"ing": Dados.nome_ingrediente(str(j.segurando["ingrediente"]))})
		return Dados.t("acao_repor", {"ing": Dados.nome_ingrediente(ing).to_lower()})
	if j.segura("asinhas") and id_peca == PratosMundo.ESTACAO_PADRAO:
		return Dados.t("acao_asinhas_no_chef") if asinhas.is_empty() else Dados.t("acao_asinhas_ja_tem")
	if j.segura("bebida"):
		if bebida != "":
			return Dados.t("acao_ja_tem_bebida")
		return Dados.t("acao_bebida_no_chef", {"bebida": MaquinaBebida.nome(str(j.segurando.get("sabor", ""))).to_lower()})
	if j.mao_vazia() or j.bandeja_com_espaco():
		if is_instance_valid(cozinheiro):
			return Dados.t("acao_chef_ocupado", {"nome": cozinheiro.nome()})
		if pede_pano():
			return Dados.t("acao_limpar_estacao")
		if preparo.is_empty():
			return Dados.t("acao_chef")
		return Dados.t("acao_chef_servir" if preparo.get("pronto", false) else "acao_chef_continuar", {"prato": Dados.nome_receita(preparo["receita"])})
	return Dados.t("acao_mao_cheia")


func interagir(j: Jogador) -> void:
	if j.segura("caixa"):
		var ing := j.caixa_para()
		if ing != "":
			j.usar_caixa(ing)
			Jogo.repor_estacao(ing)
			Progressao.ganhar("repor_estacao")
			Visuais.tocar("repor")
	elif j.segura("asinhas") and id_peca == PratosMundo.ESTACAO_PADRAO:
		if asinhas.is_empty():
			receber_asinhas(j.esvaziar_mao())
	elif j.segura("bebida"):
		if bebida == "":
			por_bebida(str(j.esvaziar_mao().get("sabor", "")))
			Visuais.tocar("repor")
	elif is_instance_valid(cozinheiro):
		return  # quem está fazendo é o contratado
	elif (j.mao_vazia() or j.bandeja_com_espaco()) and pede_pano():
		_passar_pano()
	elif j.mao_vazia() or j.bandeja_com_espaco():
		loja.abrir_chef(self)


# --- Resto de preparo no tampo ----------------------------------------------------------------------

const PEDE_PANO := 0.5  # daqui pra cima dá pra limpar quando ninguém está esperando prato daqui

var _restos: Node3D


func _sujou(v: float) -> void:
	suja = clampf(v, 0.0, 1.0)
	if has_meta("dados"):
		(get_meta("dados") as Dictionary)["suja"] = snappedf(suja, 0.01)  # vai pro save junto com o móvel
	if suja < 0.3:
		if _restos != null:
			_restos.queue_free()
			_restos = null
		return
	if _restos == null:
		_restos = ModelosPraia.peca("restos_bancada")
		_restos.position = Vector3(0, PRATO.y + 0.002, 0)
		add_child(_restos)
	_restos.scale = Vector3(0.55 + 0.5 * suja, 1.0, 0.55 + 0.5 * suja)


func pede_pano() -> bool:
	return preparo.is_empty() and (suja >= 1.0 or suja >= PEDE_PANO and not loja.tickets.any(func(p): return p is Pedido and PratosChef.estacao_da_receita(p.receita) == id_peca))


func _passar_pano() -> void:
	em_uso = true
	mostrar_cena(false)
	if _restos != null:
		_restos.visible = false  # quem mostra a sujeira agora é o minijogo
	var mini_limpar := MiniLimparBancada.new()
	mini_limpar.estacao = id_peca
	var t := TelaMini.new()
	t.loja = loja
	t.movel = self
	t.mini = mini_limpar
	t.ao_acabar = func(nota: String):
		if nota == "":
			return
		suja = 0.0
		Progressao.ganhar("limpar_bancada")
		Progressao.contar("limpezas")
		Missoes.contar("limpeza")
		for k in mini(mini_limpar.no_chao, 3):  # empurrou resto pro lado errado: foi pro chão da cozinha
			loja.sujar(global_position + global_basis.z * (0.65 + 0.2 * k) + global_basis.x * randf_range(-0.4, 0.4))
		Eventos.avisar(Dados.t("aviso_bancada_no_chao" if mini_limpar.no_chao > 0 else "aviso_bancada_limpa"), "info" if mini_limpar.no_chao > 0 else "bom")
	t.tree_exited.connect(func():
		mostrar_cena(true)
		if _restos != null:
			_restos.visible = true)
	loja.abrir_tela(t)


func receber_asinhas(item: Dictionary) -> void:
	for i in int(item.get("n", Pratos.ASINHAS_NO_BALDE)):
		asinhas.append(str(item.get("ponto", "ponto")))
	Visuais.tocar("repor")
	_desenhar()


func por_bebida(sabor: String) -> void:
	bebida = sabor
	if _bebida_visual != null:
		_bebida_visual.queue_free()
		_bebida_visual = null
	if bebida == "":
		return
	_bebida_visual = MaquinaBebida.copo(bebida)
	_bebida_visual.scale = Vector3.ONE * 0.75
	_bebida_visual.position = LUGAR_BEBIDA
	add_child(_bebida_visual)


## O contratado pode usar? Só se o jogador não estiver aqui nem tiver largado um prato no meio.
func livre_pra(f: Funcionario) -> bool:
	return cozinheiro == f or (preparo.is_empty() and not em_uso and not is_instance_valid(cozinheiro))


# --- Regras (tela, minijogos e testes) ------------------------------------------------------------

## Por que não dá pra começar essa receita ("" = dá).
func falta(id: String) -> String:
	if not Jogo.receita_disponivel(id):
		return Dados.t("chef_trancado")
	var quer := Pedido.contar(PratosChef.ingredientes(id))
	for ing in quer:
		if ing == "asinha":
			if asinhas.is_empty():
				return Dados.t("chef_falta_asinhas")
		elif int(Jogo.estoque_estacao.get(ing, 0)) < int(quer[ing]) and ing in _de_uma_vez(id):
			return Dados.t("chef_falta", {"ing": Dados.nome_ingrediente(ing).to_lower()})
		elif PratosMundo.tem(id) and int(Jogo.estoque_estacao.get(ing, 0)) <= 0 and not ing in PratosMundo.receita(id).get("tirar", []):
			return Dados.t("chef_falta", {"ing": Dados.nome_ingrediente(ing).to_lower()})
	return Dados.t("chef_falta_copo") if loja is LojaQuiosque and (loja as LojaQuiosque).copos.falta(id) else ""


## O que sai do estoque assim que começa (o que vai pro fogo ou pra tigela).
func _de_uma_vez(id: String) -> Array:
	if PratosMundo.tem(id):
		return PratosMundo.receita(id).get("base", [])
	match PratosChef.tipo_da_receita(id):
		"peixe":
			return ["tilapia"]
		"pf":
			return ["bife"]
		"bacon":
			return ["bacon"]
		"asinhas_molho":
			return ["molho_bbq_asinha"]
	return []


func comecar(id: String) -> bool:
	if not preparo.is_empty() or falta(id) != "":
		return false
	var tipo := PratosChef.tipo_da_receita(id)
	var quer := Pedido.contar(PratosChef.ingredientes(id))
	for ing in _de_uma_vez(id):
		Jogo.usar_da_estacao(ing, int(quer.get(ing, 1)))
	preparo = {"receita": id, "tipo": tipo, "passos": PratosChef.passos(tipo).duplicate(), "passo": 0, "montagem": [],
		"minis": [], "pontos": [], "arranjo": {}, "arte": {}, "pronto": false}
	if loja is LojaQuiosque:
		preparo["copo"] = (loja as LojaQuiosque).copos.pegar(id)
	if PratosMundo.tem(id):
		preparo["montagem"] = _de_uma_vez(id).duplicate()
	if tipo == "asinhas_molho":
		preparo["pontos"] = [_pior(asinhas)]
		for a in asinhas:
			preparo["montagem"].append("asinha")
		asinhas = []
	elif tipo == "bacon":
		preparo["tiras"] = []
		for k in int(quer["bacon"]):
			preparo["tiras"].append({"t": 0.0, "vel": [1.0, 0.72, 1.3, 0.86][k % 4], "fora": ""})
	_desenhar()
	return true


static func _pior(pontos: Array) -> String:
	for p in ["queimado", "cru", "morna"]:
		if pontos.has(p):
			return p
	return "ponto"


func passo_atual() -> String:
	if preparo.is_empty() or preparo["pronto"]:
		return ""
	return str(preparo["passos"][preparo["passo"]])


## O minijogo do passo terminou com essa nota ("" = o passo não dá nota).
func passar(nota: String) -> void:
	if passo_atual() == "":
		return
	if nota != "":
		preparo["minis"].append(nota)
		if nota == "perfeito":
			Jogo.contar("mira_perfeita")
	preparo["passo"] += 1
	if preparo["passo"] >= (preparo["passos"] as Array).size():
		preparo["pronto"] = true
		preparo["fogo"] = {}
		Visuais.tocar("sino_bancada", -6.0)
	_desenhar()


## Pega do estoque e põe no prato (panela ou prato raso).
func por(ing: String, lugar := Vector2.INF) -> bool:
	if not Jogo.usar_da_estacao(ing):
		return false
	preparo["montagem"].append(ing)
	guardar_lugar(ing, lugar)
	return true


func guardar_lugar(ing: String, lugar: Vector2) -> void:
	if lugar != Vector2.INF:
		preparo["arranjo"][ing] = [lugar.x, lugar.y]


func pode_servir() -> bool:
	return preparo.get("pronto", false)


func servir() -> Dictionary:
	if not pode_servir():
		return {}
	var p := preparo
	var lanche := {"tipo": "lanche", "chef": true, "prato": p["tipo"], "receita": p["receita"],
		"ingredientes": (p["montagem"] as Array).duplicate(), "arranjo": (p["arranjo"] as Dictionary).duplicate(),
		"arte": (p.get("arte", {}) as Dictionary).duplicate(true),
		"pontos_carne": (p["pontos"] as Array).duplicate(), "mira": (p["minis"] as Array).duplicate(),
		"fritas": "", "bebida": bebida, "extra": ""}
	match str(p.get("copo", "")):
		"vidro": lanche["vidro"] = true
		"descartavel": lanche["descartavel"] = true
	preparo = {}
	por_bebida("")
	_desenhar()
	var fresco := Pesca.gorjeta_do_prato(lanche["ingredientes"])
	if fresco > 1.0:
		lanche["gorjeta_mult"] = fresco
		lanche["fresco"] = true
	if lanche.has("vidro") and (loja as LojaQuiosque).copos.brilhando > 0:
		(loja as LojaQuiosque).copos.brilhando -= 1
		lanche["gorjeta_mult"] = float(lanche.get("gorjeta_mult", 1.0)) * CoposPraia.BRILHO
	Jogo.contar("pratos_chef")
	loja.usou_estacao(self)
	if PratosMundo.tem(p["receita"]):
		Jogo.contar("pratos_mundo")
	return lanche


func descartar() -> void:
	if loja is LojaQuiosque:
		(loja as LojaQuiosque).copos.devolver({"vidro": preparo.get("copo", "") == "vidro"})
	preparo = {}
	_desenhar()


# --- Fogo: continua com a tela fechada ------------------------------------------------------------

func tempo_lado() -> float:
	return PratosChef.cfg("grelha_lado", 6.0)


func margem_lado() -> float:
	return PratosChef.cfg("grelha_margem", 3.5)


func tempo_tira() -> float:
	return PratosChef.cfg("bacon_tempo", 7.0)


func margem_tira() -> float:
	return PratosChef.cfg("bacon_margem", 2.6)


## Ponto de um lado/tira com `t` segundos de fogo.
static func ponto_de(t: float, tempo: float, margem: float) -> String:
	return "queimado" if t > tempo + margem else ("ponto" if t >= tempo * 0.8 else "cru")


func ponto_do_fogo() -> String:
	var f: Dictionary = preparo.get("fogo", {})
	if f.is_empty():
		return ""
	return _pior((f["lados"] as Array).map(func(t): return ponto_de(t, tempo_lado(), margem_lado())))


func _process(delta: float) -> void:
	var aceso := false
	var f: Dictionary = preparo.get("fogo", {})
	if not f.is_empty():
		aceso = true
		f["lados"][f["baixo"]] += delta
	if passo_atual() == "crocante":
		for t in preparo.get("tiras", []):
			if t["fora"] == "":
				t["t"] += delta * t["vel"]
				aceso = true
	for t in preparo.get("fritura", {}).get("pecas", []):
		if not t["fora"]:
			t["lados"][t["baixo"]] += delta * float(t["vel"])
			aceso = true
	var cozendo: Dictionary = preparo.get("cozer", {})
	if not cozendo.is_empty():
		cozendo["t"] += delta
	var borbulha := passo_atual() in ["mexer", "concha"] or not cozendo.is_empty()
	_laco("_chiado", "bacon_fritando", aceso, delta)
	_laco("_borbulha", "sopa_borbulha", borbulha, delta)
	if not em_uso and aceso and Engine.get_process_frames() % 20 == 0:
		_desenhar()


## Som contínuo na boca do fogão, que sobe e desce sem degrau.
func _laco(campo: String, id: String, ligado: bool, delta: float) -> void:
	var p: AudioStreamPlayer3D = get(campo)
	if p == null:
		if not ligado:
			return
		p = AudioStreamPlayer3D.new()
		p.stream = Som.som(id)
		p.bus = Som.canal_de(id)
		p.unit_size = 3.0
		p.volume_db = Som.MUDO
		p.position = BOCA
		add_child(p)
		set(campo, p)
	Som.levar(p, -4.0 if ligado else Som.MUDO, delta, 40.0)


## Pro balão da cozinha (BalaoCozinha).
func unidades_balao() -> Array:
	var r: Array = []
	var f: Dictionary = preparo.get("fogo", {})
	if not f.is_empty():
		var lados: Array = f["lados"]
		var u := BalaoCozinha._simples(str(f["ing"]), float(lados[f["baixo"]]), tempo_lado(), margem_lado(), cor_no_fogo(str(f["ing"]), float(lados[1 - int(f["baixo"])]), tempo_lado(), margem_lado()))
		if u["estado"] == "pronto" and float(lados[1 - int(f["baixo"])]) < tempo_lado() * 0.8:
			u["estado"] = "virar"
			u["virar"] = true
		r.append(u)
	if passo_atual() == "crocante":
		for t in preparo["tiras"]:
			if t["fora"] == "":
				r.append(BalaoCozinha._simples("bacon", t["t"], tempo_tira(), margem_tira(), cor_no_fogo("bacon", t["t"], tempo_tira(), margem_tira())))
	var fr: Dictionary = preparo.get("fritura", {})
	for t in fr.get("pecas", []):
		if not t["fora"]:
			var tb := float(t["lados"][t["baixo"]])
			var u := BalaoCozinha._simples(preparo["receita"], tb, fr["tempo"], fr["margem"], cor_no_fogo("", tb, fr["tempo"], fr["margem"]))
			if fr["vira"] and int(t["baixo"]) == 0 and u["estado"] == "pronto":
				u["estado"] = "virar"
				u["virar"] = true
			r.append(u)
	var cz: Dictionary = preparo.get("cozer", {})
	if not cz.is_empty() and float(cz.get("tempo", 0.0)) > 0.0:
		r.append(BalaoCozinha._simples(preparo["receita"], cz["t"], cz["tempo"], cz["margem"], Color("#EFCF76")))
	if passo_atual() in ["mexer", "concha"]:
		var frac := clampf(float(preparo.get("mexido", 0.0)), 0.0, 1.0)
		r.append({"ing": "sopa", "cor": PratosChef.cor_caldo(preparo["receita"]), "frac": frac, "estado": "pronto" if frac >= 1.0 else "preparando"})
	return r


static func cor_no_fogo(ing: String, t: float, tempo: float, margem: float) -> Color:
	var cores: Array = {"tilapia": [Color("#F1D6C4"), Color("#D99A4E")], "bife": [Color("#B4473F"), Color("#6E3F26")],
		"bacon": [Color("#E39A8C"), Color("#A8452B")]}.get(ing, [Color("#E0B0A0"), Color("#A0622D")])
	var c: Color = (cores[0] as Color).lerp(cores[1], clampf(t / tempo, 0.0, 1.0))
	return c.lerp(Color("#2E2018"), clampf((t - tempo) / margem, 0.0, 1.0) * 0.9)


# --- Desenho parado (com a tela fechada) ----------------------------------------------------------

func _desenhar() -> void:
	if _cena != null:
		_cena.queue_free()
	_cena = Node3D.new()
	_cena.visible = not em_uso
	add_child(_cena)
	if _espera_visual != null:
		_espera_visual.queue_free()
		_espera_visual = null
	if not asinhas.is_empty():
		_espera_visual = Pratos.porcao_asinhas(asinhas.size(), asinhas[0])
		_espera_visual.position = LUGAR_ASINHAS
		add_child(_espera_visual)
	if preparo.is_empty():
		_cena.add_child(utensilio())
		return
	var tipo: String = preparo["tipo"]
	if PratosMundo.tem(tipo):
		_desenhar_mundo()
		return
	if preparo["pronto"]:
		var v := PratosChef.visual(como_lanche())
		v.scale = Vector3.ONE / PratosChef.ESCALA
		v.position = PRATO
		_cena.add_child(v)
		_cena.add_child(_no_fogao("panela_funda" if tipo == "sopa" else "frigideira_grande"))
		return
	if tipo == "sopa":
		_cena.add_child(panela(preparo["receita"], montagem))
	else:
		_cena.add_child(_no_fogao("frigideira_grande"))
		var f: Dictionary = preparo.get("fogo", {})
		if not f.is_empty():
			var c := comida_no_fogo(f)
			c.position = BOCA + Vector3(0, 0.013, 0)
			_cena.add_child(c)
		for k in (preparo.get("tiras", []) as Array).size():
			if preparo["tiras"][k]["fora"] == "":
				var b := PratosChef.modelo("bacon", modelo_do_tempo(preparo["tiras"][k]["t"], tempo_tira(), margem_tira()))
				b.position = BOCA + lugar_tira(k)
				_cena.add_child(b)
	if tipo != "sopa":
		var l := PratosChef.louca(tipo)
		l.position = PRATO
		_cena.add_child(l)


## O que mora na boca desta estação.
func utensilio() -> Node3D:
	var u := str(UTENSILIO.get(id_peca, "frigideira_grande"))
	return Node3D.new() if u == "" else _no_fogao(u)


func _desenhar_mundo() -> void:
	if preparo["pronto"]:
		var v := PratosChef.visual(como_lanche())
		v.scale = Vector3.ONE / PratosChef.ESCALA
		v.position = PRATO
		_cena.add_child(v)
		_cena.add_child(utensilio())
		return
	var fr: Dictionary = preparo.get("fritura", {})
	if fr.is_empty():
		_cena.add_child(utensilio())
	else:
		_cena.add_child(MiniFritar.vasilha(fr))
		for k in fr["pecas"].size():
			if not fr["pecas"][k]["fora"]:
				var c := MiniFritar.modelo_peca(fr, k)
				c.position = BOCA + MiniFritar.lugar_no_fogo(fr, k)
				_cena.add_child(c)
	var l := PratosChef.louca(preparo["tipo"])
	l.position = PRATO
	_cena.add_child(l)


func mostrar_cena(sim: bool) -> void:
	em_uso = not sim
	_desenhar()


func como_lanche() -> Dictionary:
	return {"prato": preparo["tipo"], "receita": preparo["receita"], "ingredientes": montagem, "arranjo": preparo["arranjo"], "pontos_carne": preparo["pontos"],
		"arte": preparo.get("arte", {}), "em_preparo": not preparo["pronto"]}


static func _no_fogao(id: String) -> Node3D:
	var v := Visuais.modelo("loja", id, "lanchonete", Vector3(0.36, 0.1, 0.36), {"forma": "cilindro", "cor": Color("#4A4F55")})
	v.position = BOCA
	return v


static func panela(receita: String, ings: Array) -> Node3D:
	var raiz := Node3D.new()
	raiz.add_child(_no_fogao("panela_funda"))
	var c := PratosChef.caldo(receita, ings, 0.168, 0.9) if not ings.is_empty() else PratosChef._disco(0.168, Color("#E9DDBB"))
	c.name = "Caldo"
	c.position = BOCA + Vector3(0, 0.13, 0)
	raiz.add_child(c)
	return raiz


static func modelo_do_tempo(t: float, tempo: float, margem: float) -> String:
	return "queimado" if t > tempo + margem else ("pronto" if t >= tempo * 0.8 else "cru")


## Peixe ou bife na frigideira: aparece o lado de cima (o que já foi virado).
func comida_no_fogo(f: Dictionary) -> Node3D:
	return PratosChef.modelo(str(f["ing"]), modelo_do_tempo(float(f["lados"][1 - int(f["baixo"])]), tempo_lado(), margem_lado()))


static func lugar_tira(k: int) -> Vector3:
	return Vector3(0.0, 0.013, -0.075 + 0.05 * k)
