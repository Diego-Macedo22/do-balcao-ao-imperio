class_name Delivery
extends Node3D
## Delivery com o entregador da loja (decisão do Diego): chega um pedido sem cliente no balcão, com o
## endereço no mapa e o prazo. A cozinha faz como sempre, você entrega o lanche pro entregador (ele espera
## na calçada, do lado da moto) e ele sai pela rua. A viagem é fora da tela: no mapa, a motinho anda até o
## pino e volta. Cada viagem sorteia se chega antes, no prazo ou atrasa; longe atrasa mais, e o nível do
## entregador (sobe com as entregas) ajuda justamente nas longe. Volta com o dinheiro e deixa no balcão.
## Cada entregador da equipe é um Motoboy, com a moto dele: com dois, saem duas entregas ao mesmo tempo e chegam mais pedidos.
## Com o baú maior (Melhorias), o entregador junta duas ou três entregas: espera um pouco pelo próximo lanche e faz as paradas em ordem.
## Números em config.json ("delivery"); endereços são os marcadores do Duet na cidade 2.

const PARADA_MOTO := Vector3(5.6, 0, 11.7)  # na calçada, do lado da porta, de frente pra rua
const LUGAR_ENTREGADOR := Vector3(4.2, 0, 10.6)

var loja: Loja
var pessoal := {}
var _destinatario: Node3D
var pedidos: Array = []  # ver _novo_pedido
var _proximo := 20.0
var _rng := RandomNumberGenerator.new()
var motoboys: Array[Motoboy] = []
var _endereco_ruas: Array:  # no idioma de agora
	get: return cfg().get("ruas", ["Rua das Acácias"])


func _ready() -> void:
	name = "Delivery"
	_rng.randomize()
	_proximo = float(cfg().get("primeiro", 20.0))
	_atualizar_presenca()
	Eventos.funcionario_contratado.connect(func(_c): _atualizar_presenca())
	Eventos.funcionario_saiu.connect(func(_c): _atualizar_presenca())


static func cfg() -> Dictionary:
	return Dados.cfg("delivery", {})


## Tem entregador trabalhando hoje?
func ativo() -> bool:
	return not disponiveis().is_empty()


## Os entregadores da equipe que estão na loja (nem em curso, nem fora do turno).
func disponiveis() -> Array:
	return Jogo.funcionarios.filter(func(f): return str(f.get("funcao", "")) == "entregador" and not Carreira.fora(f))


## Quem pode sair agora com um lanche (o mais perto da porta), ou null.
func motoboy_livre() -> Motoboy:
	for m in motoboys:
		if m.livre():
			return m
	return null


## Um motoboy por entregador contratado. Quem foi demitido no meio de uma entrega termina a viagem antes de sumir.
func _atualizar_presenca() -> void:
	var equipe := Jogo.funcionarios.filter(func(f): return str(f.get("funcao", "")) == "entregador")
	for m: Motoboy in motoboys.duplicate():
		if not equipe.any(func(f): return is_same(f, m.dados)) and m.viagem.is_empty() and m.carga.is_empty():
			motoboys.erase(m)
			m.queue_free()
	for f: Dictionary in equipe:
		if not motoboys.any(func(m): return is_same(m.dados, f)):
			var lugar := 0
			while motoboys.any(func(m): return m.lugar == lugar):
				lugar += 1
			var novo := Motoboy.new()
			add_child(novo)
			novo.preparar(self, f, lugar)
			motoboys.append(novo)
	motoboys.sort_custom(func(a, b): return a.lugar < b.lugar)
	for m in motoboys:
		m.atualizar_presenca()


## Nível do entregador (1 a 5), pelas entregas feitas.
static func nivel_de(entregas: int) -> int:
	var n := 1
	for limite in cfg().get("niveis_entregas", [5, 15, 30, 50]):
		if entregas >= int(limite):
			n += 1
	return n


## Os endereços do mapa: {nome, pos, faixa, dist, bairro}. Sem a cidade, uns de mentira pra não travar o jogo.
func enderecos() -> Array:
	var lista: Array = []
	var m := Cidade.marcadores_sem_montar()
	var nomes := m.keys().filter(func(k): return str(k).begins_with("endereco"))
	nomes.sort()
	for i in nomes.size():
		var d: Dictionary = m[nomes[i]]
		var ex: Dictionary = d.get("extras", {})
		lista.append({"id": nomes[i], "pos": d["pos"], "faixa": str(ex.get("faixa", "medio")),
			"dist": float(ex.get("dist_ruas_m", 300.0)), "bairro": str(ex.get("bairro", "")),
			"nome": "%s, %d" % [_endereco_ruas[i % _endereco_ruas.size()], 12 + (i * 37) % 480]})
	if lista.is_empty():
		for i in 9:
			var faixa: String = ["perto", "medio", "longe"][i / 3]
			var dist := 150.0 + 200.0 * (i / 3)
			var a := i * 0.9
			lista.append({"id": "endereco%02d" % i, "pos": Vector3(cos(a), 0, sin(a)) * dist, "faixa": faixa,
				"dist": dist, "bairro": "", "nome": "%s, %d" % [_endereco_ruas[i % _endereco_ruas.size()], 20 + i * 11]})
	return lista


# --- Pedidos ---------------------------------------------------------------------------------

## Uma corrida por vez, aceita no mapa. É o mesmo ticket da cozinha, reservado para a moto do dono.
func pode_assumir() -> bool:
	return pessoal.is_empty() and Jogo.fase == "aberta" and Jogo.tutorial_feito and Jogo.nivel_aqui() >= 3 \
		and Negocio.atual() is NegocioRestaurante and is_instance_valid(loja.cidade) and is_instance_valid(loja.moto) \
		and not loja.voce_longe() and not loja.receitas_pra_pedir().is_empty()


func assumir() -> void:
	if not pode_assumir():
		return
	var locais := enderecos().filter(func(e): return (e["pos"] as Vector3).length() > 45.0)
	locais.sort_custom(func(a, b): return (a["pos"] as Vector3).length_squared() < (b["pos"] as Vector3).length_squared())
	if locais.is_empty():
		return
	pessoal = novo_pedido(locais[_rng.randi() % mini(locais.size(), 10)])
	if pessoal.is_empty():
		return
	pessoal["pessoal"] = true
	pessoal["cozinha"] = float(pessoal["cozinha"]) + 60.0
	Eventos.avisar(Dados.t("rota_cozinha", {"n": pessoal["pedido"].numero}), "bom")


func cabe_na_moto(j: Jogador) -> bool:
	if pessoal.get("estado") != "cozinha":
		return false
	var numero := int(pessoal["pedido"].numero)
	return (j.segura("lanche") and int(j.segurando.get("numero", 0)) == numero) or (j.segura("bandeja") and not j.lanche_da_bandeja(numero, false).is_empty())


func carregar_moto(j: Jogador) -> void:
	if not cabe_na_moto(j):
		return
	var p: Pedido = pessoal["pedido"]
	var prato := j.esvaziar_mao() if j.segura("lanche") else j.lanche_da_bandeja(p.numero, true)
	pessoal["lanche"] = prato
	pessoal["avaliacao"] = p.avaliar(prato, Dados.ramo(Jogo.ramo), false)
	pessoal["saiu"] = loja.tempo_dia
	pessoal["ida"] = 0.0
	pessoal["rodou"] = 0.0
	_tirar_da_cozinha(pessoal, "rua")
	loja.moto._vestir()
	var pos: Vector3 = pessoal["endereco"]["pos"]
	_destinatario = EntregaLocal.dono(self, pos, p.numero, _acao_pessoal, _receber_pessoal)
	var mapa := MapaCidade.para_o_mapa(pos, loja)
	pessoal["ref"] = "ponto:%.1f,%.1f" % [mapa.x, mapa.y]
	seguir_pessoal()
	Visuais.tocar("pegar")
	Eventos.avisar(Dados.t("rota_levar", {"e": p.delivery}), "bom")


func seguir_pessoal() -> void:
	if pessoal.has("ref") and is_instance_valid(loja.guia):
		loja.guia.definir(str(pessoal["ref"]), false)


func _acao_pessoal() -> String:
	if pessoal.get("estado") != "rua" or not is_instance_valid(_destinatario):
		return ""
	if loja.jogador.moto != null or loja.moto.global_position.distance_to(_destinatario.global_position) > 10.0:
		return "!" + Dados.t("rota_estacionar")
	return Dados.t("fre_entregar")


func _receber_pessoal(j: Jogador) -> void:
	if _acao_pessoal() != Dados.t("fre_entregar") or j.global_position.distance_to(_destinatario.global_position) > 4.0:
		return
	var e := pessoal
	e["estado"] = "feito"
	e["ida"] = float(e["rodou"])
	_chegou(null, e)
	var pg: Dictionary = e["pagamento"]
	var valor := float(pg["valor"]) if pg["paga"] else 0.0
	var gorjeta := float(pg["gorjeta"]) if pg["paga"] else 0.0
	if valor > 0.0:
		Jogo.receber(valor, "vendas")
	if gorjeta > 0.0:
		Jogo.receber(gorjeta, "gorjetas")
	var estrelas := clampi(roundi(e["nota"]), 0, 5)
	Eventos.avisar(Dados.t("fre_recebeu", {"v": Dados.reais(valor), "g": Dados.reais(gorjeta), "e": "★".repeat(estrelas) + "☆".repeat(5 - estrelas)}), "bom" if estrelas >= 3 else "ruim")
	if estrelas >= 4:
		Efeitos.coracoes(loja, _destinatario.global_position + Vector3.UP * 2.0)
	Visuais.tocar("moedas" if valor > 0 else "anotar")
	_limpar_pessoal()


func _limpar_pessoal() -> void:
	if is_instance_valid(loja.guia) and loja.guia.estado()["destino"] == pessoal.get("ref", "-"):
		loja.guia.cancelar()
	if is_instance_valid(_destinatario):
		_destinatario.queue_free()
		_destinatario = null
	pessoal = {}
	loja.moto._vestir()
	Eventos.pedidos_mudaram.emit()


## Minutos na estrada afetam o prato, independentemente da pontualidade.
static func frescor(segundos: float) -> float:
	var protegido := Jogo.efeito("isolamento", 1.0)
	return 1.0 - clampf((segundos / protegido - 45.0) / 600.0, 0.0, 0.28)


func _process(delta: float) -> void:
	if pessoal.get("estado") == "rua":
		pessoal["rodou"] = float(pessoal.get("rodou", 0.0)) + delta
		if pessoal["rodou"] >= 480.0:
			cancelar(pessoal)
	for m: Motoboy in motoboys.duplicate():
		if not m.viagem.is_empty():
			_andar(m, delta)
		elif not m.carga.is_empty():  # espera o próximo lanche, mas não pra sempre
			m.espera -= delta
			if m.espera <= 0.0 or pra_moto().is_empty() or not Jogo.funcionarios.any(func(f): return is_same(f, m.dados)):
				partir(m)
		elif m.fora != m.ausente():  # foi pro curso ou voltou, começou ou acabou o turno
			m.atualizar_presenca()
	for e in na_cozinha():
		e["parado"] = float(e.get("parado", 0.0)) + delta
	var quantos := disponiveis().size()
	if quantos == 0:
		return
	if Jogo.fase == "aberta" and (loja.tutorial == null or not is_instance_valid(loja.tutorial)):
		_proximo -= delta
		if _proximo <= 0.0:
			var iv: Array = cfg().get("intervalo", [40, 70])
			_proximo = _rng.randf_range(float(iv[0]), float(iv[1])) * Ritmo.esticar() * DiaEspecial.mult_delivery() \
				/ (1.0 + float(cfg().get("por_entregador", 0.7)) * (quantos - 1) + 0.25 * (Motoboy.cabe() - 1))  # mais motos, mais bairro atendido
			if na_cozinha().size() < int(cfg().get("max_ativos", 2)) * quantos:
				novo_pedido()


## Pedidos que ainda estão sendo feitos (o entregador espera o lanche).
func na_cozinha() -> Array:
	return pedidos.filter(func(e): return e["estado"] == "cozinha")


## Os que vão de moto (a festa vai no caminhão).
func pra_moto() -> Array:
	return na_cozinha().filter(func(e): return not e.has("festa") and not e.has("pessoal"))


# --- A equipe faz e leva -------------------------------------------------------------------------

const ESPERA_VOCE := 6.0  # s: com você na loja, o pedido é seu por um tempo; depois, ou com você longe, a equipe faz


## O freguês do delivery visto pela equipe: um Cliente sem corpo, na calçada do lado do entregador. O cozinheiro faz o pedido
## dele e o garçom leva até lá como faria com qualquer mesa; "receber" é a moto sair.
class NaCalcada extends Cliente:
	var delivery: Delivery

	func _process(_delta: float) -> void:
		pass

	func receber_lanche(lanche: Dictionary, _gorjeta: float) -> void:
		if delivery.sair(lanche).is_empty():
			loja.deixar_lanche_pronto(lanche)  # as motos saíram: volta pra janela


## Os pedidos na cozinha, como clientes esperando.
func na_calcada() -> Array:
	return na_cozinha().map(func(e): return e["cliente"])


## O pedido que a equipe pode pegar pra fazer (null = nenhum, ou ainda é a sua vez).
func pra_cozinheiro(serve: Callable) -> Cliente:
	for e in na_cozinha():
		var p: Pedido = e["pedido"]
		if p.responsavel == "funcionario" or not serve.call(p):
			continue
		if not loja.voce_longe() and (float(e.get("parado", 0.0)) < ESPERA_VOCE or p == loja.seu_pedido()):
			continue
		return e["cliente"]
	return null


func na_rua() -> bool:
	return motoboys.any(func(m): return not m.viagem.is_empty())


func tem_pedido(numero: int) -> bool:
	return na_cozinha().any(func(e): return (e["pedido"] as Pedido).numero == numero)


## Pra quem levar o prato pronto `numero`: o entregador livre (null = não é delivery, ou todos na rua).
func quem_recebe(numero: int) -> Cliente:
	var m := motoboy_livre()
	if m == null:
		return null
	for c: Cliente in na_calcada():
		if c.numero == numero and not na_cozinha().any(func(e): return (e.has("festa") or e.has("pessoal")) and e["cliente"] == c):
			c.global_position = m.alvo.global_position
			return c
	return null


## Ninguém pra levar, nem hoje nem depois: demitido ou em curso.
func sem_entregador() -> bool:
	return motoboys.all(func(m): return m.ausente())


## Não vai dar pra entregar: o cliente de casa desiste, e conta como um freguês perdido.
func cancelar(e: Dictionary) -> void:
	var p: Pedido = e["pedido"]
	if e.has("pessoal") and is_same(e, pessoal):
		_limpar_pessoal()
	_tirar_da_cozinha(e, "feito")
	pedidos.erase(e)
	for l in loja.lanches_prontos.duplicate():
		if is_instance_valid(l) and int(l.lanche.get("numero", 0)) == p.numero:
			loja.lanche_pronto_retirado(l)
	if e.has("festa"):
		return  # a festa inteira conta como um freguês só (FreteDaCasa)
	Jogo.registrar_perda()
	Eventos.avisar(Dados.t("aviso_delivery_cancelado", {"n": p.numero}), "ruim")


func _tirar_da_cozinha(e: Dictionary, estado: String) -> void:
	e["estado"] = estado
	loja.tickets.erase(e["pedido"])
	if is_instance_valid(e.get("cliente")):
		(e["cliente"] as Cliente).estado = "saindo"  # quem estava fazendo larga
		(e["cliente"] as Cliente).queue_free()
	Eventos.pedidos_mudaram.emit()


## Nada pendente: a loja pode fechar o dia.
func ocioso() -> bool:
	return pessoal.is_empty() and motoboys.all(func(m): return m.viagem.is_empty() and m.carga.is_empty()) and na_cozinha().is_empty() and not (loja.frete != null and loja.frete.na_estrada())


## O jogador vai pra outra unidade: quem está na rua entrega e volta; devolve quantos pedidos ficaram na cozinha.
func encerrar_viagens() -> int:
	for m: Motoboy in motoboys:
		if m.viagem.is_empty() and not m.carga.is_empty():
			partir(m)
		while not m.viagem.is_empty():
			if not m.viagem.has("pagamento"):
				_chegou(m, m.viagem)
			if not _proxima_parada(m):
				_voltou(m, m.viagem)
	return na_cozinha().size()


## Dia novo: a lista do dia anterior some (o dia só fecha com tudo entregue).
func novo_dia() -> void:
	if not pessoal.is_empty():
		cancelar(pessoal)
	pedidos = pedidos.filter(func(e): return e["estado"] != "feito")
	_proximo = float(cfg().get("primeiro", 20.0))


func novo_pedido(endereco := {}) -> Dictionary:
	var possiveis := loja.receitas_pra_pedir()
	if possiveis.is_empty():
		return {}
	if endereco.is_empty():
		var lista := enderecos()
		endereco = lista[_rng.randi() % lista.size()]
	loja._numero_cliente += 1
	var p := Pedido.gerar(Dados.ramo(Jogo.ramo), _rng, Dados.clientes, false, possiveis, [], [])
	Bebidas.tirar_alcool(p)  # não dá pra saber quem abre a porta: entrega vai sempre sem álcool
	p.numero = loja._numero_cliente
	p.responsavel = "jogador"
	p.delivery = str(endereco["nome"])
	Embalagens.ajustar(loja, p, _rng, true)
	var viagem: Dictionary = cfg().get("viagem", {})
	var e := {"pedido": p, "endereco": endereco, "estado": "cozinha", "criado": loja.tempo_dia,
		"previsto": float(viagem.get(str(endereco["faixa"]), 45.0)), "cozinha": float(cfg().get("tempo_cozinha", 75.0))}
	var c := NaCalcada.new()
	c.name = "Entrega%d" % p.numero
	c.delivery = self
	c.loja = loja
	c.pedido = p
	c.numero = p.numero
	c.estado = "esperando"
	c.collision_layer = 0
	c.collision_mask = 0
	add_child(c)
	e["cliente"] = c
	pedidos.append(e)
	loja.tickets.append(p)
	Eventos.avisar(Dados.t("aviso_delivery_novo", {"n": p.numero, "receita": Dados.nome_receita(p.receita),
		"endereco": endereco["nome"]}), "bom")
	Visuais.tocar("anotar")
	Eventos.pedidos_mudaram.emit()
	return e


## Prazo (em segundos de jogo, desde o pedido) pra chegar no prazo: cozinha + ida.
static func prazo(e: Dictionary) -> float:
	return float(e["cozinha"]) + float(e["previsto"]) / 2.0


func restante(e: Dictionary) -> float:
	return prazo(e) - (loja.tempo_dia - float(e["criado"]))


# --- O jogador e os entregadores ----------------------------------------------------------------

func acao_entregador(j: Jogador, quem: Motoboy = null) -> String:
	if j.segura("lanche") or not _lanche_da_bandeja(j, false).is_empty():
		if pra_moto().is_empty() or cabe_na_moto(j):
			return Dados.t("acao_delivery_sem_pedido")
		return Dados.t("acao_delivery_entregar")
	if j.mao_vazia():
		if quem != null and not quem.carga.is_empty():
			return Dados.t("moto_sai_ja", {"n": quem.carga.size(), "t": Motoboy.cabe()})
		return Dados.t("acao_delivery_mapa")
	return ""


## `quem`: o entregador com quem ele falou (null = o primeiro livre).
func interagir_entregador(j: Jogador, quem: Motoboy = null) -> void:
	var da_bandeja := _lanche_da_bandeja(j, false)
	if (j.segura("lanche") or not da_bandeja.is_empty()) and not pra_moto().is_empty():
		if cabe_na_moto(j) or motoboy_livre() == null:
			return  # todos na rua: o lanche fica na mão
		var lanche := j.esvaziar_mao() if da_bandeja.is_empty() else _lanche_da_bandeja(j, true)
		sair(lanche, quem)
	elif j.mao_vazia():
		if quem != null and not quem.carga.is_empty():
			partir(quem)
		else:
			abrir_mapa()


## Lanche de delivery na bandeja (o primeiro que for de algum pedido pendente).
func _lanche_da_bandeja(j: Jogador, tirar: bool) -> Dictionary:
	for e in pra_moto():
		var l := j.lanche_da_bandeja(int(e["pedido"].numero), tirar)
		if not l.is_empty():
			return l
	return {}


func abrir_mapa() -> void:
	TelaMapa.abrir(loja)


## O lanche vai pro pedido que ele mais acerta (empate: o mais antigo) e a moto sai. Com lugar sobrando no baú e outro pedido na
## cozinha, o entregador espera um pouco pelo próximo.
func sair(lanche: Dictionary, quem: Motoboy = null) -> Dictionary:
	if not pessoal.is_empty() and int(lanche.get("numero", 0)) == int(pessoal["pedido"].numero):
		return {}
	if quem == null or not quem.livre():
		quem = motoboy_livre()
	if quem == null:
		return {}
	var ramo := Dados.ramo(Jogo.ramo)
	var melhor: Dictionary = {}
	var nota_melhor := -1.0
	var numero := int(lanche.get("numero", 0))
	for e in pra_moto():
		var av: Dictionary = (e["pedido"] as Pedido).avaliar(lanche, ramo, false)
		var n := float(av["nota"]) + (10.0 if numero != 0 and numero == (e["pedido"] as Pedido).numero else 0.0)
		if n > nota_melhor:
			nota_melhor = n
			melhor = e
			melhor["avaliacao"] = av
	if melhor.is_empty():
		return {}
	melhor["lanche"] = lanche
	_tirar_da_cozinha(melhor, "rua")
	quem.carga.append(melhor)
	if quem.carga.size() >= Motoboy.cabe() or pra_moto().is_empty():
		partir(quem)
	else:
		quem.espera = float(cfg().get("espera_bau", 20.0))
		Visuais.tocar("encaixe_bom", -6.0)
		Eventos.avisar(Dados.t("moto_espera", {"n": quem.carga.size(), "t": Motoboy.cabe()}))
	return melhor


## Sai com tudo o que está no baú: a mais perto primeiro, e de uma parada pra outra sem voltar na loja.
func partir(quem: Motoboy) -> void:
	var ent := quem.dados
	# rápido e organizado atrasa menos (vale até 2 níveis de rua) e volta antes
	var extra := int(clampf((Carreira.atributo(ent, "velocidade") + Carreira.atributo(ent, "organizacao") - 80.0) / 40.0, 0.0, 2.0))
	var veloz := Jogo.efeito("moto_velocidade", 1.0)
	var paradas := quem.carga
	quem.carga = []
	paradas.sort_custom(func(a, b): return float(a["previsto"]) < float(b["previsto"]))
	var quando := 0.0
	for k in paradas.size():
		var e: Dictionary = paradas[k]
		var r := sortear_resultado(str(e["endereco"]["faixa"]), quem.nivel() + extra, _rng)
		var ida := float(e["previsto"]) / 2.0
		var trecho := ida
		if k > 0:
			var antes: Dictionary = paradas[k - 1]["endereco"]
			var longe := (antes["pos"] as Vector3).distance_to(e["endereco"]["pos"]) / maxf(float(e["endereco"]["dist"]), 1.0)
			trecho = ida * clampf(longe, 0.25, 1.1)
			e["de"] = antes
		e["resultado"] = r["resultado"]
		e["ida"] = trecho * float(r["mult"]) / veloz
		quando += float(e["ida"])
		e["ate"] = quando  # s da loja até esta porta, contando as paradas de antes
		e["volta"] = ida * clampf(Carreira.mult_tempo(ent) * Carreira.trait_mult(ent, "tempo_mult"), 0.4, 1.4) / veloz
		e["t"] = 0.0
		e["saiu"] = loja.tempo_dia
	quem.viagem = paradas[0]
	quem.fila = paradas.slice(1)
	quem.feitas = []
	quem.atualizar_presenca()
	quem.animar_saida()
	if paradas.size() == 1:
		Eventos.avisar(Dados.t("aviso_delivery_saiu", {"n": (paradas[0]["pedido"] as Pedido).numero, "endereco": paradas[0]["endereco"]["nome"]}))
	else:
		Eventos.avisar(Dados.t("moto_saiu_com", {"n": paradas.size()}))


## Entregou esta: segue pra próxima do baú. Falso = acabou, é voltar pra loja.
func _proxima_parada(m: Motoboy) -> bool:
	if m.fila.is_empty():
		return false
	m.feitas.append(m.viagem)
	m.viagem = m.fila.pop_front()
	return true


## Sorteio da viagem (tabela do Duet): perto 20/70/10, médio 20/60/20, longe 25/40/35 (antes/prazo/atrasa).
## Cada nível acima do 1 tira 3 pontos do atraso × a distância (perto 1, médio 1,5, longe 2), metade vai
## pra "antes" e metade pra "no prazo", sem descer de 5%.
static func chances(faixa: String, nivel_e: int) -> Array:
	var tabela: Dictionary = cfg().get("chances", {})
	var base: Array = tabela.get(faixa, [0.2, 0.6, 0.2])
	var antes := float(base[0])
	var no_prazo := float(base[1])
	var atrasa := float(base[2])
	var fator := float(cfg().get("fator_distancia", {}).get(faixa, 1.0))
	var tira := minf((float(cfg().get("melhora_nivel", 0.03)) * (nivel_e - 1) + Jogo.efeito("entrega_pontual", 0.0)) * fator, maxf(atrasa - float(cfg().get("atraso_min", 0.05)), 0.0))
	return [antes + tira / 2.0, no_prazo + tira / 2.0, atrasa - tira]


static func sortear_resultado(faixa: String, nivel_e: int, rng: RandomNumberGenerator) -> Dictionary:
	var ch := chances(faixa, nivel_e)
	var s := rng.randf()
	if s < float(ch[0]):
		return {"resultado": "antes", "mult": rng.randf_range(0.7, 0.9)}
	if s < float(ch[0]) + float(ch[1]):
		return {"resultado": "prazo", "mult": rng.randf_range(0.95, 1.05)}
	return {"resultado": "atrasou", "mult": rng.randf_range(1.15, 1.5)}


func _andar(m: Motoboy, delta: float) -> void:
	var e := m.viagem
	e["t"] = float(e["t"]) + delta
	if not e.has("pagamento") and float(e["t"]) >= float(e["ida"]):
		_chegou(m, e)
		if _proxima_parada(m):
			return
	if float(e["t"]) >= float(e["ida"]) + float(e["volta"]):
		_voltou(m, e)


## Chegou no endereço: a nota do lanche junta com a pontualidade (no prazo ou antes = espera cheia;
## cai até zero em 1,5× o prazo). Chegar antes aumenta a gorjeta.
func _chegou(m: Motoboy, e: Dictionary) -> void:
	var total := float(e["saiu"]) - float(e["criado"]) + float(e.get("ate", e["ida"]))
	var p := prazo(e)
	var espera := 1.0 if total <= p else clampf(1.0 - (total - p) / (0.5 * p), 0.0, 1.0)
	var av: Dictionary = e["avaliacao"]
	av["espera"] = espera
	if e.has("de") or m == null:  # nas rotas com paradas e na moto do jogador vale o relógio
		e["resultado"] = "atrasou" if espera < 1.0 else ("antes" if total < p * 0.9 else "prazo")
	var antes := float(cfg().get("bonus_antes", 1.3)) if str(e["resultado"]) == "antes" else 1.0
	var trait_mult := 1.0 if m == null else Carreira.trait_mult(m.dados, "gorjeta_mult") * Carreira.mult_gorjeta(m.dados)
	var sabor := float(av["nota"]) * frescor(float(e.get("ate", e["ida"])))
	e["pagamento"] = Pedido.calcular_pagamento((e["pedido"] as Pedido).preco(e["lanche"], Dados.ramo(Jogo.ramo)),
		sabor, espera, antes * trait_mult * Embalagens.mult_gorjeta(e["pedido"], e["lanche"]) * Jogo.efeito("gorjeta_mult", 1.0))
	var nota := Pedido.nota_final(sabor, espera)
	e["nota"] = nota
	var do_jogador := m == null or bool((e["lanche"] as Dictionary).get("do_jogador", false))
	Jogo.registrar_atendimento(nota, do_jogador)
	if do_jogador:
		Progressao.prato_entregue(Ritmo.complexidade(e["pedido"]), nota)
		Progressao.ganhar("entrega_casa")
	if nota >= 3.0:
		Progressao.serviu((e["pedido"] as Pedido).receita, do_jogador)
	Progressao.contar("atendidos")
	Jogo.contar("delivery")
	Embalagens.recebeu(e["pedido"], e["lanche"], str(e["endereco"]["nome"]))
	Cardapio.serviu((e["pedido"] as Pedido).receita, float(av["nota"]))
	var chave := "aviso_delivery_antes" if str(e["resultado"]) == "antes" else \
		("aviso_delivery_prazo" if espera >= 1.0 else "aviso_delivery_atrasou")
	Eventos.avisar(Dados.t(chave, {"n": (e["pedido"] as Pedido).numero, "endereco": e["endereco"]["nome"]}),
		"ruim" if espera < 1.0 else "bom")


## De volta: o dinheiro fica no balcão, mais uma entrega pro nível dele.
func _voltou(m: Motoboy, ultima: Dictionary) -> void:
	var todas: Array = m.feitas + [ultima]
	m.feitas = []
	m.viagem = {}
	var d := m.dados
	var antes_nivel := m.nivel()
	for k in todas.size():
		var e: Dictionary = todas[k]
		e["estado"] = "feito"
		d["entregas"] = int(d.get("entregas", 0)) + 1
		Carreira.fez(d, "entregar")
		var pg: Dictionary = e["pagamento"]
		if bool(pg.get("paga", false)):
			loja.deixar_dinheiro(LUGAR_ENTREGADOR + Vector3(-3.0 - 0.35 * k, 0, -4.0), float(pg["valor"]), float(pg["gorjeta"]))
	if m.nivel() > antes_nivel:
		Eventos.avisar(Dados.t("aviso_entregador_nivel", {"nome": d.get("nome", ""), "n": m.nivel()}), "bom")
	m.animar_volta()
	Eventos.pedidos_mudaram.emit()
	if not Jogo.funcionarios.any(func(f): return is_same(f, d)):
		_atualizar_presenca()  # saiu da equipe no meio da entrega: agora sim, vai embora
