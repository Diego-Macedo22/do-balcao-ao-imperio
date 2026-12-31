class_name GolpeBigode
extends Node3D
## O grande golpe do Seu Bigode: raro, avisado dois dias antes (o papel que ele deixa cair) e sempre com jeito de ganhar.
##   toupeira  ele cavou até a sua loja: sai de um monte de terra, some, sai de outro. Três toques (ou vassouradas) e acabou;
##   barraca   montou uma barraca na sua porta: ganhe dele no ditado (completar do jeito certo) ou desmonte tudo;
##   caixas    cinco presentes sem remetente, ele dentro de um (o que treme e espirra).
## Quem leu o papel ("prevenido") tem vida mais fácil. Se o tempo acaba, ele leva a melhor: um pouco de terra no chão, um boato ou uma
## receita copiada. Nada aqui segura o dia: fechar a loja encerra o golpe, e ninguém tropeça em nada (só a mira do jogador enxerga).

var id := ""
var loja: Loja
var prevenido := false
var _acabou := false  # o Vigia pergunta a todo mundo de Seguranca.gente
var _ficha: Dictionary
var _t := 0.0
var _lugares: Array[Vector3] = []
var _alvos: Array = []  # AlvoBigode: buracos, presentes, a barraca
var _ele: AlvoBigode  # onde ele está
var _balao: Label3D
var _fala_em := 2.0
var _feito := 0  # acertos, pancadas na barraca
var _qual := -1  # o buraco (ou o presente) dele
var _passo := "some"
var _passo_t := 0.0
var _terra := 0
var _rodada := 0
var _certas := 0
var _ordem: Array = []
var _espera_duelo := 0.0


static func comecar(p_loja: Loja, p_id: String) -> GolpeBigode:
	var g := GolpeBigode.new()
	g.name = "GolpeBigode"
	g.loja = p_loja
	g.id = p_id if (Bigode.cfg()["golpes"] as Dictionary).has(p_id) else "toupeira"
	g._ficha = Bigode.cfg()["golpes"][g.id]
	var m := Bigode.memoria()
	g.prevenido = bool((m["golpe"] as Dictionary).get("prevenido", false)) and str(m["golpe"].get("id", "")) == g.id
	m["golpe"] = {}
	m["golpe_id"] = g.id
	m["golpe_ultimo"] = Jogo.dia
	AgendaBigode.veio("g:" + g.id)
	p_loja.add_child(g)
	g._montar()
	Eventos.avisar(Dados.t("bg_g_%s_aviso" % g.id), "ruim")
	Acontecimentos.registrar("bigode_golpe", {"golpe": g.id})
	Visuais.tocar("resmungo_grave", 0.0)
	return g


func mult() -> float:
	return 1.0 if _acabou else float(_ficha["mult"])


func _montar() -> void:
	_balao = Label3D.new()
	_balao.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_balao.pixel_size = 0.004
	_balao.font_size = Tema.tamanho(34)
	_balao.outline_size = 12
	_balao.width = 480
	_balao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_balao.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_balao)
	match id:
		"toupeira":
			_espalhar(int(_ficha["buracos"]))
			for p in _lugares:
				var m := AlvoBigode.criar(self, p, Vector3(1.0, 0.3, 0.9), "no_monte")
				_alvos.append(m)
			_ele = AlvoBigode.criar(self, _lugares[0], Vector3(0.9, 1.3, 0.9), "", true)
			_ele.no_buraco()
			_passo_t = 1.6
		"barraca":
			var p: Vector3 = loja.porta_entrada
			var onde := loja.ponto_livre_perto(Vector3(p.x + 1.75, p.y, minf(p.z + 2.1, loja.nascer.z - 0.4)))
			_ele = AlvoBigode.criar(self, onde - Vector3(0, 0, 0.45), Vector3(0.8, 1.7, 0.6), "", true)
			_ele.virar(PI)  # de frente pra rua, de costas pra você
			var b := AlvoBigode.criar(self, onde, Vector3(1.9, 1.0, 0.8), "no_barraca")
			b.add_to_group(Golpe.LANCAVEL)
			b.set_meta("lancavel", "leve")
			b.set_meta("folga", 0.8)
			_alvos.append(b)
			_ordem = range(1, int(Bigode.cfg()["ditados"]) + 1)
			_ordem.shuffle()
		"caixas":
			_espalhar(int(_ficha["quantas"]))
			_qual = randi() % _lugares.size()
			for i in _lugares.size():
				var c := AlvoBigode.criar(self, _lugares[i], Vector3(0.95, 1.05, 0.95), "no_presente" if i % 2 == 0 else "no_presente2")
				_alvos.append(c)
			_ele = _alvos[_qual]
			if prevenido:  # quem leu o plano sabe o que procurar: a ponta do bigode ficou pra fora
				var b := CoisasBigode.fazer("assinatura")
				b.position = Vector3(0, 0.5, 0.48)
				_ele.add_child(b)
	for a: AlvoBigode in _alvos:
		Efeitos.poeira(loja, a.global_position + Vector3(0, 0.3, 0))


## Pontos livres do salão, longe um do outro e da frente da porta.
func _espalhar(n: int) -> void:
	var base: Vector3 = loja.ponto_pedido
	for tenta in 60:
		if _lugares.size() >= n:
			break
		var p := loja.ponto_livre_perto(base + loja.frente_balcao * randf_range(1.2, 5.0) + Vector3(randf_range(-3.4, 3.4), 0, randf_range(-0.5, 0.5)))
		var longe := 1.5 if tenta < 40 else 0.9
		if loja.retangulo_lote().grow(-0.5).has_point(Vector2(p.x, p.z)) and _lugares.all(func(q): return q.distance_to(p) > longe) \
				and p.distance_to(loja.porta_entrada) > 1.4:
			_lugares.append(p)
	while _lugares.size() < 2:
		_lugares.append(loja.ponto_livre_perto(base + loja.frente_balcao * (1.5 + _lugares.size() * 1.2)))


func _process(delta: float) -> void:
	if _acabou:
		return
	_t += delta
	_espera_duelo -= delta
	_fala_em -= delta
	if _fala_em <= 0.0 and (id != "toupeira" or _passo == "fora"):
		_fala_em = 4.6 if not (id == "caixas" and prevenido) else 2.6
		falar(Dados.t("bg_g_%s_f%d" % [id, 1 + randi() % 3]))
		if id == "caixas":
			Visuais.tocar_em("resmungo_surpreso", _ele.global_position, 0.0, 1.2)
	match id:
		"toupeira": _cavar(delta)
		"caixas":
			if not Acesso.calma:  # treme de tempos em tempos: é ele
				_ele.tremer(maxf(sin(_t * 1.6), 0.0) * 0.05)
	if _t > float(_ficha["dura"]):
		_fugiu()


func falar(texto: String) -> void:
	_balao.text = texto
	_balao.global_position = _ele.global_position + Vector3(0, 1.5 if id != "barraca" else 2.7, 0)
	_balao.set_meta("ate", _t + 3.4)
	get_tree().create_timer(3.4).timeout.connect(_calar)


func _calar() -> void:
	if float(_balao.get_meta("ate", 0.0)) <= _t + 0.1:
		_balao.text = ""


# --- Toupeira -------------------------------------------------------------------------------------

func _cavar(delta: float) -> void:
	_passo_t -= delta
	match _passo:
		"some":
			if _qual >= 0 and _passo_t < 0.7 and not Acesso.calma:
				(_alvos[_qual] as AlvoBigode).tremer(0.05)  # o monte se mexe antes: dá tempo de chegar
			if _passo_t <= 0.0:
				if _qual < 0:
					_escolher_buraco()
				_passo = "fora"
				_passo_t = maxf(float(_ficha["fora"]) - 0.4 * _feito, 2.2) + (0.8 if prevenido else 0.0)
				_ele.global_position = _lugares[_qual]
				_ele.virar(atan2(_ele.global_position.x - loja.jogador.global_position.x, _ele.global_position.z - loja.jogador.global_position.z))
				_ele.subir(true)
				_fala_em = 0.2
				Visuais.tocar_em("puf", _ele.global_position, 0.0, 0.8)
				Efeitos.poeira(loja, _ele.global_position + Vector3(0, 0.4, 0))
		"fora":
			if _passo_t <= 0.0:
				if _terra < 2:  # escapou desta: joga terra no chão (dá pra varrer)
					_terra += 1
					loja.sujar(loja.ponto_livre_perto(_ele.global_position + Vector3(randf_range(-0.8, 0.8), 0, 0.8)))
				_mergulhar()


func _escolher_buraco() -> void:
	var antes := _qual
	while _qual == antes and _lugares.size() > 1 or _qual < 0:
		_qual = randi() % _lugares.size()


func _mergulhar() -> void:
	_ele.subir(false)
	_passo = "some"
	_passo_t = float(_ficha["some"]) + 0.5
	_escolher_buraco()


# --- O que o jogador faz (AlvoBigode chama) -------------------------------------------------------

func texto_de(a: AlvoBigode) -> String:
	if _acabou:
		return ""
	match id:
		"toupeira": return Dados.t("bg_g_toupeira_acao") if a == _ele and _passo == "fora" else ""
		"caixas": return Dados.t("bg_g_caixas_acao")
	if a == _ele:
		return Dados.t("bg_g_barraca_acao") if _espera_duelo <= 0.0 else ""
	return Dados.t("bg_g_barraca_bater") + "  %d/%d" % [_feito, int(_ficha["pancadas"])]


func mexeu(a: AlvoBigode, quem: Node, com_forca := false) -> void:
	if _acabou or not quem is Jogador:
		return
	match id:
		"toupeira":
			if a == _ele and _passo == "fora":
				_acertou()
		"caixas":
			_abrir(a)
		"barraca":
			if a == _ele and not com_forca:
				_duelo()
			else:
				_feito += 1
				a.tremer(0.12)
				Visuais.tocar_em("bola_quica", a.global_position, 2.0, 0.7)
				Efeitos.poeira(loja, a.global_position + Vector3(0, 1.0, 0.3))
				if _feito >= int(_ficha["pancadas"]):
					_venceu()
				else:
					falar(Dados.t("bg_g_barraca_ai"))
					_fala_em = 4.0


func _acertou() -> void:
	_feito += 1
	Efeitos.rajada(loja, _ele.global_position + Vector3(0, 1.0, 0), Color("#FFD94A"), 10, 0.09, 1.8, -2.0, 0.6)
	Visuais.tocar_em("vassoura_lancou", _ele.global_position, 0.0, 1.1)
	falar(Dados.t("bg_g_toupeira_ai" if _feito == 1 else "bg_ai_%d" % (1 + randi() % 4)))
	_fala_em = 9.0
	if _feito >= int(_ficha["acertos"]) - (1 if prevenido else 0):
		_venceu()
	else:
		_mergulhar()


func _abrir(a: AlvoBigode) -> void:
	if a == _ele:
		_venceu()
		return
	_alvos.erase(a)
	Efeitos.rajada(loja, a.global_position + Vector3(0, 0.8, 0), [Color("#E77A9B"), Color("#F2C04A"), Color("#7CC7E0")].pick_random(), 18, 0.08, 2.6, -4.0, 1.2)
	Visuais.tocar_em("puf", a.global_position, 0.0, 1.2)
	Eventos.avisar(Dados.t("bg_g_caixa_nada_%d" % (1 + randi() % 3)), "")
	a.queue_free()


# --- Duelo de ditados -----------------------------------------------------------------------------

## Ele diz errado, você completa. Duas certas de três (uma, pra quem leu o plano). Perdeu? Daqui a pouco dá pra tentar de novo.
func _duelo() -> void:
	_rodada = 0
	_certas = 0
	_rodar()


func _rodar() -> void:
	if _acabou:
		return
	var k: int = _ordem[_rodada % _ordem.size()]
	var ops := [1, 2, 3]
	ops.shuffle()
	var lista := []
	for r: int in ops:
		lista.append({"t": Dados.t("bg_dit_%d_r%d" % [k, r]), "f": _respondeu.bind(r == 1)})
	TelaBigode.abrir(loja, Dados.t("bg_dit_%d" % k) + "\n" + Dados.t("bg_duelo_pede"), lista, Dados.t("bg_duelo_titulo", {"n": _rodada + 1}), _desistiu)


func _respondeu(certo: bool) -> void:
	if _acabou:
		return
	_rodada += 1
	_certas += int(certo)
	Visuais.tocar("comemoracao" if certo else "resmungo_feliz", -4.0)
	falar(Dados.t("bg_duelo_%s_%d" % ["certo" if certo else "errado", 1 + randi() % 2]))
	_fala_em = 6.0
	if _certas >= (1 if prevenido else 2):
		JeitoBigode.plateia_ri(loja, global_position + _ele.position)
		_venceu()
	elif _rodada < 3:
		get_tree().create_timer(1.3).timeout.connect(_rodar)
	else:
		_desistiu()


func _desistiu() -> void:
	if _acabou:
		return
	_ordem.append_array(_ordem.slice(0, 3))  # da próxima vez, outros ditados
	_ordem = _ordem.slice(3)
	_espera_duelo = 9.0
	falar(Dados.t("bg_duelo_perdeu"))
	_fala_em = 6.0


# --- Como acaba -----------------------------------------------------------------------------------

func _venceu() -> void:
	_acabou = true
	var onde := _ele.global_position
	var p := loja.ponto_livre_perto(onde)
	JeitoBigode.premiar(loja, id, onde)
	PontaBigode.fugir(loja, p, Dados.t("bg_g_%s_ai" % id if id == "caixas" else "bg_foge_%d" % (1 + randi() % 3)))
	_desmontar()


## O tempo dele acabou e ninguém pegou: leva a melhor, sem estrago que não tenha conserto.
func _fugiu() -> void:
	_acabou = true
	var m := Bigode.memoria()
	m["venceu"] = Jogo.dia
	var r := Bigode.melhor_receita() if id == "caixas" else ""
	if r != "":
		(m["copias"] as Array).append({"receita": r, "ate": Jogo.dia + int(Bigode.cfg()["copia"]["dias"])})
		Acontecimentos.registrar("receita_copiada", {"receita": r})
		if loja.rival != null:
			loja.rival.atualizar()
	elif id != "toupeira":
		m["boato_ate"] = Jogo.dia + 1
	Eventos.avisar(Dados.t("bg_g_%s_fugiu" % id), "ruim")
	if r != "":
		Eventos.avisar(Dados.t("big_aviso_copiou", {"receita": Dados.nome_receita(r)}), "ruim")
	_desmontar()


func _desmontar() -> void:
	for a in _alvos + [_ele]:
		if is_instance_valid(a):
			Efeitos.poeira(loja, a.global_position + Vector3(0, 0.3, 0))
	queue_free()


## A loja fechou, ou o jogador viajou: ele recolhe tudo e promete voltar (sem prêmio e sem prejuízo).
func desfazer() -> void:
	_acabou = true
	queue_free()
