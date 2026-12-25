class_name DiaUnidade
extends RefCounted
## O dia de hoje numa unidade onde o jogador NÃO está. Anda em pedaços: `avancar` trabalha de onde parou até a hora pedida,
## com a mesma conta da virada do dia (que é um pedaço só, da abertura ao fechamento). É o que deixa o jogador chegar numa
## filial no meio do dia e encontrar o que ela já vendeu, e sair de uma loja aberta com a equipe tocando o resto.
##
## Quem conta o quê:
##   - `registro` da unidade: o que passou pelas mãos do jogador (na loja viva) e o que `entregar` pôs nele ao chegar;
##   - `hoje` da unidade (aqui): o que a equipe fez sozinha e ainda não foi entregue. No fim do dia os dois somam num relatório.
## hoje = {dia, ate (fração já contada), plano (o que se decide uma vez por dia, ver Negocio.abrir_dia), r (parcial),
##   clientes (todos os da equipe sozinha), cobrar / cobrar_clientes (desgaste e trabalho a descontar), pendentes, sujeira, rep}

const VAZIO := {"clientes": 0, "perdidos": 0, "vendas": 0.0, "gorjetas": 0.0, "compras": 0.0, "soma_notas": 0.0}


static func hoje(id: String) -> Dictionary:
	var u := Imperio.unidade(id)
	var h: Dictionary = u.get("hoje", {})
	if int(h.get("dia", -1)) != Jogo.dia:
		var r := {"dia": Jogo.dia, "jogador": false, "salarios": 0.0, "fixo": 0.0, "lucro": 0.0, "nota": 0.0, "fatos": [], "desperdicio": 0.0}
		r.merge(VAZIO)
		h = {"dia": Jogo.dia, "ate": 0.0, "plano": {}, "r": r, "clientes": 0, "cobrar": 0.0, "cobrar_clientes": 0, "pendentes": 0, "sujeira": 0,
			"rep": float(Imperio.campo(id, "reputacao"))}
		u["hoje"] = h
	return h


## A equipe trabalha até `ate` (0 abre, 1 fecha). `guardar`: até quantos dos últimos fregueses ficam sem atender, pra
## aparecerem na loja viva quando o jogador entra. Devolve quantos ficaram.
static func avancar(id: String, ate: float, rng: RandomNumberGenerator, guardar := 0) -> int:
	var h := hoje(id)
	var de := float(h["ate"])
	if id == Imperio.atual() or ate <= de + 0.0001:
		return 0
	var ficou := [0]
	Imperio._dentro(Imperio.unidade(id)["estado"], func():
		var ctx := _ctx(id, h, rng)
		if (h["plano"] as Dictionary).is_empty():
			_abrir(ctx)
		var antes := int(h["r"]["clientes"])
		ctx["pendentes"] = int(h["pendentes"])
		ctx["guardar"] = guardar
		ctx["negocio"].servir(ctx, de, ate)
		ficou[0] = int(ctx.get("guardou", 0))
		h["pendentes"] = 0
		h["cobrar"] = float(h["cobrar"]) + ate - de
		h["cobrar_clientes"] = int(h["cobrar_clientes"]) + int(h["r"]["clientes"]) - antes
		h["clientes"] = int(h["clientes"]) + int(h["r"]["clientes"]) - antes)
	h["ate"] = ate
	return ficou[0]


## Põe em dia as unidades onde o jogador não está, até a hora do relógio da loja. Serve pra olhar de longe (Minha Rede).
static func atualizar_rede() -> void:
	if Jogo.fracao_dia <= 0.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for id: String in Imperio.unidades():
		avancar(id, Jogo.fracao_dia, rng)
	Eventos.dinheiro_mudou.emit(Jogo.dinheiro)  # as compras de lá passaram pelo Jogo: o HUD volta pro caixa daqui


## Como vai o dia: {clientes, perdidos, vendas (com gorjeta), fatos}.
static func parcial(id: String) -> Dictionary:
	var h := hoje(id)
	var reg: Dictionary = Imperio.campo(id, "registro") if Imperio.campo(id, "registro") is Dictionary else {}
	return {"clientes": int(h["r"]["clientes"]) + int(reg.get("atendidos", 0)), "perdidos": int(h["r"]["perdidos"]) + int(reg.get("perdidos", 0)),
		"vendas": float(h["r"]["vendas"]) + float(h["r"]["gorjetas"]) + float(reg.get("vendas", 0.0)) + float(reg.get("gorjetas", 0.0)),
		"fatos": h["r"]["fatos"]}


## O jogador saiu daqui na hora `fracao`: o que ele fez já está no registro; a equipe assume, com quem ficou esperando.
static func deixar(id: String, fracao: float, pendentes := 0, sujeira := 0) -> void:
	var h := hoje(id)
	h["ate"] = fracao
	h["pendentes"] = pendentes
	h["sujeira"] = sujeira


## O jogador acabou de entrar (os campos já estão no Jogo): o que a equipe fez passa pro registro do dia, sem contar duas vezes.
static func entregar(id: String, rng: RandomNumberGenerator) -> void:
	var h := hoje(id)
	var r: Dictionary = h["r"]
	var ctx := _ctx(id, h, rng)
	if not (h["plano"] as Dictionary).is_empty():
		ctx["negocio"].resumir(ctx)
	_desgastar(ctx)
	_trabalhar(ctx)
	h["cobrar"] = 0.0
	h["cobrar_clientes"] = 0
	var reg := Jogo.registro
	for par in [["vendas", "vendas"], ["gorjetas", "gorjetas"], ["compras", "compras"]]:
		reg[par[0]] = float(reg.get(par[0], 0.0)) + float(r[par[1]])
	reg["atendidos"] = int(reg.get("atendidos", 0)) + int(r["clientes"])
	reg["perdidos"] = int(reg.get("perdidos", 0)) + int(r["perdidos"])
	var notas: Array = reg.get_or_add("notas", [])
	for k in int(r["clientes"]):
		notas.append(float(r["soma_notas"]) / int(r["clientes"]))
	r.merge(VAZIO, true)


## Fecha o dia de uma unidade sem o jogador: o resto do expediente, as contas e o relatório.
static func fechar(id: String, rng: RandomNumberGenerator) -> Dictionary:
	avancar(id, 1.0, rng)
	var u := Imperio.unidade(id)
	var h := hoje(id)
	Imperio._dentro(u["estado"], func(): _fechar(_ctx(id, h, rng)))
	u["estado"]["registro"] = {}
	u.erase("hoje")
	Jogo.ganhar_xp(int(h["clientes"]) * int(Imperio._sim("xp_por_cliente", 6)))
	return h["r"]


## Fecha o dia da unidade em que o jogador está: o que a equipe tinha feito sem ele entra no relatório `r` do balanço.
static func fechar_aqui(id: String, r: Dictionary) -> void:
	var h: Dictionary = Imperio.unidade(id).get("hoje", {})
	Imperio.unidade(id).erase("hoje")
	if int(h.get("dia", -1)) != Jogo.dia:
		return
	r["fatos"] = h["r"]["fatos"]
	for k in ["recrutou", "conserto"]:
		if h["r"].has(k):
			r[k] = h["r"][k]
			r["lucro"] = float(r["lucro"]) - float(h["r"][k])
	Jogo.ganhar_xp(int(h["clientes"]) * int(Imperio._sim("xp_por_cliente", 6)))


## Tem alguém trabalhando lá nessa hora? Sem ninguém, a porta está fechada quando o jogador chega.
static func tem_gente(id: String, fracao: float) -> bool:
	return Imperio.equipe(id).any(func(f): return str(f.get("funcao", "")) != "entregador" and not Carreira.em_treino(f) and Operacao.no_turno(f, fracao))


# --- As partes do dia (sempre com os campos da unidade no Jogo) --------------------------------------

static func _ctx(id: String, h: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var u := Imperio.unidade(id)
	var ordens: Dictionary = Imperio.ORDENS.duplicate()
	ordens.merge(u.get("ordens", {}), true)
	var g := Imperio.gerente_em(Jogo.funcionarios)
	var sede := Projetos.bonus_gerente()
	var c := {"id": id, "u": u, "h": h, "r": h["r"], "plano": h["plano"], "rng": rng, "gerente": g, "ordens": ordens, "lugar": Imperio.terreno(str(u["terreno"])),
		"negocio": Negocio.atual()}
	for par in [["lid", "lideranca"], ["adm", "administracao"], ["org", "organizacao"]]:
		c[par[0]] = minf(Carreira.atributo(g, par[1]) + sede, 100.0) if not g.is_empty() else 0.0
	return c


## Uma vez por dia, na primeira hora em que a equipe fica por conta própria.
static func _abrir(ctx: Dictionary) -> void:
	# caixas que ainda estavam na calçada entram pro estoque
	for ing in Jogo.ingredientes_entrega:
		Jogo.estoque_reserva[ing] = int(Jogo.estoque_reserva.get(ing, 0)) + 1
	Jogo.ingredientes_entrega = []
	if (ctx["gerente"] as Dictionary).is_empty():
		Imperio._fato(ctx["r"], "rel_sem_gerente", "ruim")
	else:
		Imperio._gerente_cuida_da_equipe(ctx["ordens"], ctx["r"], ctx["adm"], ctx["rng"], int(Imperio.porte(str(ctx["u"]["porte"])).get("equipe", 1)))
	ctx["negocio"].abrir_dia(ctx)


## O prédio gasta com o movimento, na parte do dia que a equipe tocou sozinha.
static func _desgastar(ctx: Dictionary) -> void:
	var parte := float(ctx["h"]["cobrar"])
	if parte <= 0.0:
		return
	var u: Dictionary = ctx["u"]
	var desgaste: Array = Imperio.cfg().get("simulacao", {}).get("desgaste", [3.0, 7.0])
	var gasta: float = ctx["rng"].randf_range(float(desgaste[0]), float(desgaste[1])) * (1.0 - 0.3 * float(ctx["org"]) / 100.0)
	for f: Dictionary in Jogo.funcionarios:  # cada zelador cuida do que o outro não alcançou
		if str(f["funcao"]) == "zelador" and not Carreira.em_treino(f):
			gasta *= 1.0 - 0.6 * Carreira.nota(f) / 100.0
	u["condicao"] = clampf(float(u.get("condicao", 100.0)) - gasta * parte, 0.0, 100.0)


## O que cada um fez na parte do dia sem o jogador vira prática e cansaço.
static func _trabalhar(ctx: Dictionary) -> void:
	var parte := float(ctx["h"]["cobrar"])
	if parte <= 0.0:
		return
	var clientes := int(ctx["h"]["cobrar_clientes"])
	var no_salao: Array = ctx["negocio"].cargos_do_salao()
	var tarefas := ceili(float(clientes) / maxf(Jogo.funcionarios.filter(func(f): return no_salao.has(str(f["funcao"]))).size(), 1.0))
	for f: Dictionary in Jogo.funcionarios:
		if not Carreira.em_treino(f):
			Carreira.trabalhar(f, roundi((tarefas if no_salao.has(str(f["funcao"])) else 8.0 * parte + clientes / 4) * (1.0 if Operacao.turno(f) == "dia" else 0.5)), ctx["rng"])


static func _fechar(ctx: Dictionary) -> void:
	var id: String = ctx["id"]
	var u: Dictionary = ctx["u"]
	var h: Dictionary = ctx["h"]
	var r: Dictionary = ctx["r"]
	var g: Dictionary = ctx["gerente"]
	var ordens: Dictionary = ctx["ordens"]
	var neg: Negocio = ctx["negocio"]
	var do_jogador := Jogo.registro.duplicate()  # antes do pedido da noite, que também passa pelo registro
	neg.encerrar_dia(ctx)
	_desgastar(ctx)
	if not g.is_empty() and bool(ordens["consertar"]) and float(u["condicao"]) < 60.0 and Jogo.dinheiro > Imperio._sim("conserto", 60) * 1.5:
		Imperio.consertar(u, r)
	_trabalhar(ctx)
	if int(h["sujeira"]) > 0 and not Jogo.funcionarios.any(func(f): return str(f["funcao"]) == "zelador" and not Carreira.em_treino(f)):
		Jogo.reputacao = clampf(Jogo.reputacao - int(h["sujeira"]) * float(Dados.cfg("penalidade_reputacao_sujeira_noite", 0.08)), 0.3, 5.0)
	# --- o que o jogador fez aqui antes de sair
	r["clientes"] = int(r["clientes"]) + int(do_jogador.get("atendidos", 0))
	r["perdidos"] = int(r["perdidos"]) + int(do_jogador.get("perdidos", 0))
	for k in ["vendas", "gorjetas", "compras"]:
		r[k] = float(r[k]) + float(do_jogador.get(k, 0.0))
	if float(do_jogador.get("moveis", 0.0)) > 0.0:
		r["moveis"] = float(do_jogador["moveis"])
	for n in do_jogador.get("notas", []):
		r["soma_notas"] = float(r["soma_notas"]) + float(n)
	r["nota"] = float(r["soma_notas"]) / maxi(int(r["clientes"]), 1)
	r.erase("soma_notas")
	# --- contas e equipe
	var fixo := Imperio.custo_fixo(id)
	r["fixo"] = float(fixo["lugar"]) + float(fixo["luz"])
	for f: Dictionary in Jogo.funcionarios:
		r["salarios"] += Carreira.salario_do_dia(f)
	Carreira.fim_do_dia(Jogo.funcionarios, 1.5 + float(ctx["lid"]) / 60.0)
	Jogo.dinheiro -= float(r["salarios"]) + float(r["fixo"])
	r["lucro"] = neg.lucro(r)
	if Jogo.dinheiro < 0.0:
		Imperio._fato(r, "rel_no_vermelho", "ruim", {"v": Dados.reais(-Jogo.dinheiro)})
	elif bool(ordens["remeter"]):
		var sobra := Jogo.dinheiro - float(Banco.cfg().get("piso_padrao", 400))
		if sobra > 1.0:
			Jogo.dinheiro -= sobra
			Banco.lancar("repasse", sobra, Imperio.nome(id))
			Imperio._fato(r, "rel_remeteu", "bom", {"v": Dados.reais(sobra)})
	var antes := Imperio.nivel_unidade(id)
	u["xp"] = int(u.get("xp", 0)) + int(r["clientes"])
	if Imperio.nivel_unidade(id) > antes:
		Imperio._fato(r, "rel_subiu", "bom", {"n": Imperio.nivel_unidade(id)})
	if (r["fatos"] as Array).is_empty():
		Imperio._fato(r, "rel_tranquilo")
