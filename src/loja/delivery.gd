class_name Delivery
extends Node3D
## Delivery com o entregador da loja (decisão do Diego): chega um pedido sem cliente no balcão, com o
## endereço no mapa e o prazo. A cozinha faz como sempre, você entrega o lanche pro entregador (ele espera
## na calçada, do lado da moto) e ele sai pela rua. A viagem é fora da tela: no mapa, a motinho anda até o
## pino e volta. Cada viagem sorteia se chega antes, no prazo ou atrasa; longe atrasa mais, e o nível do
## entregador (sobe com as entregas) ajuda justamente nas longe. Volta com o dinheiro e deixa no balcão.
## Números em config.json ("delivery"); endereços são os marcadores do Duet na cidade 2.

const PARADA_MOTO := Vector3(5.6, 0, 11.7)  # na calçada, do lado da porta, de frente pra rua
const LUGAR_ENTREGADOR := Vector3(4.2, 0, 10.6)
const SAIDA_X := 48.0  # some no fim da quadra
const TEMPO_MANOBRA := 2.6
const RAIO_RODA := 0.2  # rodas da moto da Marin (1,48 m)

var loja: Loja
var pedidos: Array = []  # ver _novo_pedido
var _proximo := 20.0
var _rng := RandomNumberGenerator.new()
var _corpo: Node3D  # o entregador em pé, esperando
var _moto: Node3D
var _moto_parada: Node3D
var _moto_andando: Node3D
var _rodas: Array = []
var _pos_antes := Vector3.ZERO
var _alvo: StaticBody3D  # onde o jogador mira pra entregar o lanche
var _viagem: Dictionary = {}  # a entrega na rua agora ({} = em casa)
var _endereco_ruas: Array:  # no idioma de agora
	get: return cfg().get("ruas", ["Rua das Acácias"])


func _ready() -> void:
	name = "Delivery"
	_rng.randomize()
	_proximo = float(cfg().get("primeiro", 20.0))
	_montar()
	_atualizar_presenca()
	Eventos.funcionario_contratado.connect(func(_c): _atualizar_presenca())
	Eventos.funcionario_saiu.connect(func(_c): _atualizar_presenca())


static func cfg() -> Dictionary:
	return Dados.cfg("delivery", {})


func ativo() -> bool:
	var d := dados_entregador()
	return not d.is_empty() and not Carreira.em_treino(d)


func dados_entregador() -> Dictionary:
	for f in Jogo.funcionarios:
		if str(f.get("funcao", "")) == "entregador":
			return f
	return {}


## Nível do entregador (1 a 5), pelas entregas feitas.
static func nivel_de(entregas: int) -> int:
	var n := 1
	for limite in cfg().get("niveis_entregas", [5, 15, 30, 50]):
		if entregas >= int(limite):
			n += 1
	return n


func nivel() -> int:
	return nivel_de(int(dados_entregador().get("entregas", 0)))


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

func _process(delta: float) -> void:
	if _moto != null and _moto.visible and _moto_andando.visible:
		_girar_rodas()
	if not ativo():
		return
	if Jogo.fase == "aberta" and (loja.tutorial == null or not is_instance_valid(loja.tutorial)):
		_proximo -= delta
		if _proximo <= 0.0:
			var iv: Array = cfg().get("intervalo", [40, 70])
			_proximo = _rng.randf_range(float(iv[0]), float(iv[1])) * DiaEspecial.mult_delivery()
			if na_cozinha().size() < int(cfg().get("max_ativos", 2)):
				novo_pedido()
	if not _viagem.is_empty():
		_andar(delta)


## Pedidos que ainda estão sendo feitos (o entregador espera o lanche).
func na_cozinha() -> Array:
	return pedidos.filter(func(e): return e["estado"] == "cozinha")


## Nada pendente: a loja pode fechar o dia.
func ocioso() -> bool:
	return _viagem.is_empty() and na_cozinha().is_empty()


## Dia novo: a lista do dia anterior some (o dia só fecha com tudo entregue).
func novo_dia() -> void:
	pedidos = pedidos.filter(func(e): return e["estado"] != "feito")
	_proximo = float(cfg().get("primeiro", 20.0))


func novo_pedido(endereco := {}) -> Dictionary:
	var possiveis := loja.receitas_possiveis()
	if possiveis.is_empty():
		return {}
	if endereco.is_empty():
		var lista := enderecos()
		endereco = lista[_rng.randi() % lista.size()]
	loja._numero_cliente += 1
	var p := Pedido.gerar(Dados.ramo(Jogo.ramo), _rng, Dados.clientes, false, possiveis, [], [])
	p.numero = loja._numero_cliente
	p.responsavel = "jogador"
	p.delivery = str(endereco["nome"])
	var viagem: Dictionary = cfg().get("viagem", {})
	var e := {"pedido": p, "endereco": endereco, "estado": "cozinha", "criado": loja.tempo_dia,
		"previsto": float(viagem.get(str(endereco["faixa"]), 45.0)), "cozinha": float(cfg().get("tempo_cozinha", 75.0))}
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


# --- O entregador e a moto ----------------------------------------------------------------------

func _montar() -> void:
	# moto da Marin: parada sozinha na guia; na rua vai a versão com o entregador sentado
	_moto = Node3D.new()
	_moto.name = "Moto"
	add_child(_moto)
	_moto_parada = _carregar_moto("moto")
	_moto_andando = _carregar_moto("moto_entregador")
	_moto_andando.visible = false
	for lado in ["roda_frente", "roda_tras"]:
		var partes := _moto_andando.find_children(lado + "*", "MeshInstance3D", true, false)
		if not partes.is_empty():
			_rodas.append(MotoJogador.montar_roda(_moto_andando, partes))
	_moto.position = PARADA_MOTO
	_moto.rotation.y = -PI / 2.0  # de lado, como quem estaciona na guia, com a frente (-Z) pra direita da rua
	var alvo := _AlvoEntregador.new()
	alvo.delivery = self
	_alvo = alvo
	_alvo.name = "Entregador"
	_alvo.collision_layer = 2
	_alvo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	forma.shape = cap
	forma.position.y = 0.85
	_alvo.add_child(forma)
	add_child(_alvo)
	_alvo.position = LUGAR_ENTREGADOR
	_alvo.rotation.y = PI * 0.25  # olhando pra porta (a frente do modelo é o -Z)


func _carregar_moto(id: String) -> Node3D:
	var c := "res://assets/modelos/veiculos/%s.glb" % id
	var m: Node3D = (load(c) as PackedScene).instantiate() if ResourceLoader.exists(c) \
		else Visuais.placeholder(Vector3(0.63, 1.06, 1.48), {"cor": Color("#3A78C8")})
	m.name = id
	_moto.add_child(m)
	return m


## Na rua aparece a moto com o entregador montado; parada, só a moto (ele fica em pé do lado).
func _moto_na_rua(sim: bool) -> void:
	_moto_parada.visible = not sim
	_moto_andando.visible = sim


## Rodas giram pelo eixo (X local) conforme a distância andada: sem patinar.
func _girar_rodas() -> void:
	var anda := _moto.position.distance_to(_pos_antes)
	_pos_antes = _moto.position
	if anda <= 0.0 or anda > 5.0:
		return
	for r in _rodas:
		MotoJogador.girar_roda(r, anda)


func _atualizar_presenca() -> void:
	var tem := ativo()
	_moto.visible = tem
	_alvo.process_mode = Node.PROCESS_MODE_INHERIT if tem else Node.PROCESS_MODE_DISABLED
	_alvo.collision_layer = 2 if tem and _viagem.is_empty() else 0
	if tem and _corpo == null:
		var d := dados_entregador()
		_corpo = Visuais.modelo("personagem", Jogo.modelo_funcionario("entregador", str(d.get("sexo", ""))), "",
			Vector3(0.6, 1.6, 0.6), {"cor": Color("#3A78C8")})
		_alvo.add_child(_corpo)
		Visuais.animar(_corpo, "parado")
	if _corpo != null:
		_corpo.visible = tem and _viagem.is_empty()


func acao_entregador(j: Jogador) -> String:
	if j.segura("lanche") or not _lanche_da_bandeja(j, false).is_empty():
		if na_cozinha().is_empty():
			return Dados.t("acao_delivery_sem_pedido")
		return Dados.t("acao_delivery_entregar")
	if j.mao_vazia():
		return Dados.t("acao_delivery_mapa")
	return ""


func interagir_entregador(j: Jogador) -> void:
	var da_bandeja := _lanche_da_bandeja(j, false)
	if (j.segura("lanche") or not da_bandeja.is_empty()) and not na_cozinha().is_empty():
		var lanche := j.esvaziar_mao() if da_bandeja.is_empty() else _lanche_da_bandeja(j, true)
		sair(lanche)
	elif j.mao_vazia():
		abrir_mapa()


## Lanche de delivery na bandeja (o primeiro que for de algum pedido pendente).
func _lanche_da_bandeja(j: Jogador, tirar: bool) -> Dictionary:
	for e in na_cozinha():
		var l := j.lanche_da_bandeja(int(e["pedido"].numero), tirar)
		if not l.is_empty():
			return l
	return {}


func abrir_mapa() -> void:
	var t := TelaMapa.new()
	t.loja = loja
	loja.abrir_tela(t)


## O lanche vai pro pedido que ele mais acerta (empate: o mais antigo) e a moto sai.
func sair(lanche: Dictionary) -> Dictionary:
	var ramo := Dados.ramo(Jogo.ramo)
	var melhor: Dictionary = {}
	var nota_melhor := -1.0
	var numero := int(lanche.get("numero", 0))
	for e in na_cozinha():
		var av: Dictionary = (e["pedido"] as Pedido).avaliar(lanche, ramo, false)
		var n := float(av["nota"]) + (10.0 if numero != 0 and numero == (e["pedido"] as Pedido).numero else 0.0)
		if n > nota_melhor:
			nota_melhor = n
			melhor = e
			melhor["avaliacao"] = av
	if melhor.is_empty():
		return {}
	melhor["lanche"] = lanche
	melhor["estado"] = "rua"
	loja.tickets.erase(melhor["pedido"])
	Eventos.pedidos_mudaram.emit()
	var ent := dados_entregador()
	# rápido e organizado atrasa menos (vale até 2 níveis de rua) e volta antes
	var extra := int(clampf((Carreira.atributo(ent, "velocidade") + Carreira.atributo(ent, "organizacao") - 80.0) / 40.0, 0.0, 2.0))
	var r := sortear_resultado(str(melhor["endereco"]["faixa"]), nivel() + extra, _rng)
	melhor["resultado"] = r["resultado"]
	var ida := float(melhor["previsto"]) / 2.0
	melhor["ida"] = ida * float(r["mult"])
	melhor["volta"] = ida * clampf(Carreira.mult_tempo(ent) * Carreira.trait_mult(ent, "tempo_mult"), 0.4, 1.4)
	melhor["t"] = 0.0
	melhor["saiu"] = loja.tempo_dia
	_viagem = melhor
	_atualizar_presenca()
	_animar_saida()
	Eventos.avisar(Dados.t("aviso_delivery_saiu", {"n": (melhor["pedido"] as Pedido).numero, "endereco": melhor["endereco"]["nome"]}))
	return melhor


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
	var tira := minf(float(cfg().get("melhora_nivel", 0.03)) * (nivel_e - 1) * fator, maxf(atrasa - float(cfg().get("atraso_min", 0.05)), 0.0))
	return [antes + tira / 2.0, no_prazo + tira / 2.0, atrasa - tira]


static func sortear_resultado(faixa: String, nivel_e: int, rng: RandomNumberGenerator) -> Dictionary:
	var ch := chances(faixa, nivel_e)
	var s := rng.randf()
	if s < float(ch[0]):
		return {"resultado": "antes", "mult": rng.randf_range(0.7, 0.9)}
	if s < float(ch[0]) + float(ch[1]):
		return {"resultado": "prazo", "mult": rng.randf_range(0.95, 1.05)}
	return {"resultado": "atrasou", "mult": rng.randf_range(1.15, 1.5)}


func _andar(delta: float) -> void:
	var e := _viagem
	e["t"] = float(e["t"]) + delta
	if not e.has("pagamento") and float(e["t"]) >= float(e["ida"]):
		_chegou(e)
	if float(e["t"]) >= float(e["ida"]) + float(e["volta"]):
		_voltou(e)


## Chegou no endereço: a nota do lanche junta com a pontualidade (no prazo ou antes = espera cheia;
## cai até zero em 1,5× o prazo). Chegar antes aumenta a gorjeta.
func _chegou(e: Dictionary) -> void:
	var total := float(e["saiu"]) - float(e["criado"]) + float(e["ida"])
	var p := prazo(e)
	var espera := 1.0 if total <= p else clampf(1.0 - (total - p) / (0.5 * p), 0.0, 1.0)
	var av: Dictionary = e["avaliacao"]
	av["espera"] = espera
	var antes := float(cfg().get("bonus_antes", 1.3)) if str(e["resultado"]) == "antes" else 1.0
	var trait_mult := Carreira.trait_mult(dados_entregador(), "gorjeta_mult") * Carreira.mult_gorjeta(dados_entregador())
	e["pagamento"] = Pedido.calcular_pagamento((e["pedido"] as Pedido).preco(e["lanche"], Dados.ramo(Jogo.ramo)),
		float(av["nota"]), espera, antes * trait_mult * Jogo.efeito("gorjeta_mult", 1.0))
	var nota := Pedido.nota_final(float(av["nota"]), espera)
	e["nota"] = nota
	Jogo.registrar_atendimento(nota)
	Jogo.contar("delivery")
	Cardapio.serviu((e["pedido"] as Pedido).receita, float(av["nota"]))
	var chave := "aviso_delivery_antes" if str(e["resultado"]) == "antes" else \
		("aviso_delivery_prazo" if espera >= 1.0 else "aviso_delivery_atrasou")
	Eventos.avisar(Dados.t(chave, {"n": (e["pedido"] as Pedido).numero, "endereco": e["endereco"]["nome"]}),
		"ruim" if espera < 1.0 else "bom")


## De volta: o dinheiro fica no balcão, mais uma entrega pro nível dele.
func _voltou(e: Dictionary) -> void:
	e["estado"] = "feito"
	_viagem = {}
	var d := dados_entregador()
	var antes_nivel := nivel()
	d["entregas"] = int(d.get("entregas", 0)) + 1
	Carreira.fez(d, "entregar")
	if nivel() > antes_nivel:
		Eventos.avisar(Dados.t("aviso_entregador_nivel", {"nome": d.get("nome", ""), "n": nivel()}), "bom")
	var pg: Dictionary = e["pagamento"]
	if bool(pg.get("paga", false)):
		loja.deixar_dinheiro(LUGAR_ENTREGADOR + Vector3(-3.0, 0, -4.0), float(pg["valor"]), float(pg["gorjeta"]))
	_animar_volta()
	Eventos.pedidos_mudaram.emit()


func _animar_saida() -> void:
	if not is_inside_tree():
		return
	_moto_na_rua(true)
	Visuais.tocar_em("moto_saindo", _moto.global_position)
	var tw := create_tween()
	tw.tween_property(_moto, "position", Vector3(PARADA_MOTO.x + 1.5, loja.altura_rua(), 14.6), 0.8)
	tw.tween_property(_moto, "position", Vector3(SAIDA_X, loja.altura_rua(), 14.6), TEMPO_MANOBRA).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_moto.visible = false
		_moto_na_rua(false))


func _animar_volta() -> void:
	if not is_inside_tree():
		_atualizar_presenca()
		_moto.position = PARADA_MOTO
		return
	_moto.visible = true
	_moto_na_rua(true)
	_moto.position = Vector3(-SAIDA_X, loja.altura_rua(), 14.6)
	_pos_antes = _moto.position
	Visuais.tocar_em("moto_chegando", PARADA_MOTO + global_position)
	var tw := create_tween()
	tw.tween_property(_moto, "position", Vector3(PARADA_MOTO.x - 1.5, loja.altura_rua(), 14.6), TEMPO_MANOBRA).set_ease(Tween.EASE_OUT)
	tw.tween_property(_moto, "position", PARADA_MOTO, 0.8)
	tw.tween_callback(func():
		_moto_na_rua(false)
		Visuais.tocar_em("sino_moto", _moto.global_position)
		_atualizar_presenca())


## Onde a moto está no mapa (0 = loja, 1 = endereço), pra desenhar a motinha andando.
func progresso_viagem() -> float:
	if _viagem.is_empty():
		return 0.0
	var t := float(_viagem["t"])
	var ida := float(_viagem["ida"])
	if t <= ida:
		return t / ida
	return clampf(1.0 - (t - ida) / float(_viagem["volta"]), 0.0, 1.0)


func viagem() -> Dictionary:
	return _viagem


## O alvo de mira do entregador (o jogador acha quem tem acao/interagir).
class _AlvoEntregador:
	extends StaticBody3D
	var delivery: Delivery

	func acao(j: Jogador) -> String:
		return delivery.acao_entregador(j)

	func interagir(j: Jogador) -> void:
		delivery.interagir_entregador(j)
