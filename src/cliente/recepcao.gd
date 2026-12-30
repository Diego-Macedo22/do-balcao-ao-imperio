class_name Recepcao
extends Node
## Grupos que querem mesa: chegam (família, amigos, trabalho, aniversário ou VIP), esperam na entrada, seguem você até uma mesa
## com lugar pra todo mundo e pedem sentados. O balcão continua igual: isto é a mais. Regras em data/grupos.json, textos gr_*.
## Só vem grupo que cabe AGORA nas cadeiras livres de uma mesa, e essa mesa fica guardada pra ele desde a porta.
## A equipe também recebe: atendente, garçom e gerente levam pra mesa e anotam se você não for (Ajudante._receber_turma).

const ALCANCE_MESA := 1.5  # m da beirada da mesa até quem está sentando a turma
const REVER_ROTA_S := 0.45

static var _regras := {}

var loja: Loja
var grupos: Array[GrupoMesa] = []  # os que ainda não pediram
var conduzindo: GrupoMesa = null  # quem está atrás de você

var _alvo: AlvoMesa
var _marcas: Array[Node3D] = []
var _rever := 0.0
var _guardadas := {}  # mesa -> Turma: desde a porta até sentar, ninguém mais usa as cadeiras dela
var _ver_guardadas := 0.0


## A mesa na mira de quem está levando uma turma: pro jogador é um alvo como outro qualquer.
class AlvoMesa extends Node3D:
	var recepcao: Recepcao
	var mesa: ObjetoLoja

	func acao(_j: Jogador) -> String:
		return recepcao.acao_mesa(mesa)

	func interagir(_j: Jogador) -> void:
		if acao(_j) != "" and not acao(_j).begins_with("!"):
			recepcao.sentar(recepcao.conduzindo, mesa)


static func regras() -> Dictionary:
	if _regras.is_empty():
		_regras = Dados._ler("res://data/grupos.json")
	return _regras


func _ready() -> void:
	name = "Recepcao"
	_alvo = AlvoMesa.new()
	_alvo.recepcao = self
	add_child(_alvo)


# --- Quem chega ----------------------------------------------------------------------------------------------

## Vem um grupo no lugar do próximo freguês? `cabem`: quantos clientes a loja ainda aguenta.
func sortear(rng: RandomNumberGenerator, cabem: int) -> bool:
	var r := regras()
	if not Bairro.ligado() or Conversas.calado or Escola.ainda_aprendendo() or Jogo.dia < int(r["dia"]) or not grupos.is_empty() \
			or loja.professor() != null or is_instance_valid(loja.tutorial) or is_instance_valid(loja.dia_zero) or loja.receitas_pra_pedir().is_empty():
		return false
	if loja.voce_longe() and not _tem_quem_receba():
		return false
	if _sortear_vip(rng, cabem):
		return true
	var correria := DiaEspecial.eh_rush(loja.fracao_do_dia())
	if int(Conversas.hoje().get("grupos", 0)) >= int(r["por_dia"]) or rng.randf() > float(r["chance_correria" if correria else "chance"]):
		return false
	var limite := mini(maior_livre(), cabem + int(r["acima_do_limite"]))
	if limite < 2:
		return false
	var total := 0.0
	var pesos: Dictionary = r["pesos"]
	for k: String in pesos:
		total += float(pesos[k]) if int(k) <= limite else 0.0
	var s := rng.randf() * total
	for k: String in pesos:
		if int(k) > limite:
			continue
		s -= float(pesos[k])
		if s <= 0.0:
			chegar(int(k), rng)
			return true
	return false


func _sortear_vip(rng: RandomNumberGenerator, cabem: int) -> bool:
	var v: Dictionary = regras()["vip"]
	if Jogo.dia < int(v["dia"]) or Jogo.reputacao < float(v["reputacao"]) or int(Conversas.hoje().get("vips", 0)) >= int(v["por_dia"]) \
			or rng.randf() > float(v["chance"]):
		return false
	var lugares := maior_livre(true)
	if lugares < 2 and tem_mesa_vip():
		return false  # a mesa VIP está ocupada: ele nem vem
	if lugares < 2:  # sem mesa VIP: de vez em quando você fica sabendo o que perdeu
		var ultimo := int(Conversas.estado().get("vip_passou", -99))
		if Jogo.dia - ultimo >= int(v["falta_mesa_dias"]):
			Conversas.estado()["vip_passou"] = Jogo.dia
			Eventos.avisar(Dados.t("gr_vip_sem_mesa"), "info")
		return false
	var perfis: Dictionary = v["perfis"]
	var cabe: Array = perfis.keys().filter(func(k): return (perfis[k] as Array).size() <= mini(lugares, cabem + int(regras()["acima_do_limite"])))
	if cabe.is_empty():
		return false
	chegar_vip(str(cabe[rng.randi() % cabe.size()]), rng)
	return true


## null = nenhuma mesa tem `n` cadeiras livres agora: grupo assim não vem.
func chegar(n: int, rng: RandomNumberGenerator, tipo := "") -> GrupoMesa:
	if maior_livre() < n:
		return null
	if tipo == "":
		var tipos: Dictionary = regras()["tipos"]
		var pode: Array = []
		for k: String in tipos:
			if n >= int(tipos[k]["min"]) and n <= int(tipos[k]["max"]):
				for i in int(tipos[k]["peso"]):
					pode.append(k)
		tipo = str(pode[rng.randi() % pode.size()]) if not pode.is_empty() else "amigos"
	Conversas.hoje()["grupos"] = int(Conversas.hoje().get("grupos", 0)) + 1
	return _entrar(GrupoMesa.montar(tipo, n, rng), rng)


func chegar_vip(perfil: String, rng: RandomNumberGenerator) -> GrupoMesa:
	var g := GrupoMesa.montar_vip(perfil)
	if maior_livre(true) < g.pessoas.size():
		return null
	Conversas.hoje()["vips"] = int(Conversas.hoje().get("vips", 0)) + 1
	return _entrar(g, rng)


func _entrar(g: GrupoMesa, rng: RandomNumberGenerator) -> GrupoMesa:
	var receitas := Escola.filtrar_receitas(loja.receitas_pra_pedir())
	for i in g.pessoas.size():
		loja._numero_cliente += 1
		var p := Pedido.gerar(Dados.ramo(Jogo.ramo), rng, Dados.clientes, loja.fritadeira != null, receitas, loja.sabores_disponiveis(), loja.extras_disponiveis())
		if g.vip != "":
			_pedido_vip(p, receitas, rng)
		loja._entrar(p, "normal", {}, false, g)
	grupos.append(g)
	guardar(g, melhor_mesa(g))
	loja._proximo_cliente *= 0.6 * g.pessoas.size()  # vieram vários de uma vez: a rua dá um respiro
	var pontos := _pontos_de_espera(g.pessoas.size())
	for i in g.membros.size():
		(g.membros[i] as Cliente).ir_para(pontos[i])
	Eventos.avisar(Dados.t("gr_vip_chegou" if g.vip != "" else "gr_chegou", {"nome": g.nome, "n": g.pessoas.size()}), "bom" if g.vip != "" else "info")
	if g.vip != "":
		Visuais.tocar("comemoracao", -8.0)
	if not Conversas.estado().has("grupo_explicado"):
		Conversas.estado()["grupo_explicado"] = true
		Eventos.avisar(Dados.t("gr_primeira"), "info")
	Eventos.pedidos_mudaram.emit()
	return g


## VIP pede o que a casa tem de melhor, com tudo junto.
func _pedido_vip(p: Pedido, receitas: Array, rng: RandomNumberGenerator) -> void:
	var ramo := Dados.ramo(Jogo.ramo)
	var caros := receitas.duplicate()
	caros.sort_custom(func(a, b): return float(ramo["cardapio"][a].get("preco", 0)) > float(ramo["cardapio"][b].get("preco", 0)))
	p.receita = str(caros[rng.randi() % mini(3, caros.size())])
	p.sem.clear()
	p.mais.clear()
	p.pedacos = Pedido.sortear_pedacos(ramo, rng) if str(ramo["cardapio"][p.receita].get("prato", "")) == "pizza" else 0
	p.fritas = loja.fritadeira != null and Pedido.aceita_fritas(p.receita, ramo) and not (ramo.get("acompanhamentos", {}).get("fritas", {}) as Dictionary).is_empty()
	var beb := loja.sabores_disponiveis()
	p.bebida = str(beb[rng.randi() % beb.size()]) if not beb.is_empty() else ""
	var ext := loja.extras_disponiveis()
	p.extra = str(ext[rng.randi() % ext.size()]) if not ext.is_empty() and Pedido.aceita_fritas(p.receita, ramo) else ""


## Do lado de dentro da porta, pro lado que tiver mais espaço, sem tapar a passagem.
func _pontos_de_espera(n: int) -> Array[Vector3]:
	var melhor: Array[Vector3] = []
	var menor := INF
	for lado in [-1.0, 1.0]:
		var pts: Array[Vector3] = []
		var erro := 0.0
		for i in n:
			var p: Vector3 = loja.porta_entrada + Vector3(lado * (1.35 + 0.8 * (i % 3)), 0, -0.95 - 0.8 * (i / 3))
			var q: Vector3 = loja.ponto_livre_perto(p)
			erro += p.distance_to(q)
			pts.append(q)
		if erro < menor:
			menor = erro
			melhor = pts
	return melhor


# --- Mesas ---------------------------------------------------------------------------------------------------

static func eh_vip(mesa: Variant) -> bool:
	return mesa is ObjetoLoja and is_instance_valid(mesa) and bool(Dados.peca((mesa as ObjetoLoja).id_peca).get("vip", false))


func tem_mesa_vip() -> bool:
	return loja.pecas.any(func(o): return eh_vip(o))


## O maior grupo que senta junto agora: as cadeiras livres da mesa que tem mais.
func maior_livre(vip := false) -> int:
	var conta := livres(vip)
	return int(conta.values().max()) if not conta.is_empty() else 0


## Cadeiras livres por mesa, só das mesas que servem pra esse tipo de grupo: {mesa: n}. Mesa guardada só conta pro dono dela.
func livres(vip := false, para: Turma = null) -> Dictionary:
	var conta := {}
	for l: Dictionary in loja.lugares_livres():
		if eh_vip(l["mesa"]) == vip and _pode_usar(l["mesa"], para):
			conta[l["mesa"]] = int(conta.get(l["mesa"], 0)) + 1
	return conta


## A mesa guardada pra eles; sem ela (vendida, em obra), a menor em que cabem agora: a grande fica pra quem precisa.
func melhor_mesa(g: GrupoMesa) -> ObjetoLoja:
	var melhor: ObjetoLoja = null
	var conta := livres(g.vip != "", g)
	for m: ObjetoLoja in conta:
		if _guardadas.get(m) == g and int(conta[m]) >= g.vivos().size():
			return m
		if int(conta[m]) >= g.vivos().size() and (melhor == null or int(conta[m]) < int(conta[melhor])):
			melhor = m
	return melhor


## Quem vem sozinho (ou em turma de balcão) não senta na mesa VIP nem na guardada pra outra turma.
func deixa_sentar(lugar: Dictionary, turma: Turma = null) -> bool:
	return not eh_vip(lugar["mesa"]) and _pode_usar(lugar["mesa"], turma)


func guardar(t: Turma, mesa: ObjetoLoja) -> void:
	soltar_mesa(t)
	if mesa != null:
		_guardadas[mesa] = t


func soltar_mesa(t: Turma) -> void:
	for m in _guardadas.keys():
		if not is_instance_valid(m) or _guardadas[m] == t:
			_guardadas.erase(m)


func mesa_guardada(t: Turma) -> ObjetoLoja:
	for m in _guardadas:
		if is_instance_valid(m) and _guardadas[m] == t:
			return m
	return null


func _pode_usar(mesa: ObjetoLoja, turma: Turma) -> bool:
	return not _guardadas.has(mesa) or _guardadas[mesa] == turma


## A mesa de quem está na porta saiu do lugar? Guarda outra. Turma de balcão que já pediu (ou foi embora) solta a dela.
func _conferir_guardadas() -> void:
	for g in grupos:
		if g.fase in ["chegando", "esperando", "seguindo"]:
			var m := melhor_mesa(g)
			if m == null or m != mesa_guardada(g):
				guardar(g, m)
	for m in _guardadas.keys():
		var t: Turma = _guardadas[m]
		if not is_instance_valid(m) or t.lider() == null or (not t is GrupoMesa and t.lider().estado not in ["entrando", "fila", "balcao"]):
			_guardadas.erase(m)


## A mesa na frente de quem está levando a turma (ou indo anotar), em qualquer câmera.
func mesa_perto(j: Jogador) -> ObjetoLoja:
	var frente := -j.global_basis.z * Vector3(1, 0, 1)
	var melhor: ObjetoLoja = null
	var menor := INF
	for o in loja.pecas:
		if not is_instance_valid(o) or not loja.eh_mesa(o) or absf(o.global_position.y - j.global_position.y) > 1.5:
			continue
		var l: Vector3 = (o as ObjetoLoja).to_local(j.global_position)
		var t: Vector3 = (o as ObjetoLoja).tamanho
		var perto := Vector3(clampf(l.x, -t.x / 2.0, t.x / 2.0), l.y, clampf(l.z, -t.z / 2.0, t.z / 2.0))
		var v: Vector3 = ((o as ObjetoLoja).to_global(perto) - j.global_position) * Vector3(1, 0, 1)
		if v.length() > ALCANCE_MESA:
			continue
		var nota := v.length() - 0.8 * frente.dot(v.normalized())
		if nota < menor:
			menor = nota
			melhor = o
	return melhor


# --- O que o jogador pode fazer ------------------------------------------------------------------------------

## O alvo que a recepção põe na mira: a mesa, quando a turma está atrás de você; ou a turma sentada, mirando a mesa dela.
func alvo(j: Jogador, atual: Node) -> Node:
	if conduzindo != null:
		var m := mesa_perto(j)
		if m == null:
			return atual
		_alvo.mesa = m
		_alvo.global_position = m.global_position
		return _alvo
	if grupos.is_empty() or (atual != null and str(atual.acao(j)) != ""):
		return atual
	for g in grupos:
		if g.fase == "pedir" and g.lider() != null and mesa_perto(j) == g.mesa:
			return g.lider()
	return atual


func acao_mesa(m: ObjetoLoja) -> String:
	if conduzindo == null or m == null or not is_instance_valid(m):
		return ""
	var n := conduzindo.vivos().size()
	var vip := conduzindo.vip != ""
	if eh_vip(m) and not vip:
		return Dados.t("gr_nao_vip")
	if vip and not eh_vip(m):
		return Dados.t("gr_nao_quer_vip")
	var ha := int(livres(vip, conduzindo).get(m, 0))
	return Dados.t("gr_acao_sentar", {"n": n}) if ha >= n else Dados.t("gr_nao_cabe", {"livres": ha, "n": n})


func acao(c: Cliente) -> String:
	var g := c.turma as GrupoMesa
	var n := g.vivos().size()
	match g.fase:
		"esperando":
			if conduzindo != null:
				return ""
			if melhor_mesa(g) == null:
				return Dados.t("gr_nao_sem_vip" if g.vip != "" else "gr_nao_sem_mesa", {"n": n})
			return Dados.t("gr_acao_levar", {"n": n})
		"seguindo":
			return Dados.t("gr_acao_esperar")
		"pedir":
			return Dados.t("gr_acao_anotar", {"n": n})
	return ""


func interagir(c: Cliente, j: Jogador) -> void:
	var g := c.turma as GrupoMesa
	match g.fase:
		"esperando":
			if conduzindo == null and melhor_mesa(g) != null:
				levar(g)
		"seguindo":
			esperar_na_entrada(g)
		"pedir":
			var capricho := 1.0
			if j.segura("bloquinho"):
				j.usar_ferramenta()
				capricho = Jogo.efeito("gorjeta_anotar", 1.0)
			anotar(g, "jogador", capricho)


func levar(g: GrupoMesa) -> void:
	conduzindo = g
	g.mudar("seguindo")
	for c: Cliente in g.vivos():
		c.pressa = 1.7
	if g.lider() != null:
		g.lider().falar(Dados.t("gr_fala_seguindo"), 2.0, "feliz")
	Eventos.avisar(Dados.t("gr_seguindo"), "info")
	_marcar_mesas()


func esperar_na_entrada(g: GrupoMesa) -> void:
	_largar_conducao(g)
	g.mudar("esperando")
	var pontos := _pontos_de_espera(g.vivos().size())
	for i in g.vivos().size():
		(g.vivos()[i] as Cliente).ir_para(pontos[i])


func _largar_conducao(g: GrupoMesa) -> void:
	if conduzindo == g:
		conduzindo = null
		_limpar_marcas()
	for c: Cliente in g.vivos():
		c.pressa = 1.0


## Cada um reserva uma cadeira dessa mesa e vai sentar. false = não cabe.
func sentar(g: GrupoMesa, mesa: ObjetoLoja) -> bool:
	if g == null or mesa == null or eh_vip(mesa) != (g.vip != ""):
		return false
	var lugares: Array = loja.lugares_livres().filter(func(l): return l["mesa"] == mesa) if _pode_usar(mesa, g) else []
	var gente := g.vivos()
	if lugares.size() < gente.size():
		return false
	_largar_conducao(g)
	for c: Cliente in gente:
		lugares.sort_custom(func(a, b): return c.global_position.distance_squared_to(a["pos"]) < c.global_position.distance_squared_to(b["pos"]))
		loja.ocupar_assento(c, lugares.pop_front())
		c.pressa = 1.4
		c.ir_sentar()
	g.mesa = mesa
	soltar_mesa(g)
	g.mudar("sentando")
	Visuais.tocar("encaixe_bom", -6.0)
	return true


func anotar(g: GrupoMesa, quem: String, capricho := 1.0) -> void:
	var l := g.lider()
	if l == null or g.fase != "pedir":
		return
	g.mudar("pediu")
	grupos.erase(g)
	l.pedido.capricho = capricho
	l.pedido.fala = g.fala()
	l.falar(g.fala(), 5.0)
	for c: Cliente in g.vivos():
		c.pressa = 1.0
	var n := g.vivos().size()
	loja.anotar_pedido(l, quem)
	Eventos.avisar(Dados.t("gr_anotado", {"n": n}), "bom")


# --- O tempo passando ----------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_ver_guardadas -= delta
	if _ver_guardadas <= 0.0:
		_ver_guardadas = 1.0
		_conferir_guardadas()
	for g in grupos.duplicate():
		_cuidar(g, delta)
	_rever -= delta
	if _rever <= 0.0:
		_rever = REVER_ROTA_S
		_seguir()


func _cuidar(g: GrupoMesa, delta: float) -> void:
	g.na_fase += delta
	var gente := g.vivos()
	if gente.is_empty():
		_esquecer(g)
		return
	var l: Cliente = g.lider()
	match g.fase:
		"chegando":
			if l.chegou() or g.na_fase > 20.0:
				g.mudar("esperando")
				l.falar(Dados.t("gr_fala_vip" if g.vip != "" else "gr_fala_esperando", {"n": gente.size()}), 4.0)
		"esperando":
			if l.nota_espera() < 0.6:
				desistir(g)
			elif loja.voce_longe() and g.na_fase > 6.0 and not _tem_garcom():
				_resolver_sozinhos(g)
		"sentando":
			if gente.all(func(c): return c.sentado):
				g.mudar("pedir")
				l.falar(Dados.t("gr_fala_pedir"), 3.0, "feliz")
				if not loja.voce_longe():
					Eventos.avisar(Dados.t("gr_sentou"), "info")
				Eventos.pedidos_mudaram.emit()
			else:
				for c: Cliente in gente:
					if not c.sentado and c.chegou() and not c._indo_sentar:  # perdeu o rumo no caminho
						c.ir_sentar()
		"pedir":
			if l.nota_espera() < 0.3:
				desistir(g)
			elif loja.voce_longe() and g.na_fase > 6.0 and not _tem_garcom():
				_resolver_sozinhos(g)


## A fila de gente atrás de você: o primeiro segue o jogador e cada um segue o da frente.
func _seguir() -> void:
	if conduzindo == null:
		return
	var j: Jogador = loja.jogador
	if j == null or not is_instance_valid(j) or loja.voce_longe() or Jogo.fase in ["balanco", "fechada"]:
		esperar_na_entrada(conduzindo)
		return
	var frente: Node3D = j
	for c: Cliente in conduzindo.vivos():
		var folga := 1.15 if frente == j else 0.8
		var v: Vector3 = (c.global_position - frente.global_position) * Vector3(1, 0, 1)
		if v.length() > folga + 0.25:
			c.ir_para(loja.ponto_livre_perto(frente.global_position + v.normalized() * folga))
		frente = c
	_marcar_mesas()


## Você longe e ninguém no salão: a turma se acomoda e o cozinheiro anota, como já acontece com quem está no balcão.
func _resolver_sozinhos(g: GrupoMesa) -> void:
	if not loja.tem_funcao("cozinheiro"):
		_ir_embora_em_paz(g)
	elif g.fase == "pedir":
		anotar(g, "atendente")
	else:
		sentar(g, melhor_mesa(g))


func _tem_garcom() -> bool:
	return (regras()["equipe_s"] as Dictionary).keys().any(func(f): return loja.tem_funcao(f))


func _tem_quem_receba() -> bool:
	return _tem_garcom() or loja.tem_funcao("cozinheiro")


# --- Indo embora ---------------------------------------------------------------------------------------------

## Cansaram de esperar: conta como uma perda só, não uma por pessoa.
func desistir(g: GrupoMesa) -> void:
	Eventos.avisar(Dados.t("gr_desistiu", {"nome": g.nome}), "ruim")
	Jogo.registrar_perda()
	_mandar_embora(g, true)


func _ir_embora_em_paz(g: GrupoMesa) -> void:
	_mandar_embora(g, false)


func _mandar_embora(g: GrupoMesa, bravos: bool) -> void:
	_esquecer(g)
	for c: Cliente in g.vivos():
		loja._tirar_da_loja(c)
		c.pressa = 1.0
		c.sair("falas_desistiu" if bravos else "")
	loja._atualizar_filas()
	Eventos.pedidos_mudaram.emit()


func _esquecer(g: GrupoMesa) -> void:
	_largar_conducao(g)
	soltar_mesa(g)
	g.mudar("foi")
	grupos.erase(g)


## Um da turma foi servido: VIP satisfeito espalha a fama da casa.
func serviu(g: GrupoMesa) -> void:
	if g.vip == "" or not g.completa() or g.notas.is_empty():
		return
	var media: float = g.notas.reduce(func(s, n): return s + float(n), 0.0) / g.notas.size()
	if media >= float(GrupoMesa.regra_vip("nota", 4.0)):
		Jogo.penalizar_reputacao(-float(GrupoMesa.regra_vip("reputacao_bonus", 0.15)))
		Eventos.avisar(Dados.t("gr_vip_amou", {"nome": g.nome}), "bom")
		Bairro.espalhar("turma")


# --- A equipe recebe -----------------------------------------------------------------------------------------

## Turma que alguém da equipe pode atender agora (sentar ou anotar), ou null.
func pra_equipe() -> GrupoMesa:
	for g in grupos:
		if (g.fase == "pedir" or (g.fase == "esperando" and melhor_mesa(g) != null)) and g.lider() != null and not g.lider().reservado:
			return g
	return null


## O funcionário chegou perto da turma. true = resolveu.
func equipe_atende(g: GrupoMesa, quem: Funcionario) -> bool:
	if g.fase == "esperando" and sentar(g, melhor_mesa(g)):
		Eventos.avisar(Dados.t("gr_equipe_sentou", {"quem": quem.nome()}), "info")
		return true
	if g.fase == "pedir":
		anotar(g, "atendente")
		Carreira.fez(quem.dados, "anotar")
		return true
	return false


# --- Mesas marcadas no chão ----------------------------------------------------------------------------------

func _limpar_marcas() -> void:
	for m in _marcas:
		if is_instance_valid(m):
			m.queue_free()
	_marcas.clear()


## Verde: cabe a turma. As outras não ganham marca (menos poluição na tela do celular).
func _marcar_mesas() -> void:
	if conduzindo == null:
		return
	var conta := livres(conduzindo.vip != "", conduzindo)
	var n := conduzindo.vivos().size()
	var servem: Array = conta.keys().filter(func(m): return int(conta[m]) >= n)
	if _marcas.size() == servem.size() and _marcas.all(func(m): return is_instance_valid(m) and servem.has(m.get_meta("mesa"))):
		return
	_limpar_marcas()
	for mesa: ObjetoLoja in servem:
		var no := Node3D.new()
		no.set_meta("mesa", mesa)
		add_child(no)
		no.global_transform = mesa.global_transform
		var chao := MeshInstance3D.new()
		var plano := PlaneMesh.new()
		plano.size = Vector2(mesa.tamanho.x + 1.3, mesa.tamanho.z + 1.3)
		chao.mesh = plano
		chao.position.y = 0.025
		chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color("#F2C14E", 0.5) if conduzindo.vip != "" else Color("#46C46B", 0.45)
		chao.material_override = mat
		no.add_child(chao)
		var l := Label3D.new()
		l.text = Dados.t("gr_lugares", {"n": conta[mesa]})
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.fixed_size = false
		l.pixel_size = 0.004
		l.font_size = Tema.tamanho(56)
		l.outline_size = 18
		l.modulate = Color("#FFF6D8") if conduzindo.vip != "" else Color("#D6FFDF")
		l.outline_modulate = Color("#6A4A12") if conduzindo.vip != "" else Color("#1E5A32")
		l.position.y = mesa.tamanho.y + 0.75
		no.add_child(l)
		_marcas.append(no)
