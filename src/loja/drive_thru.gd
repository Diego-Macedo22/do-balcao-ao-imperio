class_name DriveThru
extends Node3D
## Drive-thru: o carro entra na pista (PistaDrive), pede no totem, espera o pacote na janela (JanelaDrive) e vai embora. O pedido
## vem pelo interfone da janela: você atende ou, se tem atendente, garçom ou gerente, eles atendem pelo fone depois de uns
## segundos. A cozinha faz como qualquer pedido, e quem entrega é você ou quem serve as mesas. Só existe com a janela instalada
## (computador → Reforma), em loja com cozinha. Números em config.json ("drive"), textos dt_*.

const ID := "janela_drive"
const LADOS := ["parede_direita", "parede_fundo", "parede_esquerda"]
const FOLGA := 0.7  # de um para-choque ao outro
const ATE_O_TOTEM := 4.6  # da janela até onde se pede: um carro na janela e outro pedindo
const FREIO := 6.0
const ACELERA := 2.6
const VEL_PISTA := 2.7
const VEL_RUA := 6.5
const FRENTE := 1.5  # m que o carro olha na frente dele

var loja: Loja
var janela: JanelaDrive
var pista: PistaDrive
var carros: Array[CarroDrive] = []  # na ordem da pista: o primeiro é o que está mais na frente
var s_janela := 0.0
var s_totem := 0.0
var _totem: Node3D
var _placa: Node3D
var _assinatura := ""
var _proximo := 30.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	name = "DriveThru"
	_rng.randomize()
	_proximo = float(cfg("primeiro", 30.0))
	atualizar()


static func cfg(chave: String, padrao: Variant = 0) -> Variant:
	return (Dados.cfg("drive", {}) as Dictionary).get(chave, padrao)


# --- Instalar -------------------------------------------------------------------------------------------

## Este ramo tem drive-thru? (só onde se cozinha)
static func serve_pro_ramo() -> bool:
	return not Negocio.atual().eh_varejo()


func tem() -> bool:
	return is_instance_valid(janela)


func ativo() -> bool:
	return tem() and pista != null


static func preco() -> float:
	return float(Dados.peca(ID).get("preco", 0))


## Por que não dá pra instalar agora ("" = dá): chave do texto.
func motivo_instalar() -> String:
	if tem():
		return "dt_ja_tem"
	if not PistaDrive.cabe(loja):
		return "dt_sem_rua"
	return "" if not melhor_lugar().is_empty() else "dt_sem_parede"


func instalar(sem_nivel := false) -> bool:
	if not serve_pro_ramo() or not (sem_nivel or Jogo.movel_liberado(ID)) or motivo_instalar() != "":
		return false
	var onde := melhor_lugar()
	if not Jogo.gastar(preco(), "compras"):
		return false
	FrenteDaLoja._por(loja, ID, onde["pos"], float(onde["giro"]))
	loja.layout["pecas"][-1].erase("gratis")
	loja.layout_mudou()
	Visuais.tocar("comprou")
	Eventos.avisar(Dados.t("dt_instalado"), "bom")
	return true


## Encaixe livre numa parede dos lados ou de trás, o mais perto de onde a comida sai. {} = não tem.
func melhor_lugar() -> Dictionary:
	var larg := float(Dados.peca(ID)["tamanho"][0])
	var perto: Vector3 = loja.janela_entrega().global_position if loja.janela_entrega() != null else loja.ponto_pedido
	var opcoes := []
	for f: Dictionary in Paredes.faixas_casca(loja, 0.0):
		if not str(f["casca"]) in LADOS:
			continue
		var a := float(f["a"]) + 0.1
		while a <= float(f["b"]) - larg - 0.1:
			var enc := {"em_x": f["em_x"], "linha": f["linha"], "a": a, "b": a + larg, "y": 0.0, "casca": f["casca"], "motivo": "", "giro": 0.0 if f["em_x"] else PI / 2.0}
			enc["pos"] = Paredes.centro(enc)
			enc["d"] = (enc["pos"] as Vector3).distance_to(perto) + 2.0 * LADOS.find(str(f["casca"]))
			if motivo_lugar(enc) == "":
				opcoes.append(enc)
			a += 0.1
	opcoes.sort_custom(func(m, n): return m["d"] < n["d"])
	for enc: Dictionary in opcoes:
		if Paredes.na_frente(loja, enc) == null and not _tem_quadro(enc):
			return enc
	return {}


## Quadro, prateleira ou televisão pendurados nesse pedaço de parede?
func _tem_quadro(enc: Dictionary) -> bool:
	for o in loja.pecas:
		if is_instance_valid(o) and Dados.peca(o.id_peca).get("na_parede", false) and o.position.y < 1.0:
			var v: Vector3 = (o.position - (enc["pos"] as Vector3)).abs()
			if (v.z if enc["em_x"] else v.x) < 0.4 and (v.x if enc["em_x"] else v.z) < (float(enc["b"]) - float(enc["a"]) + o.tamanho.x) / 2.0:
				return true
	return false


## A janela só vale onde o carro passa: nas paredes dos lados e de trás, e longe o bastante da entrada pra caber quem pede.
func motivo_lugar(enc: Dictionary) -> String:
	if not str(enc.get("casca", "")) in LADOS:
		return "dt_so_lados"
	if not PistaDrive.cabe(loja):
		return "dt_sem_rua"
	var p := PistaDrive.new()
	p._tracar(loja)
	var s := p.mais_perto(enc["pos"])
	var perto_da_rua: bool = s - ATE_O_TOTEM - p.s_entra < 5.0 or p.s_sai - s < 5.0
	p.free()
	return "dt_perto_da_rua" if perto_da_rua else ""


## Depois de qualquer mudança na loja: a pista acompanha a janela e o tamanho do lote.
func atualizar() -> void:
	janela = null
	for o in loja.pecas:
		if is_instance_valid(o) and not o.is_queued_for_deletion() and o is JanelaDrive and not o.has_meta("provisoria"):
			janela = o
	var agora := "%s %s %s" % [janela.position.snappedf(0.01) if janela != null else "", loja.retangulo_lote(), Cidade.origem]
	if agora == _assinatura:
		if janela != null:
			janela.virar_pra_fora()
		return
	_assinatura = agora
	limpar()
	for n in [pista, _totem, _placa]:
		if is_instance_valid(n):
			n.queue_free()
	pista = null
	_totem = null
	_placa = null
	if janela != null:
		_montar_pista()
	if loja.delivery != null:
		for m in loja.delivery.motoboys:
			m.mudar_de_vaga()


func _montar_pista() -> void:
	janela.virar_pra_fora()
	if not serve_pro_ramo() or not PistaDrive.cabe(loja):
		return
	pista = PistaDrive.new()
	pista.name = "PistaDrive"
	add_child(pista)
	pista.montar(loja)
	# o motorista vai um pouco à frente do meio do carro
	s_janela = pista.mais_perto(janela.global_position)
	s_totem = s_janela - ATE_O_TOTEM
	_totem = _por_modelo("totem_drive", s_totem + 0.35, 1.18, Vector3(0.9, 1.8, 0.3))
	JanelaDrive._texto(_totem, Dados.t("dt_totem"), Vector3(0, 1.655, 0.14), 0.0, 24, Color("#6B3A22"))
	_placa = _por_modelo("placa_drive", pista.s_entra + 1.2, PistaDrive.MEIA + 0.75, Vector3(1.2, 2.2, 0.1))
	_placa.global_rotation = Vector3.ZERO  # de frente pra rua
	for lado in [0.0, PI]:
		JanelaDrive._texto(_placa, "DRIVE-THRU", Vector3(0, 1.93, 0.075).rotated(Vector3.UP, lado), lado, 62, JanelaDrive.MARCA.darkened(0.15))


## Um modelo parado na beira da pista, do lado do motorista e virado pra ele.
func _por_modelo(id: String, s: float, longe: float, t: Vector3) -> Node3D:
	var c := StaticBody3D.new()
	c.name = id.capitalize().replace(" ", "")
	c.collision_layer = 1
	c.collision_mask = 0
	var caminho := "res://assets/modelos/loja/%s.glb" % id
	c.add_child((load(caminho) as PackedScene).instantiate() if ResourceLoader.exists(caminho) else Visuais.placeholder(t, {"cor": JanelaDrive.MARCA}))
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = t if id != "placa_drive" else Vector3(0.3, t.y, 0.3)
	forma.shape = caixa
	forma.position.y = t.y / 2.0
	c.add_child(forma)
	add_child(c)
	var e := pista.esquerda(s)
	c.global_position = pista.ponto(s) + e * longe
	c.global_position.y = 0.0
	c.rotation.y = atan2(-e.x, -e.z)
	return c


# --- Carros ---------------------------------------------------------------------------------------------

func no_totem() -> CarroDrive:
	for c in carros:
		if c.estado == "pedindo":
			return c
	return null


func na_janela() -> CarroDrive:
	for c in carros:
		if c.estado == "janela":
			return c
	return null


func pendentes() -> Array[CarroDrive]:
	return carros.filter(func(c): return c.pendente())


func ocioso() -> bool:
	return pendentes().is_empty()


## Quantos carros cabem antes de pedir, sem fila no meio da rua.
func _cabem_atras() -> int:
	return 1 + maxi(int((s_totem - pista.s_entra - 2.0) / 4.2), 0)


func _recebendo() -> bool:
	return ativo() and janela.aberta() and Jogo.fase == "aberta" and loja.professor() == null and not is_instance_valid(loja.tutorial) \
		and not is_instance_valid(loja.dia_zero) and not Escola.ainda_aprendendo()


func _process(delta: float) -> void:
	if not ativo():
		return
	if _recebendo():
		_proximo -= delta
		if _proximo <= 0.0:
			_proximo = _sortear_intervalo()
			if not loja.entregas.caminhoes.is_empty():
				_proximo = 4.0  # o caminhão da entrega está passando
			elif (not loja.voce_longe() or loja.tem_funcao("cozinheiro")) and pendentes().size() < int(cfg("max_carros", 3)):
				chegar()
	for i in carros.size():
		_andar(i, delta)
	for c: CarroDrive in carros.duplicate():
		_cuidar(c, delta)


func _sortear_intervalo() -> float:
	var iv: Array = cfg("intervalo", [45, 75])
	var t := _rng.randf_range(float(iv[0]), float(iv[1])) * Ritmo.esticar()
	if DiaEspecial.tipo() == "chuva":  # ninguém quer sair do carro
		t *= float(cfg("chuva", 0.7))
	if DiaEspecial.eh_rush(loja.fracao_do_dia()):
		t *= float(cfg("correria", 0.7))
	return t


## Tem carro do drive-thru na rua logo na frente de quem vem até `x`? (o caminhão da entrega espera)
func fecha_a_rua(x: float) -> bool:
	return carros.any(func(c): return c.global_position.z > PistaDrive.GUIA_Z - 0.6 and c.global_position.x > x - 1.0 and c.global_position.x < x + 4.0)


## Entra um carro na rua. null = a fila já está cheia, ou não tem o que pedir.
func chegar() -> CarroDrive:
	var receitas := loja.receitas_pra_pedir()
	if not ativo() or receitas.is_empty() or carros.filter(func(c): return c.estado in ["vindo", "pedindo"]).size() >= _cabem_atras():
		return null
	loja._numero_cliente += 1
	var p := Pedido.gerar(Dados.ramo(Jogo.ramo), _rng, Dados.clientes, loja.fritadeira != null, Escola.filtrar_receitas(receitas), loja.sabores_disponiveis(), loja.extras_disponiveis())
	p.numero = loja._numero_cliente
	Embalagens.ajustar(loja, p, _rng, true)
	var c := CarroDrive.new()
	add_child(c)
	c.preparar(self, _rng)
	p.drive = c.cor
	var q := CarroDrive.NoCarro.new()
	q.name = "Motorista%d" % p.numero
	q.carro = c
	q.loja = loja
	q.pedido = p
	q.numero = p.numero
	q.dados_tipo = Dados.clientes["tipos"]["normal"]
	q.paciencia_max = float(cfg("paciencia", 95.0)) * Ritmo.esticar()
	q.paciencia = q.paciencia_max
	q.queda = float(cfg("queda", 60.0)) * Ritmo.esticar()
	q.estado = "balcao"
	q.collision_layer = 0
	q.collision_mask = 0
	add_child(q)
	c.cliente = q
	c.s = minf(0.0, carros[-1].s - 6.0 if not carros.is_empty() else 0.0)
	c.pousar(pista, 0.0)
	carros.append(c)
	return c


func _parada(c: CarroDrive) -> float:
	match c.estado:
		"vindo", "pedindo":
			return s_totem
		"indo", "janela", "servido":
			return s_janela
		"saindo":
			return INF if c.s > pista.s_sai or _rua_livre(c) else pista.s_sai - c.comp / 2.0 - 0.3
	return INF


func _andar(i: int, delta: float) -> void:
	var c := carros[i]
	var ate := _parada(c)
	if i > 0:  # nunca encosta no da frente
		ate = minf(ate, carros[i - 1].s - (carros[i - 1].comp + c.comp) / 2.0 - FOLGA)
	if c.s < pista.s_entra:
		for k in loja.entregas.caminhoes:  # nem no caminhão da entrega (na rua, o caminho é reto)
			if is_instance_valid(k["no"]) and (k["no"] as Node3D).position.x > c.global_position.x:
				ate = minf(ate, (k["no"] as Node3D).position.x - PistaDrive.VEM - 2.6 - c.comp / 2.0 - FOLGA)
	var na_rua := c.s < pista.s_entra - 5.0 or c.s > pista.s_sai + 2.0
	var gente := _gente_na_frente(c)
	if gente == null:
		c.barrado = 0.0
	else:
		c.barrado += delta
		if c.barrado > 1.2 and c.barrado - delta <= 1.2:
			c.buzinar()
		if gente == loja.jogador or gente == loja.moto or c.barrado < 4.0:  # freguês distraído: depois de um tempo passa devagar
			ate = c.s
	var querido := minf(VEL_RUA if na_rua else VEL_PISTA, sqrt(maxf(2.0 * ACELERA * (ate - c.s), 0.0)))
	c.v = move_toward(c.v, querido, (ACELERA if querido > c.v else FREIO) * delta)
	var passo := clampf(c.v * delta, 0.0, maxf(ate - c.s, 0.0))
	c.s += passo
	if passo <= 0.0:
		c.v = 0.0
	c.pousar(pista, passo)


## Quem está no caminho do carro: você, sua moto, um freguês ou alguém da equipe.
func _gente_na_frente(c: CarroDrive) -> Node3D:
	if c.v < 0.05 and c.estado in ["pedindo", "janela"]:
		return null
	for n in [loja.jogador, loja.moto] + loja.clientes + loja.funcionarios_nos + loja.delivery.motoboys.map(func(m): return m.moto):
		if not is_instance_valid(n) or not (n as Node3D).visible:
			continue
		var l: Vector3 = c.global_transform.affine_inverse() * (n as Node3D).global_position
		if l.x > c.comp / 2.0 - 0.4 and l.x < c.comp / 2.0 + FRENTE and absf(l.z) < 1.0 and absf(l.y) < 1.6:
			return n
	return null


## Dá pra entrar na rua? Ninguém chegando pra entrar na pista, nem caminhão ou moto passando.
func _rua_livre(c: CarroDrive) -> bool:
	var x := c.global_position.x
	for o in carros:
		if o != c and o.s < pista.s_entra and o.s > 2.0:
			return false
	for k in loja.entregas.caminhoes:
		if is_instance_valid(k["no"]) and (k["no"] as Node3D).position.x > x - 26.0 and (k["no"] as Node3D).position.x < x + 9.0:
			return false
	return not loja.delivery.motoboys.any(func(m): return m._andando.visible and m.moto.visible and m.moto.position.x > x - 20.0 and m.moto.position.x < x + 5.0)


func _cuidar(c: CarroDrive, delta: float) -> void:
	var q := c.cliente
	match c.estado:
		"vindo":
			if c.s >= s_totem - 0.08:
				c.mudar("pedindo")
				_parou_no_totem(c)
		"pedindo":
			q.paciencia -= delta
			if q.nota_espera() <= 0.25:
				desistir(c)
			elif c.na_fase >= _equipe_atende_em():
				anotar(c, "atendente")
		"indo", "janela":
			c.parado += delta
			q.paciencia -= delta
			if c.estado == "indo" and c.s >= s_janela - 0.08:
				c.mudar("janela")
				q.global_position = janela.global_position - janela.pra_fora() * 0.12
			elif c.estado == "janela" and q.paciencia < 0.0 and q.paciencia + delta >= 0.0:
				c.buzinar()
			if q.nota_espera() <= 0.0 and not loja._com_alguem(q):
				desistir(c)
		"servido":
			if c.na_fase > 1.6:
				c.mudar("saindo")
		"saindo":
			if c.s >= pista.comprimento - 1.5:
				_sumir(c)


func _parou_no_totem(c: CarroDrive) -> void:
	Visuais.tocar_em("sininho", janela.global_position + Vector3.UP * 1.8, -2.0)
	if precisa_de_voce() and not loja.voce_longe():
		Eventos.avisar(Dados.t("dt_carro_chegou", {"cor": Dados.t("dt_cor_" + c.cor)}), "info")
	if not Conversas.estado().has("drive_explicado"):
		Conversas.estado()["drive_explicado"] = true
		Eventos.avisar(Dados.t("dt_primeiro"), "info")


## Segundos até alguém da equipe pegar o interfone (INF = ninguém pega).
func _equipe_atende_em() -> float:
	var menor := INF
	var tempos: Dictionary = cfg("equipe_s", {})
	for f: String in tempos:
		if loja.tem_funcao(f):
			menor = minf(menor, float(tempos[f]))
	if menor == INF and loja.voce_longe() and loja.tem_funcao("cozinheiro"):
		menor = float(cfg("cozinheiro_s", 10.0))
	return menor


func precisa_de_voce() -> bool:
	return _equipe_atende_em() == INF


## O pedido vai pra cozinha e o carro segue pra janela.
func anotar(c: CarroDrive, quem: String, capricho := 1.0) -> void:
	var q := c.cliente
	c.mudar("indo")
	c.parado = 0.0
	q.pedido.responsavel = "jogador" if quem == "jogador" else "atendente"
	q.pedido.capricho = capricho
	q.estado = "esperando"
	q.set_meta("anotado_em", loja.relogio)
	q.devolver_coracoes(1.0)
	loja.tickets.append(q.pedido)
	loja._receita_nova(q.pedido.receita, quem)
	loja._ver_se_sabem(q.pedido)
	c.falar(q.pedido.fala, 5.0)
	if quem == "jogador":
		Progressao.ganhar("anotar_pedido")
		Eventos.avisar(Dados.t("aviso_pedido_anotado", {"n": q.numero}))
	Visuais.tocar("anotar", 0.0 if quem == "jogador" else -10.0)
	Eventos.pedidos_mudaram.emit()


func desistir(c: CarroDrive) -> void:
	Eventos.avisar(Dados.t("dt_desistiu", {"cor": Dados.t("dt_cor_" + c.cor)}), "ruim")
	Jogo.registrar_perda()
	c.buzinar()
	mandar_embora(c)


func mandar_embora(c: CarroDrive) -> void:
	var q := c.cliente
	loja.tickets.erase(q.pedido)
	for l in loja.lanches_prontos.duplicate():
		if is_instance_valid(l) and int(l.lanche.get("numero", 0)) == q.numero:
			loja.lanche_pronto_retirado(l)
	q.estado = "saindo"
	c.mudar("saindo")
	Eventos.pedidos_mudaram.emit()


func _sumir(c: CarroDrive) -> void:
	carros.erase(c)
	if is_instance_valid(c.cliente):
		c.cliente.queue_free()
	c.queue_free()


## Tira todos os carros da pista (dia novo, outra unidade, a pista mudou). Devolve quantos ainda esperavam a comida.
func limpar() -> int:
	var n := pendentes().size()
	for c: CarroDrive in carros.duplicate():
		if is_instance_valid(c.cliente):
			loja.tickets.erase(c.cliente.pedido)
		_sumir(c)
	return n


func novo_dia() -> void:
	limpar()
	_proximo = float(cfg("primeiro", 30.0)) * Ritmo.esticar()


# --- Você na janela -------------------------------------------------------------------------------------

func _lanche_de(j: Jogador, tirar: bool) -> Dictionary:
	var c := na_janela()
	if c == null:
		return {}
	var da_bandeja := j.lanche_da_bandeja(c.cliente.numero, tirar)
	if not da_bandeja.is_empty() or not j.segura("lanche"):
		return da_bandeja
	return j.esvaziar_mao() if tirar else j.segurando


func acao(j: Jogador) -> String:
	if not ativo():
		return "!" + Dados.t("dt_sem_rua") if tem() else ""
	var c := na_janela()
	var lanche := _lanche_de(j, false)
	if not lanche.is_empty():
		var n := int(lanche.get("numero", 0))
		if n != 0 and n != c.cliente.numero and carros.any(func(o): return o.pendente() and o.cliente.numero == n):
			return Dados.t("dt_nao_e_deste", {"n": n})
		return Dados.t("dt_acao_entregar", {"n": c.cliente.numero})
	if j.segura("lanche"):
		return Dados.t("dt_nao_chegou")
	if no_totem() != null and (j.mao_vazia() or j.segura("bloquinho")):
		return Dados.t("dt_acao_anotar")
	if c != null:
		return Dados.t("dt_falta", {"n": c.cliente.numero})
	if j.mao_vazia():
		return Dados.t("dt_acao_fechar" if janela.aberta() else "dt_acao_abrir")
	return ""


func interagir(j: Jogador) -> void:
	var a := acao(j)
	if a == "" or a.begins_with("!"):
		return
	var c := na_janela()
	if not _lanche_de(j, false).is_empty():
		if c.cliente._conferir(j):
			return
		entregou(c, _lanche_de(j, true), 1.0, true)
	elif no_totem() != null:
		var capricho := 1.0
		if j.segura("bloquinho"):
			j.usar_ferramenta()
			capricho = Jogo.efeito("gorjeta_anotar", 1.0)
		anotar(no_totem(), "jogador", capricho)
	else:
		var d: Dictionary = janela.get_meta("dados")
		d["fechado"] = janela.aberta()
		janela.mostrar_estado()
		Visuais.tocar("pop_ui")
		Eventos.avisar(Dados.t("dt_abriu" if janela.aberta() else "dt_fechou"), "info")
		Jogo.salvar()


## O pacote chegou na mão do motorista: ele confere, paga e vai embora.
func entregou(c: CarroDrive, lanche: Dictionary, gorjeta: float, levou_voce := false) -> void:
	var q := c.cliente
	if c.estado != "janela":
		loja.deixar_lanche_pronto(lanche)
		return
	var ramo := Dados.ramo(Jogo.ramo)
	var espera := q.nota_espera()
	if q.paciencia < 0.0:
		Jogo.registro["esperaram_demais"] = int(Jogo.registro.get("esperaram_demais", 0)) + 1
	var av := q.pedido.avaliar(lanche, ramo, false)
	av["espera"] = espera
	var nota_lanche := Ritmo.suavizar(float(av["nota"]))
	var combo := float(ramo.get("acompanhamentos", {}).get("combo", {}).get("gorjeta", 1.0)) if bool(av.get("combo", false)) else 1.0
	var pg := Pedido.calcular_pagamento(q.pedido.preco(lanche, ramo), nota_lanche, espera, gorjeta * q.pedido.capricho * combo
		* Embalagens.mult_gorjeta(q.pedido, lanche) * Jogo.efeito("gorjeta_mult", 1.0) * DiaEspecial.mult_gorjeta(q.pedido.receita, loja.fracao_do_dia()))
	var nota := Pedido.nota_final(nota_lanche, espera) if bool(pg["paga"]) else nota_lanche
	var feito_por_voce := bool(lanche.get("do_jogador", false))
	Jogo.registrar_atendimento(nota, feito_por_voce or levou_voce)
	if feito_por_voce:
		Progressao.prato_entregue(Ritmo.complexidade(q.pedido), nota)
	if nota >= 3.0:
		Progressao.serviu(q.pedido.receita, feito_por_voce)
	Progressao.contar("atendidos")
	Jogo.contar("drive")
	Embalagens.recebeu(q.pedido, lanche, Dados.t("dt_cor_" + c.cor))
	Cardapio.serviu(q.pedido.receita, float(av["nota"]))
	if bool(pg["paga"]):
		_pagar(float(pg["valor"]), float(pg["gorjeta"]))
	loja.tickets.erase(q.pedido)
	q.estado = "saindo"
	c.recebeu = true
	c.mudar("servido")
	c.falar(Dados.t("dt_fala_feliz" if nota >= 4.0 else ("dt_fala_ok" if bool(pg["paga"]) else "dt_fala_bravo")), 3.0)
	q.global_position = c.global_position
	q.resmungar("feliz" if nota >= 4.0 else ("" if bool(pg["paga"]) else "bravo"))
	_passar_pacote(c)
	Eventos.pedidos_mudaram.emit()


## O dinheiro fica na prateleira da janela, por dentro; cheia, vai pro balcão.
func _pagar(valor: float, gorjeta: float) -> void:
	var ao_lado := janela.global_basis.x.normalized()
	for k in [0.0, 0.36, -0.36]:
		var p: Vector3 = janela.global_position - janela.pra_fora() * 0.2 + ao_lado * k + Vector3.UP * JanelaDrive.PRATELEIRA
		if not loja.dinheiros.any(func(d): return is_instance_valid(d) and d.global_position.distance_to(p) < 0.3):
			loja.deixar_dinheiro(p, valor, gorjeta).global_position = p
			return
	loja.deixar_dinheiro(janela.ponto_dentro(), valor, gorjeta)


func _passar_pacote(c: CarroDrive) -> void:
	var saco := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.2, 0.28, 0.15)
	saco.mesh = caixa
	saco.material_override = Visuais.material(Color("#C99A66"))
	add_child(saco)
	saco.global_position = janela.global_position + Vector3.UP * (JanelaDrive.PRATELEIRA + 0.16)
	var tw := saco.create_tween()
	tw.tween_property(saco, "global_position", c.to_global(Vector3(0.1, 1.05, -0.45)), 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(saco, "scale", Vector3.ONE * 0.01, 0.15)
	tw.tween_callback(saco.queue_free)


# --- A equipe -------------------------------------------------------------------------------------------

## Os motoristas que já pediram, como clientes esperando.
func esperando() -> Array:
	return carros.filter(func(c): return c.estado in ["indo", "janela"]).map(func(c): return c.cliente)


## O pedido que a cozinha pode pegar (null = nenhum, ou ainda é a sua vez).
func pra_cozinheiro(serve: Callable) -> Cliente:
	for c in carros:
		if not c.estado in ["indo", "janela"]:
			continue
		var p := c.cliente.pedido
		if p.responsavel == "funcionario" or c.cliente.reservado or not serve.call(p) or loja._com_alguem(c.cliente):
			continue
		if p.responsavel == "jogador" and not loja.voce_longe() and (c.parado < Delivery.ESPERA_VOCE or p == loja.seu_pedido()):
			continue
		return c.cliente
	return null


func tem_pedido(numero: int) -> bool:
	return esperando().any(func(q): return q.numero == numero)


## Pra quem levar o prato pronto `numero`: só quando o carro dele está na janela.
func quem_recebe(numero: int) -> Cliente:
	var c := na_janela()
	return c.cliente if c != null and c.cliente.numero == numero else null
