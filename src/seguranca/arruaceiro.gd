class_name Arruaceiro
extends Intruso
## Não quer comprar nem levar nada: quer aprontar. Suja o chão, chuta caixa, grita perto de quem espera. Sai quando alguém põe
## ordem: o taco no ombro na frente dele, uma vassourada, o vigia, ou uma conversa firme (essa nem sempre). Sozinho, cansa em meio minuto.

var persona := ""
var cfg := {}
var _feitos := 0
var _espantado := false
var _seg: Seguranca
var _plano := ""
var _pra := Vector3.ZERO
var _conversas := 0


static func entrar(loja: Loja, p_persona := "") -> Arruaceiro:
	var a := Arruaceiro.new()
	var todos: Dictionary = Seguranca.cfg()["arruaceiros"]
	a.persona = p_persona if todos.has(p_persona) else str(todos.keys().pick_random())
	a.cfg = todos[a.persona]
	a.name = "Arruaceiro"
	a._seg = loja.seguranca
	loja.add_child(a)
	a.montar(loja, str(a.cfg["modelo"]), str(a.cfg["gorro"]))
	a.anda = float(a.cfg["anda"])
	a.corre = float(a.cfg["corre"])
	a.global_position = loja.nascer + Vector3([-5.0, 5.0].pick_random(), 0, 0)
	a.ir(loja.ponto_livre_perto(loja.porta_entrada + Vector3(0, 0, -1.8)))
	Cara.zangar(a._corpo, true)
	return a


func pensar(delta: float) -> void:
	_ver_o_taco()
	if _espantado:
		return
	match estado:
		"entrando":
			if chegou():
				falar(Dados.t("arrua_fala_chega_%d" % (1 + randi() % 2)), 3.0, "bravo")
				_seg.comecou_bagunca(self)
				_proxima()
		"indo":
			if chegou():
				mudar("aprontando")
				_aprontar()
		"aprontando":
			if _plano == "gritar" and fmod(_t, 0.8) < delta:
				for c in loja.clientes:
					if is_instance_valid(c) and c.global_position.distance_to(global_position) < 3.2:
						c.paciencia -= 1.6
			if _t > 2.6:
				if _feitos >= 4:
					falar(Dados.t("arrua_fala_cansou"), 3.0)
					_seg.acabou_bagunca(self, "cansou")
					sair(false)
				else:
					_proxima()


func _proxima() -> void:
	var opcoes := ["sujar", "gritar"]
	if not loja.entregas.caixas.is_empty() or not get_tree().get_nodes_in_group(ItemSolto.GRUPO).is_empty():
		opcoes.append("chutar")
	_plano = opcoes.pick_random()
	match _plano:
		"gritar":
			var perto := loja.clientes.filter(func(c): return is_instance_valid(c) and c.estado in ["esperando", "comendo", "fila", "balcao", "grupo"])
			_pra = (perto.pick_random() as Node3D).global_position + Vector3(0.9, 0, 0.4) if not perto.is_empty() else loja.ponto_pedido + loja.frente_balcao * 2.0
		"chutar":
			var l: Array = get_tree().get_nodes_in_group(ItemSolto.GRUPO) + loja.entregas.caixas.filter(func(c): return is_instance_valid(c))
			_pra = (l.pick_random() as Node3D).global_position
		_:
			_pra = loja.ponto_pedido + loja.frente_balcao * randf_range(1.5, 4.0) + Vector3(randf_range(-2.5, 2.5), 0, 0)
	_pra = loja.ponto_livre_perto(Vector3(_pra.x, loja.chao_em(_pra), _pra.z))
	mudar("indo")
	ir(_pra)


func _aprontar() -> void:
	_feitos += 1
	match _plano:
		"sujar":
			falar(Dados.t("arrua_fala_suja"), 2.4)
			Pancada.sujar(loja, global_position - global_basis.z * 0.6, "sujeira")
			Efeitos.poeira(loja, global_position - global_basis.z * 0.6)
			Visuais.tocar_em("lixo", global_position, -2.0)
		"chutar":
			falar(Dados.t("arrua_fala_chuta"), 2.4)
			var f := -global_basis.z
			for s in get_tree().get_nodes_in_group(ItemSolto.GRUPO):
				if s.global_position.distance_to(global_position) < 1.4:
					Golpe._lancar_item(loja, s, f, 0.5, loja.jogador, "chute")
					return
			for c in loja.entregas.caixas:
				if is_instance_valid(c) and c.global_position.distance_to(global_position) < 1.8:
					c.linear_velocity = f * 4.0 + Vector3(0, 3.0, 0)
					return
		"gritar":
			falar(Dados.t("arrua_fala_grita_%d" % (1 + randi() % 3)), 2.6, "bravo")


## O taco na mão, de frente pra ele e perto: ninguém precisa bater.
func _ver_o_taco() -> void:
	var j := loja.jogador
	if _espantado or not j.segura("taco") or not dentro() or global_position.distance_to(j.global_position) > 2.8:
		return
	var d := ((global_position - j.global_position) * Vector3(1, 0, 1)).normalized()
	if Golpe.frente(j).dot(d) > 0.8:
		espantar("taco")


func espantar(como: String) -> void:
	if _espantado or _acabou:
		return
	_espantado = true
	Cara.zangar(_corpo, false)
	falar(Dados.t("arrua_fala_medo_" + ("taco" if como == "taco" else "outro")), 2.6, "surpreso")
	_seg.acabou_bagunca(self, como)
	sair(como != "conversa")


func acao(j: Jogador) -> String:
	if _espantado or _acabou or not ao_alcance(j, 2.4) or _conversas >= 2 or j.segura("taco"):
		return ""
	return Dados.t("arrua_acao_conversa")


func interagir(j: Jogador) -> void:
	if acao(j) == "":
		return
	_conversas += 1
	olhar_pra(j.global_position)
	if randf() < 0.35 + 0.25 * (_conversas - 1) + Jogo.reputacao * 0.03:
		espantar("conversa")
	else:
		falar(Dados.t("arrua_fala_ignora"), 2.6, "bravo")


func apanhou(_item: Dictionary, _forca: float, quem: Node) -> void:
	if not _espantado:
		_espantado = true
		Cara.zangar(_corpo, false)
		falar(Dados.t("arrua_fala_medo_outro"), 2.4, "surpreso")
		_seg.acabou_bagunca(self, "pancada" if quem is Jogador else "equipe")


func _acordar() -> void:
	super()
	sair(true)


func escapou() -> void:
	_seg.saiu_sem_nada(self)


func desfazer() -> void:
	_acabou = true
	queue_free()
