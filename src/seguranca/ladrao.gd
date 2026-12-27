class_name Ladrao
extends Intruso
## Entra como freguês, dá uma volta olhando as coisas, espera ninguém reparar, pega, esconde e sai de fininho. Quem repara tem o que
## fazer em cada passo:
##   rondando/espiando: puxar conversa ("Posso ajudar?") deixa ele sem graça, e ele costuma desistir;
##   com a coisa na mão: gritar, correr atrás e segurar; uma pancada (arremesso, taco, vassoura) derruba o que ele leva;
##   na rua: dá pra perseguir até a esquina. Passou dela, escapou.

const TEMPO_PEGAR := 1.3

var persona := ""
var cfg := {}
var saque := {}
var alvo := {}
var suspeita := 0.0  # 0 a 1: quanto ele acha que estão de olho
var gravado := false  # uma câmera viu
var descoberto := false
var avisado := false  # já conversaram com ele
var _voltas := 0
var _na_mao: Node3D
var _seg: Seguranca


static func entrar(loja: Loja, p_persona: String) -> Ladrao:
	var l := Ladrao.new()
	l.persona = p_persona
	l.cfg = (Seguranca.cfg()["ladroes"] as Dictionary)[p_persona]
	l.name = "Ladrao"
	l._seg = loja.seguranca
	loja.add_child(l)
	l.montar(loja, str(l.cfg["modelo"]), str(l.cfg["gorro"]))
	l.anda = float(l.cfg["anda"])
	l.corre = float(l.cfg["corre"])
	l.global_position = loja.nascer + Vector3([-5.0, 5.0].pick_random(), 0, 0)
	l._voltas = 2 + randi() % 3
	l.ir(loja.ponto_livre_perto(loja.porta_entrada + Vector3(0, 0, -1.6)))
	return l


func nome() -> String:
	return Dados.t("seg_ladrao_" + persona)


func pensar(delta: float) -> void:
	_olhar_em_volta(delta)
	match estado:
		"entrando":
			if chegou():
				mudar("rondando")
				_passear()
		"rondando":
			if not chegou():
				return
			# parado olhando a prateleira: a cabeça vai de um lado pro outro
			_corpo.rotation.y = sin(_t * 2.4) * 0.7
			if _t < 2.2:
				return
			_corpo.rotation.y = 0.0
			_voltas -= 1
			if suspeita > float(cfg["calma"]):
				_desistir()
			elif _voltas <= 0:
				_escolher()
			else:
				_passear()
		"indo_pegar":
			if not is_instance_valid(alvo.get("no")):
				_escolher()
			elif chegou():
				mudar("espiando")
		"espiando":  # do lado da coisa, esperando ninguém olhar
			olhar_pra(alvo["pos"], delta)
			_corpo.rotation.y = sin(_t * 3.2) * 0.9
			if not is_instance_valid(alvo.get("no")):
				_corpo.rotation.y = 0.0
				_escolher()
			elif not _seg.olhando_pra(self):
				if _t > 0.9:
					_corpo.rotation.y = 0.0
					mudar("pegando")
			elif _t > 7.0:
				_corpo.rotation.y = 0.0
				_desistir()
		"pegando":
			olhar_pra(alvo["pos"], delta)
			Visuais.animar(_corpo, "pegando")
			if _t >= TEMPO_PEGAR:
				_pegou()
		"de_fininho":
			if descoberto:
				return
			if _seg.passou_na_antena(self):
				_seg.tocar_alarme(global_position, self)
				descobrir()
			elif chegou():
				_ganhou_a_rua()


func _passear() -> void:
	mudar("rondando")
	var lista := Saque.alvos(loja).filter(func(a): return dentro_da_area(a["pos"]))
	var p: Vector3
	if not lista.is_empty() and randf() < 0.75:
		p = (lista.pick_random()["pos"] as Vector3)
	else:
		p = loja.ponto_pedido + loja.frente_balcao * randf_range(1.6, 4.5) + Vector3(randf_range(-3, 3), 0, 0)
	ir(loja.ponto_livre_perto(Vector3(p.x, loja.chao_em(p), p.z)))


func dentro_da_area(p: Vector3) -> bool:
	return loja.retangulo_lote().grow(3.5).has_point(Vector2(p.x, p.z))


## O que ele mais gosta, do que está à mostra e ninguém está em cima.
func _escolher() -> void:
	var gosta: Array = cfg["gosta"]
	var melhor := {}
	var nota := 0.0
	for a in Saque.alvos(loja):
		if not dentro_da_area(a["pos"]) or _seg.quem_perto(a["pos"], 1.6):
			continue
		var i := gosta.find(str(a["tipo"]))
		var v := (4.0 - i if i >= 0 else 0.5) + float(a["valor"]) / 80.0 - global_position.distance_to(a["pos"]) * 0.12
		if v > nota:
			nota = v
			melhor = a
	if melhor.is_empty():
		_desistir()
		return
	alvo = melhor
	mudar("indo_pegar")
	ir(loja.ponto_livre_perto(Vector3(alvo["pos"].x, loja.chao_em(alvo["pos"]), alvo["pos"].z)))


func _pegou() -> void:
	saque = Saque.pegar(loja, alvo)
	if saque.is_empty():
		_desistir()
		return
	gravado = _seg.gravando(global_position)
	if gravado:
		_seg.piscar_cameras(global_position)
	Visuais.tocar_em("pegar", global_position, -6.0)
	_na_mao = Saque.visual(saque)
	_na_mao.position = Vector3(0, 0.62, -0.3)
	add_child(_na_mao)
	_na_mao.scale = Vector3.ONE * 0.7
	_seg.pegaram(self)
	mudar("de_fininho")
	anda *= 0.92  # fingindo calma
	ir(loja.nascer + Vector3([-2.0, 2.0].pick_random(), 0, 0.6))
	if randf() < 0.5:
		falar(Dados.t("seg_assobio"), 3.0)


## Saiu pela porta sem ninguém ver: aí corre.
func _ganhou_a_rua() -> void:
	Visuais.tocar_em("cliente_saindo", global_position, -6.0)
	falar(Dados.t("seg_fala_rua_%d" % (1 + randi() % 2)), 2.5)
	sair(true)


func _desistir() -> void:
	if estado in ["saindo", "fugindo"]:
		return
	_corpo.rotation.y = 0.0
	_seg.desistiu(self)
	falar(Dados.t("seg_fala_desiste_%d" % (1 + randi() % 3)), 2.8)
	sair(false)


## Percebeu que perceberam.
func descobrir() -> void:
	if descoberto or estado == "saindo":
		return
	descoberto = true
	_corpo.rotation.y = 0.0
	if saque.is_empty():
		_desistir()
		return
	falar(Dados.t("seg_fala_pego_%d" % (1 + randi() % 3)), 2.4, "surpreso")
	sair(true)


func _olhar_em_volta(delta: float) -> void:
	var olho := _seg.quanto_olham(self)
	suspeita = clampf(suspeita + (olho * 0.16 - 0.05) * delta, 0.0, 1.0)


# --- O que quem reparou pode fazer ----------------------------------------------------------------

func acao(j: Jogador) -> String:
	if _acabou or estado == "saindo":
		return ""
	if not saque.is_empty():
		return Dados.t("seg_acao_segurar") if ao_alcance(j, 2.0) else ""
	if avisado or tonto > 0.0:
		return ""
	return Dados.t("seg_acao_ajudar") if estado in ["rondando", "espiando", "indo_pegar", "pegando"] else ""


func interagir(j: Jogador) -> void:
	if not saque.is_empty():
		if ao_alcance(j, 2.0):
			segurado("jogador")
		return
	if avisado:
		return
	avisado = true
	olhar_pra(j.global_position)
	if estado == "pegando" or randf() < 0.75:
		falar(Dados.t("seg_fala_ajuda_vai"), 3.0, "surpreso")
		_seg.espantado(self, "conversa")
		_corpo.rotation.y = 0.0
		sair(false)
	else:
		falar(Dados.t("seg_fala_ajuda_fica"), 3.0)
		suspeita = minf(suspeita + 0.35, 1.0)


## Alguém pôs a mão no ombro dele: devolve e sai de cabeça baixa.
func segurado(quem: String) -> void:
	if _acabou or saque.is_empty():
		return
	var onde := global_position
	Visuais.tocar_em("whoosh", onde, -4.0)
	_largar(false)
	descoberto = true
	tonto = 0.0
	falar(Dados.t("seg_fala_segurado_%d" % (1 + randi() % 3)), 3.4, "surpreso")
	_seg.pegou_ladrao(self, quem)
	sair(false)
	anda = 1.3


func apanhou(_item: Dictionary, forca: float, quem: Node) -> void:
	falar(Dados.t("seg_fala_ai_%d" % (1 + randi() % 3)), 2.0, "surpreso")
	if not saque.is_empty():
		_largar(true)
		_seg.derrubou(self, quem)
	else:
		_seg.espantado(self, "pancada")
	descoberto = true
	if forca < 0.35 and levou < 2:
		tonto = 0.6


func _acordar() -> void:
	super()
	falar(Dados.t("seg_fala_foge"), 2.0)
	sair(true)
	corre *= 0.88  # mancando


func _largar(no_chao: bool) -> void:
	if saque.is_empty():
		return
	Saque.largar(loja, saque, global_position + (global_basis.z * 0.4 if no_chao else -global_basis.z * 0.5))
	saque["devolvido"] = true
	if is_instance_valid(_na_mao):
		_na_mao.queue_free()
	_seg.recuperou(self, saque)
	saque = {}


func escapou() -> void:
	if saque.is_empty():
		_seg.saiu_sem_nada(self)
	else:
		_seg.escapou_com(self, saque)


## A loja fechou ou o jogador viajou com ele aqui dentro: nada fica pendurado.
func desfazer() -> void:
	if not saque.is_empty():
		_largar(true)
	_acabou = true
	queue_free()
