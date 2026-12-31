class_name PontaBigode
extends Intruso
## Uma aparição curta do Seu Bigode, sem disfarce e sem prejuízo: espia de binóculo, anota os preços, mede a sua fachada, canta um
## jingle, larga panfleto... Fala, espera uma resposta e vai embora. Qual, onde e quando: AgendaBigode e data/bigode.json (pontas).
## Dá pra conversar (três jeitos: na boa, na piada, botar pra correr), devolver os panfletos que ele deixou outro dia ou, se a paciência
## acabou, usar a vassoura. Também é ele fugindo depois de um golpe (`fugir`).

var id := ""
var _ficha: Dictionary
var _seg: Seguranca
var _coisa: MeshInstance3D
var _lado_loja := 1.0
var _cena := 0.0  # s em cena
var _fala_em := 1.2
var _falou := 0
var _conversou := false
var _chegou := false


static func entrar(p_loja: Loja, p_id := "") -> PontaBigode:
	var b := PontaBigode.new()
	b.name = "SeuBigode"
	b.id = p_id if (Bigode.cfg()["pontas"] as Dictionary).has(p_id) else AgendaBigode.escolher_ponta()
	b._ficha = Bigode.cfg()["pontas"][b.id]
	b._seg = p_loja.seguranca
	b._lado_loja = [-1.0, 1.0].pick_random()
	p_loja.add_child(b)
	b.montar(p_loja, "seu_bigode")
	b.anda = float(Bigode.cfg()["anda"])
	b.corre = float(Bigode.cfg()["corre"])
	b._pegar_coisa(str(b._ficha.get("coisa", "")))
	b.global_position = p_loja.nascer + Vector3(b._lado_loja * 7.0, 0, 0)
	if int(Bigode.memoria()["apanhou"]) == Jogo.dia - 1 and str(b._ficha.get("coisa", "")) != "saco":
		b._na_cabeca("capacete")  # ele aprende
	AgendaBigode.veio(b.id)
	b.ir(b._lugar())
	return b


## Aparece já correndo (saiu do buraco, da barraca, do presente).
static func fugir(p_loja: Loja, onde: Vector3, texto: String) -> PontaBigode:
	var b := PontaBigode.new()
	b.name = "SeuBigode"
	b.id = "fuga"
	b._seg = p_loja.seguranca
	b._conversou = true
	p_loja.add_child(b)
	b.montar(p_loja, "seu_bigode")
	b.corre = float(Bigode.cfg()["corre"])
	b.global_position = onde
	JeitoBigode.torto(b._corpo)
	b.sair(true)
	b.falar(texto, 4.0, "bravo")
	p_loja.seguranca.gente.append(b)
	return b


func mult() -> float:
	return float(_ficha.get("mult", 1.0)) if estado == "cena" else 1.0


func _pegar_coisa(c: String) -> void:
	if c == "":
		return
	if c == "saco":
		_na_cabeca(c)
		return
	_coisa = CoisasBigode.fazer(c)
	add_child(_coisa)


func _na_cabeca(c: String) -> void:
	var n := Figurino.na_cabeca(_corpo)
	if n != null:
		n.add_child(CoisasBigode.fazer(c))


## Onde a cena acontece: sempre à vista da porta e fora do caminho dela.
func _lugar() -> Vector3:
	var p: Vector3 = loja.porta_entrada
	var z := minf(p.z + 2.4, loja.nascer.z)
	match str(_ficha["onde"]):
		"janela": return loja.ponto_livre_perto(Vector3(p.x + _lado_loja * 2.8, p.y, minf(p.z + 1.5, z)))
		"fachada", "vaivem": return loja.ponto_livre_perto(Vector3(p.x + _lado_loja * 3.2, p.y, minf(p.z + 1.7, z)))
		"passa": return Vector3(p.x - _lado_loja * 6.0, loja.nascer.y, loja.nascer.z)
		"dentro": return loja.ponto_livre_perto(loja.ponto_pedido + loja.frente_balcao * 2.8 + Vector3(_lado_loja * 1.5, 0, 0))
	return loja.ponto_livre_perto(Vector3(p.x + _lado_loja * 1.9, p.y, z))


func pensar(delta: float) -> void:
	match estado:
		"entrando":
			if str(_ficha["onde"]) == "passa" and not _chegou and absf(global_position.x - loja.porta_entrada.x) < 5.0:
				_comecar()
			if chegou():
				if str(_ficha["onde"]) == "passa":
					sair(false)
				else:
					_comecar()
					mudar("cena")
			elif _chegou:
				_falas(delta)
		"cena":
			_cena += delta
			_falas(delta)
			_fazer(delta)
			if _cena > float(_ficha["dura"]):
				_acabar()


## Entrou em cena: quem está longe fica sabendo o que ele está fazendo.
func _comecar() -> void:
	if _chegou:
		return
	_chegou = true
	Eventos.avisar(Dados.t("bg_p_%s_aviso" % id), "")
	Visuais.tocar_em("resmungo_grave", global_position, 0.0)
	Acontecimentos.registrar("bigode_selfie" if id == "selfie" else "bigode_ponta", {"ponta": id})
	var agrada := float(_ficha.get("agrada", 0.0))
	if agrada > 0.0:
		for c in loja.clientes:
			if is_instance_valid(c):
				c.paciencia = minf(c.paciencia + c.paciencia_max * agrada, c.paciencia_max)
		if id == "coxinha":
			for f in Jogo.funcionarios:
				f["felicidade"] = minf(Carreira.felicidade(f) + 3.0, 100.0)


## A primeira é do que ele está fazendo; depois ele mistura com o que lembra, com a loja e com ditado errado.
func _falas(delta: float) -> void:
	_fala_em -= delta
	if _fala_em > 0.0:
		return
	_fala_em = 5.2
	var t := AgendaBigode.fala() if _falou % 2 == 1 else Dados.t("bg_p_%s_%d" % [id, 1 + (_falou / 2 + Jogo.dia) % 3])
	_falou += 1
	falar(t, 4.4, "grave" if _falou % 2 == 0 else "")


func _fazer(delta: float) -> void:
	var p: Vector3 = loja.porta_entrada
	var j := loja.jogador
	if j.global_position.distance_to(global_position) < 2.6:
		olhar_pra(j.global_position, delta)  # viu você
		return
	match str(_ficha["onde"]):
		"vaivem", "fachada":
			if chegou():
				_lado_loja = -_lado_loja
				ir(loja.ponto_livre_perto(Vector3(p.x + _lado_loja * 3.2, p.y, global_position.z)))
		"dentro":
			olhar_pra(loja.ponto_pedido, delta)
		_:
			olhar_pra(Vector3(p.x, p.y, p.z - 3.0), delta)
	if _coisa != null and not Acesso.calma and chegou():
		_coisa.position.y = sin(_t * 2.2) * 0.015


func _acabar() -> void:
	if _acabou or estado in ["saindo", "fugindo"]:
		return
	if _ficha.has("deixa"):
		EstragoBigode.por(loja, str(_ficha["deixa"]))
		if is_instance_valid(_coisa):
			_coisa.queue_free()
	sair(false)


# --- Conversar ------------------------------------------------------------------------------------

func acao(j: Jogador) -> String:
	if _acabou or _conversou or tonto > 0.0 or not ao_alcance(j, 2.6) or estado in ["saindo", "fugindo"]:
		return ""
	return Dados.t("bg_acao_devolver" if int(Bigode.memoria()["panfletos"]) > 0 else "bg_acao_falar")


func interagir(j: Jogador) -> void:
	if acao(j) == "":
		return
	if int(Bigode.memoria()["panfletos"]) > 0:
		_devolver()
		return
	olhar_pra(j.global_position)
	var f := "vergonha" if AgendaBigode.com_vergonha() else AgendaBigode.fase()
	var n := int(Bigode.cfg()["conversas"][f])
	var m := Bigode.memoria()
	var k := 1 + int((m["vezes"] as Dictionary).get("c:" + f, randi() % n)) % n  # uma de cada vez, sem repetir até acabarem
	m["vezes"]["c:" + f] = k
	var base := "bg_c_%s_%d" % [f, k]
	var ops := []
	for x: String in ["a", "b", "c"]:
		ops.append({"t": Dados.t(base + "_" + x), "nota": Dados.t("bg_op_" + x), "f": responder.bind(base, x)})
	TelaBigode.abrir(loja, Dados.t(base), ops)


## a = na boa (respeito), b = piada (a fila ri), c = bota pra correr. Nenhuma é errada.
func responder(base: String, x: String) -> void:
	if _acabou or _conversou:
		return
	_conversou = true
	var m := Bigode.memoria()
	Progressao.ganhar("bigode_reagiu")
	Jogo.contar("bigode_conversas", 1)
	match x:
		"a":
			if int(m.get("gentil", 0)) != Jogo.dia:
				m["gentil"] = Jogo.dia
				AgendaBigode.respeitar(1)
			Visuais.animar(_corpo, "parado")
		"b":
			JeitoBigode.plateia_ri(loja, global_position)
	falar(Dados.t(base + "_" + x + "r"), 4.6, "bravo" if x == "c" else ("surpreso" if x == "a" else "grave"))
	if x == "c":
		sair(true)
		return
	mudar("cena")
	_cena = maxf(_cena, float(_ficha["dura"]) - 3.6)  # engole a resposta e vai
	_fala_em = 99.0


## Os panfletos que você guardou, de volta pro dono.
func _devolver() -> void:
	_conversou = true
	var m := Bigode.memoria()
	m["panfletos"] = 0
	Efeitos.rajada(loja, global_position + Vector3(0, 1.7, 0), CoisasBigode.PAPEL, 22, 0.13, 2.4, -3.0, 1.4)
	Visuais.tocar_em("embrulhar", global_position, 2.0)
	falar(Dados.t("bg_devolveu_%d" % (1 + randi() % 2)), 4.0, "surpreso")
	Eventos.avisar(Dados.t("bg_aviso_devolveu"), "bom")
	Progressao.ganhar("bigode_reagiu")
	AgendaBigode.respeitar(1)
	JeitoBigode.plateia_ri(loja, global_position)
	sair(true)
	_t = 0.0


# --- Apanhar --------------------------------------------------------------------------------------

func apanhou(_item: Dictionary, _forca: float, quem: Node) -> void:
	_conversou = true
	if is_instance_valid(_coisa):
		_coisa.queue_free()  # larga o que tinha na mão
		Efeitos.poeira(loja, global_position + Vector3(0, 0.6, 0))
	JeitoBigode.apanhou(self, quem)


func _acordar() -> void:
	super()
	if not estado in ["saindo", "fugindo"]:
		sair(true)
		falar(Dados.t("bg_foge_%d" % (1 + randi() % 3)), 3.4, "bravo")
	correndo = true


func desfazer() -> void:
	_acabou = true
	queue_free()
