class_name LojaCorreios
extends LojaVarejo
## A agência dos correios jogável. A casca, a papelaria da frente e o dia são os da loja de prateleira; aqui entram o balcão de
## receber, a mesa de embalar, as gaiolas por destino, a estante de retirada, a van na calçada e as entregas na vizinhança.
## O que existe é o que está no Correio: `_conferir` põe e tira os pacotes soltos conforme ele.

var van: VanCorreio
var entrega_local: EntregaLocal
var rede: RedeEsteiras  # as esteiras e o que anda nelas
var proximo_motivo := ""  # "enviar", "retirar" ou "compra": o próximo a entrar (Laboratorio)
var proximo_conteudo := ""
var proximo_destino := ""
var _soltos := {}  # id -> PacoteSolto
var _confere := 0.0
var _sem_expresso := false


func _ready() -> void:
	_esteiras_antigas()
	Correio.recolher(Vector3(-1.2, 0, 0.0))
	super()


func _depois_de_montar() -> void:
	super()
	van = VanCorreio.new()
	van.loja = self
	add_child(van)
	entrega_local = EntregaLocal.new()
	entrega_local.loja = self
	add_child(entrega_local)
	rede = RedeEsteiras.new()
	rede.loja = self
	add_child(rede)
	Eventos.mao_mudou.connect(_vestir_mao)
	_assentar()
	_conferir()


func _nova_peca(script: String) -> ObjetoLoja:
	match script:
		"correio_balcao": return BalcaoPostal.new()
		"correio_mesa": return MesaEmbalar.new()
		"correio_gaiola": return GaiolaDestino.new()
		"correio_estante": return EstanteRetirada.new()
		"correio_esteira": return PecaEsteira.new()
		"correio_balanca": return BalancaPostal.new()
	return super(script)


## As esteiras de antes de elas se ligarem pegavam do balcão e deixavam na mesa com os próprios braços: quem já tinha continua tendo.
func _esteiras_antigas() -> void:
	var e := Correio.estado()
	if int(e.get("esteiras", 0)) > 0:
		return
	e["esteiras"] = 1
	for d: Dictionary in Jogo.layout.get("pecas", []):
		if str(d["id"]) == "esteira_postal":
			d["bracos"] = true


func novo_funcionario(_cargo: String) -> Funcionario:
	return EquipeCorreios.new()


func _comecar_tutorial() -> void:
	if not Jogo.tutorial_feito and bool(Dados.cfg("tutorial", true)) and not is_instance_valid(tutorial):
		tutorial = TutorialCorreios.new()
		tutorial.loja = self
		add_child(tutorial)


# --- O dia ----------------------------------------------------------------------------------------

func intervalo_clientes() -> float:
	return super() * Correio.num("ritmo", 15.0) / Mercadoria.num("ritmo", 11.0)


func proximo_dia(balanco: Dictionary) -> void:
	if jogador.segura("pacote") or jogador.segura("malote") or jogador.segura("volume"):
		jogador.esvaziar_mao()
	Correio.recolher(Vector3(-1.2, 0, 0.0))
	Correio.virar_dia(_rng)
	super(balanco)


func _preparar_dia() -> void:
	super()
	if van != null:
		van.novo_dia()
		entrega_local.refazer()
		_noticias()


## De manhã: o que aconteceu com quem viajou e quantas encomendas a van da madrugada deixou na calçada.
func _noticias() -> void:
	var nov: Array = Correio.estado()["noticias"]
	Correio.estado()["noticias"] = []
	var ok := nov.filter(func(n): return n[0] == "ok").size()
	if ok > 0:
		Eventos.avisar(Dados.t("cor_nov_ok", {"n": ok}), "bom")
	for n: Array in nov.filter(func(x): return x[0] != "ok").slice(0, 3):
		Eventos.avisar(Dados.t("cor_nov_" + str(n[0]), {"o": Dados.t("cor_cont_" + str(n[1])), "d": Correio.nome_destino(n[2])}), "ruim")
	var na_rua := Correio.em("chao").filter(func(p): return p["etapa"] == "chegada").size()
	if na_rua > 0:
		Eventos.avisar(Dados.t("cor_nov_chegou", {"n": na_rua}), "info")


func guardar_soltos() -> void:
	if jogador != null and is_instance_valid(jogador) and (jogador.segura("pacote") or jogador.segura("malote") or jogador.segura("volume")):
		jogador.esvaziar_mao()
	super()
	Correio.recolher(ponto_livre_perto(Vector3(-1.2, 0, 0.0)) if nav != null else Vector3(-1.2, 0, 0))


func layout_mudou() -> void:
	super()
	if van != null:
		rede.refazer()
		_assentar()
		_conferir()


## Móvel que saiu do lugar deixa o pacote no chão; gaiola vendida devolve o que tinha dentro.
func _assentar() -> void:
	for p: Dictionary in Correio.soltos():
		if p["onde"] == "chao" or p.get("reservado", false):
			continue
		var onde := Correio.pos_de(p)
		if not com_papel("balcao" if p["onde"] == "balcao" else "embalar").any(func(m): return onde.distance_to(m.global_position) < 1.35):
			Correio.por(p, "chao", "", ponto_livre_perto(onde * Vector3(1, 0, 1)))
	for p: Dictionary in Correio.em("gaiola"):
		if gaiola_de(str(p["lugar"])) == null:
			var i := int(p["id"])
			Correio.por(p, "chao", "", ponto_livre_perto(Vector3(-1.6 + 0.5 * (i % 6), 0, -2.0)))


## Onde esta esteira se liga, perto de `pos` (Obra e móvel na mão). Transform3D() = em lugar nenhum.
func encaixe_da_peca(id: String, pos: Vector3, giro: float, folga: float) -> Transform3D:
	if rede == null or not MapaEsteiras.eh(id):
		return Transform3D()
	var r := rede.mapa_sem(construcao.objeto if construcao.objeto != null else (modo_obra._sel if modo_obra != null else null)).encaixes(id, pos, giro, folga, 0.42)
	return r[0][0] if not r.is_empty() else Transform3D()


## Peça de esteira recém-comprada já nasce emendada: na ponta solta mais perto do que o jogador está olhando.
func lugares_da_nova(id: String, perto: Vector3) -> Array:
	if rede == null or not MapaEsteiras.eh(id):
		return []
	return rede.mapa_sem(modo_obra._sel if modo_obra != null else null).encaixes(id, perto).slice(0, 12).map(func(x): return x[0])


# --- Pacotes no mundo -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	super(delta)
	_confere -= delta
	if _confere <= 0.0:
		_confere = 0.3
		_conferir()


func _conferir() -> void:
	if not is_inside_tree():
		return  # a loja está saindo de cena com a tela aberta: o estado já está certo
	var tem := {}
	for p: Dictionary in Correio.pacotes().values():
		var id := int(p["id"])
		match str(p["onde"]):
			"mao":
				if not ((jogador.segura("pacote") or jogador.segura("volume")) and int(jogador.segurando["id"]) == id):
					_largaram(p)
			"malote":
				if not (jogador.segura("malote") and (jogador.segurando["ids"] as Array).any(func(k): return int(k) == id)):
					Correio.por(p, "gaiola", str(p["lugar"]))
		if Correio.pacote(id).is_empty():
			continue  # espatifou-se agora mesmo
		if p["onde"] in Correio.SOLTOS and not p.get("reservado", false):
			tem[id] = "%s|%s|%s" % [p["caixa"], p["selo"], p.get("voltou", false)] + (Volume.sinal(p) if Volume.eh(p) else "")
	for id in _soltos.keys():
		if not tem.has(id) or str(_soltos[id].get_meta("sinal")) != tem[id]:
			_soltos[id].queue_free()
			_soltos.erase(id)
	for id in tem:
		if not _soltos.has(id):
			_soltos[id] = PacoteSolto.criar(self, Correio.pacote(id))
			_soltos[id].set_meta("sinal", tem[id])
		else:
			_soltos[id].atualizar()


## Saiu da mão sem ir pra lugar nenhum: ou está voando, ou caiu, ou foi posto onde o jogador olhava.
func _largaram(p: Dictionary) -> void:
	if Volume.eh(p):  # o carrinho fica na frente de quem empurrava
		var q := jogador.global_position - jogador.global_basis.z * (0.75 + Volume.medida(p).z / 2.0)
		var y := Chao.altura(get_world_3d().direct_space_state, q, q.y + 0.6, q.y - 1.0)
		Correio.por(p, "chao", "", Vector3(q.x, q.y if is_nan(y) else y, q.z))
		return
	for n in get_children():
		if n is Projetil and int(n.item.get("id", -1)) == int(p["id"]) and str(n.item.get("tipo", "")) == "pacote" and not n.is_queued_for_deletion():
			return
	for s in get_tree().get_nodes_in_group(ItemSolto.GRUPO):
		if str(s.item.get("tipo", "")) == "pacote" and int(s.item.get("id", -1)) == int(p["id"]) and not s.is_queued_for_deletion():
			var onde: Vector3 = s.global_position
			s.queue_free()
			Correio.por(p, "chao", "", onde)
			_tombo(p, onde)
			return
	Correio.por(p, "chao", "", ItemSolto.ponto_de_soltar(jogador))


## Foi arremessado e se estatelou. Frágil fora da bolha não perdoa.
func _tombo(p: Dictionary, onde: Vector3) -> void:
	if not p["fragil"]:
		return
	if p["bolha"]:
		Visuais.tocar_em("pop_ui", onde, 0.0, 0.8)
		return
	p["caiu"] = true
	Efeitos.rajada(self, onde + Vector3(0, 0.15, 0), Color("#F4F1EA"), 18, 0.06, 2.4)
	Visuais.tocar_em("caramelo_quebra", onde)
	if str(p["caixa"]) != "" or p["etapa"] == "chegada":
		Eventos.avisar(Dados.t("cor_tilintou"), "ruim")  # só se descobre no fim da viagem
		return
	Correio.tirar(p)
	Jogo.dinheiro -= float(p["preco"])
	Jogo.lancar("compras", -float(p["preco"]))
	Eventos.dinheiro_mudou.emit(Jogo.dinheiro)
	Jogo.penalizar_reputacao(0.05)
	Acontecimentos.registrar("pacote_perdido", {"cont": p["cont"], "destino": p["destino"], "como": "arremesso"})
	Eventos.avisar(Dados.t("cor_quebrou_aqui", {"o": Correio.conteudo(p), "v": Dados.reais(float(p["preco"]))}), "ruim")


func pegar_pacote(j: Jogador, p: Dictionary) -> void:
	if p.is_empty() or not j.mao_vazia():
		return
	p.erase("reservado")
	Correio.por(p, "mao")
	j.segurar({"tipo": "pacote", "id": int(p["id"])})
	Visuais.tocar("pegar")
	_conferir()


## O visual do que o jogador carrega (o resto da mão é do Jogador).
func _vestir_mao() -> void:
	_por_no_carrinho()
	if jogador == null or not is_instance_valid(jogador) or not (jogador.segura("pacote") or jogador.segura("malote")):
		return
	var v: Node3D
	if jogador.segura("pacote"):
		v = Correio.visual(Correio.pacote(jogador.segurando["id"]))
		v.scale = Vector3.ONE * 0.8
		v.position = Vector3(-0.14, -0.1, -0.12)
	else:
		v = Node3D.new()
		var mi := MeshInstance3D.new()
		mi.mesh = ModeloMercadoria.malha_tipo("malote", Correio.cor_destino(jogador.segurando["destino"]), Color("#FFF3DC"))
		v.add_child(mi)
		v.scale = Vector3.ONE * 0.85
		v.position = Vector3(-0.1, -0.16, -0.1)
	jogador.mao.add_child(v)
	Perspectiva.marcar(jogador.mao, 1.2)


## Encomenda grande vai no carrinho, empurrada na frente do corpo. Peso de verdade: quanto mais pesada, mais devagar se anda.
func _por_no_carrinho() -> void:
	if jogador == null or not is_instance_valid(jogador):
		return
	Carrinho.tirar(jogador)
	if jogador.segura("volume"):
		var p := Correio.pacote(jogador.segurando["id"])
		Carrinho.por(jogador, Volume.visual(p), Volume.medida(p), float(p["peso"]))


func pegar_volume(j: Jogador, p: Dictionary) -> void:
	if p.is_empty() or not j.mao_vazia():
		return
	p.erase("reservado")
	Correio.por(p, "mao")
	j.segurar({"tipo": "volume", "id": int(p["id"])})
	Visuais.tocar("pegar", 0.0, 0.7)
	_conferir()


func soltar_malote(item: Dictionary) -> void:
	for id in item.get("ids", []):
		var p := Correio.pacote(id)
		if not p.is_empty():
			Correio.por(p, "gaiola", str(item["destino"]))
	Visuais.tocar("repor")


func gaiola_de(d: String) -> GaiolaDestino:
	var melhor: GaiolaDestino = null
	for g: GaiolaDestino in com_papel("gaiola"):
		if g.destino() == d and (melhor == null or g.cabe() > 0):
			melhor = g
	return melhor


func balcao_de(cx: CaixaRegistradora) -> BalcaoPostal:
	var melhor: BalcaoPostal = null
	for b in com_papel("balcao"):
		if b is BalcaoPostal and (melhor == null or not is_instance_valid(cx) or b.global_position.distance_to(cx.global_position) < melhor.global_position.distance_to(cx.global_position)):
			melhor = b
	return melhor


func por_no_balcao(p: Dictionary, b: BalcaoPostal) -> void:
	if Volume.eh(p):
		var q := Volume.vaga()
		Correio.por(p, "chao", "", q if q.is_finite() else Volume.LUGARES[0] + Vector3(0, 0, 1.7))
		if not Correio.estado().get("viu_volume", false):  # a primeira explica o caminho todo
			Correio.estado()["viu_volume"] = true
			Eventos.avisar(Dados.t("cor_tut_volume"), "info")
		_conferir()
		return
	var v := b.vaga() if is_instance_valid(b) else Vector3.INF
	if v.is_finite():
		Correio.por(p, "balcao", "", v)
	else:  # tampo cheio: empilha no chão, atrás
		var n := Correio.em("chao").size()
		var base := (b.global_position - b.global_basis.z * 1.5 if is_instance_valid(b) else Vector3.ZERO) * Vector3(1, 0, 1)
		Correio.por(p, "chao", "", base + Vector3(-0.9 + 0.45 * (n % 5), 0, -0.4 * ((n / 5) % 3)))
	_conferir()


func mostrar_peso(b: BalcaoPostal, kg: float) -> void:
	for x in com_papel("balanca"):
		if x is BalancaPostal and x.global_position.distance_to(b.global_position) < 2.2:
			x.mostrar(kg)


# --- Trabalho de mão ------------------------------------------------------------------------------

## O jogador atende quem trouxe alguma coisa: pesa, mede e recebe.
func receber_pacote(c: ClienteCorreios) -> void:
	var b := balcao_de(c.caixa_dele)
	if b == null or tem_tela_aberta():
		return
	if Volume.eh(c.pacote):  # não passa na balança do balcão: confere a ficha e vai trabalhar lá fora
		c.ajudou_jogador = true
		c.pagar(0.7)
		Eventos.avisar(Dados.t("vol_chegou_calcada", {"o": Correio.conteudo(c.pacote)}), "bom")
		return
	c.reservado = true
	c.mostrar_coisa(false)
	var t := TelaCorreio.new()
	t.loja = self
	t.movel = b.palco_movel()
	t.pacote = c.pacote
	t.passos = ["pesar"] + ([] if Correio.tem_equip("leitor") else ["medir"])
	t.ao_sair = func():
		if is_instance_valid(c):
			c.reservado = false
			c.mostrar_coisa(true)
	t.ao_fim = func(_fez: Dictionary, notas: Array):
		if is_instance_valid(c) and c.estado == "caixa":
			var v := Correio.preco(c.pacote)
			c.ajudou_jogador = true
			c.pagar(MiniJogo.NOTAS.find(MiniJogo.media(notas)) / 2.0)
			Eventos.avisar(Dados.t("cor_recebeu", {"o": Correio.resumo(c.pacote), "v": Dados.reais(v)}), "bom")
	abrir_tela(t)


func embalar(j: Jogador, p: Dictionary, m: MesaEmbalar) -> void:
	if tem_tela_aberta():
		return
	p["reservado"] = true
	_conferir()
	var t := TelaCorreio.new()
	t.loja = self
	t.movel = m
	t.pacote = p
	t.passos = TelaCorreio.passos_de(p)
	t.ao_sair = func():
		p.erase("reservado")
		_conferir()
	t.ao_fim = func(fez: Dictionary, notas: Array):
		Correio.embalar(p, str(fez.get("caixa", p["caixa"])), bool(fez.get("bolha", p["bolha"])), str(fez.get("fita", p["fita"])), str(fez.get("selo", p["destino"])),
			str(fez.get("enchimento", "bolha")), float(fez.get("protege", 1.0)))
		if fez.has("gelo"):
			p["gelo"] = float(fez["gelo"])
		if p.has("duvida"):
			var tinha := str(p.get("erro", "")) != ""
			Correio.conferida(p, bool(fez.get("etiqueta", false)))
			Correio.estado()["conferidos"] = int(Correio.estado().get("conferidos", 0)) + 1
			if tinha and not p.has("erro"):
				Progressao.ganhar("conferir")
		var n := MiniJogo.media(notas)
		p["nota"] = clampf(float(p["nota"]) + {"perfeito": 0.7, "bom": 0.3, "torto": -0.4}[n], 1.0, 5.0)
		p.erase("reservado")
		if not p.has("voltou"):  # refazer o que voltou por erro não é trabalho novo
			Progressao.ganhar("embalar", 1, "", {"perfeito": 15.0, "bom": 12.0, "torto": 6.0}[n])
		p.erase("voltou")
		p.erase("porque")
		var linha := rede.entrada_da_mesa(m)
		if linha != null and not Correio.gigante(p):  # mesa com esteira do lado: a caixa pronta já sai andando
			rede.por(p, linha, 0.0, Correio.pos_de(p) if p["onde"] == "mesa" else m.to_global(Vector3(0, 0.8, 0)))
		elif j.mao_vazia():
			pegar_pacote(j, p)
		_conferir()
	abrir_tela(t)


## Avaliar, desmontar, proteger e amarrar uma encomenda grande, ali na calçada, em volta dela.
func preparar_volume(p: Dictionary) -> void:
	if tem_tela_aberta() or p.get("reservado", false):
		return
	p["reservado"] = true
	_conferir()
	var lugar := Node3D.new()
	add_child(lugar)
	lugar.global_position = Correio.pos_de(p)
	var t := TelaCorreio.new()
	t.loja = self
	t.movel = lugar
	t.pacote = p
	t.passos = Volume.passos(p)
	var larga := func():
		p.erase("reservado")
		_conferir()
		if is_instance_valid(lugar):
			get_tree().create_timer(0.5).timeout.connect(lugar.queue_free)  # a câmera ainda está voltando
	t.ao_sair = larga
	t.ao_fim = func(fez: Dictionary, notas: Array):
		for k in ["solto", "postos", "protege", "cinta", "engradado", "espremido"]:
			if fez.has(k):
				p[k] = fez[k]
		p.merge({"etapa": "pronto", "selo": p["destino"], "fita": "bom"}, true)
		var v := minf(float(fez.get("material", 0.0)), maxf(Jogo.dinheiro, 0.0))
		if v > 0.0:
			Jogo.gastar(v, "compras")
		var n := MiniJogo.media(notas)
		p["nota"] = clampf(float(p["nota"]) + {"perfeito": 0.9, "bom": 0.4, "torto": -0.5}[n], 1.0, 5.0)
		Correio.hoje("embalados", 1)
		Correio.estado()["volumes"] = int(Correio.estado().get("volumes", 0)) + 1
		Progressao.ganhar("embalar", 1, "", {"perfeito": 34.0, "bom": 26.0, "torto": 12.0}[n])
		Eventos.avisar(Dados.t("vol_pronta", {"o": Correio.conteudo(p)}), "bom")
		larga.call()
	abrir_tela(t)


## A mesa de triagem: os pacotes da linha, ao vivo, até acabar ou o jogador sair.
func triar(o: PecaEsteira) -> void:
	if tem_tela_aberta() or o.em_uso():
		return
	o.set_meta("quem", jogador)
	var t := TelaCorreio.new()
	t.loja = self
	t.movel = o
	t.passos = ["triagem"]
	t.ao_sair = func():
		if is_instance_valid(o):
			o.remove_meta("quem")
	t.ao_fim = func(_fez: Dictionary, _notas: Array):
		if is_instance_valid(o):
			o.remove_meta("quem")
	abrir_tela(t)


## O leitor do desviador automático enche de poeira: é passar o pano.
func limpar_leitor(o: PecaEsteira) -> void:
	if tem_tela_aberta():
		return
	var t := TelaCorreio.new()
	t.loja = self
	t.movel = com_papel("embalar")[0] if not com_papel("embalar").is_empty() else o
	t.pacote = {"sujeira": RedeEsteiras.sujeira(o)}
	t.passos = ["sensor"]
	t.ao_fim = func(_fez: Dictionary, _notas: Array):
		if is_instance_valid(o):
			(o.get_meta("dados") as Dictionary).erase("sujeira")
			Progressao.ganhar("triar", 2)
	abrir_tela(t)


## Van com carga de verdade: a ficha do despacho, com as rotas, o peso e o combustível.
func preparar_despacho(v: VanCorreio) -> void:
	var t := TelaDespacho.new()
	t.loja = self
	t.van = v
	abrir_tela(t)


## O quebra-cabeça da carga, em cima da prancheta. Acabou, volta pra ficha do despacho.
func arrumar_carga(v: VanCorreio) -> void:
	if Correio.na_van() == 0:
		return
	var n := Correio.na_van()
	var t := TelaCorreio.new()
	t.loja = self
	t.movel = v
	t.passos = ["carga"]
	t.ao_fim = func(fez: Dictionary, _notas: Array):
		var nota := str(fez.get("carga", "bom"))
		v.arrumada = nota
		Correio.estado()["cargas"] = int(Correio.estado().get("cargas", 0)) + 1
		for id in fez.get("esmagados", []):  # o que ficou embaixo do pesado viaja com menos proteção
			var p := Correio.pacote(id)
			p["protege"] = maxf(float(p.get("protege", 1.0)) - 0.4, 0.0)
		if nota == "perfeito":
			for p in Correio.em("van"):
				p["nota"] = clampf(float(p["nota"]) + 0.2, 1.0, 5.0)
		Progressao.ganhar("arrumar_carga", mini(n, 10), "", {"perfeito": 3.0, "bom": 2.0, "torto": 1.0}[nota])
		preparar_despacho.call_deferred(v)
	abrir_tela(t)


## "Cadê o meu pacote?": achar pelo código e contar a verdade.
func rastrear(c: ClienteCorreios) -> void:
	if tem_tela_aberta():
		return
	c.reservado = true
	var t := TelaRastreio.new()
	t.loja = self
	t.cliente = c
	abrir_tela(t)


func van_saiu(n: int) -> void:
	Jogo.contar("pacotes_despachados", n)
	Progressao.contar("pacotes", n)
	Progressao.ganhar("despachar", n)
	Eventos.avisar(Dados.t("cor_van_saiu", {"n": n}), "bom")


# --- Fregueses ------------------------------------------------------------------------------------

func _novo_cliente() -> void:
	var motivo := proximo_motivo
	proximo_motivo = ""
	var procura := {}
	if motivo == "rastrear" or motivo == "" and Correio.liberado("rastrear") and _rng.randf() < Correio.num("rastrear"):
		procura = Correio.perguntavel(_rng)
		motivo = "rastrear" if not procura.is_empty() else ""
	if motivo == "":
		var x := _rng.randf()
		motivo = "enviar" if x < Correio.num("enviar") else ("retirar" if x < Correio.num("enviar") + Correio.num("retirar") else "compra")
	var p := procura
	if motivo == "retirar":
		var espera := Correio.pacotes().values().filter(func(q): return q["etapa"] == "chegada" and not q.has("dono") and q["onde"] in ["estante", "chao"])
		if espera.is_empty():
			motivo = "enviar"
		else:
			p = espera[_rng.randi() % espera.size()]
	if motivo == "compra" or com_papel("balcao").is_empty() or caixas_abertos().is_empty():
		super()
		return
	if motivo == "enviar":
		if proximo_conteudo == "" and Jogo.tutorial_feito and Volume.cabe_mais() and _rng.randf() < Correio.num("volume", 0.0):
			proximo_conteudo = Volume.liberados().pick_random()
		if Volume.todos().has(proximo_conteudo):
			proximo_destino = "bairro"  # móvel grande é entrega na cidade, de caminhão
		p = Correio.sortear(_rng, proximo_conteudo, proximo_destino)
		proximo_conteudo = ""
		proximo_destino = ""
	_numero_cliente += 1
	var c := ClienteCorreios.new()
	c.name = "Cliente%d" % _numero_cliente
	add_child(c)
	c.preparar(self, _numero_cliente, "apressado" if p["expresso"] else "normal", Pedido.new(), _rng)
	c.global_position = nascer + Vector3(_rng.randf_range(-2, 2), 0, 0)
	if vida != null:
		vida.fregueses.trazer(c)
	clientes.append(c)
	c.trazer(motivo, p, Fregues.sortear(_rng))
	c.paciencia_max *= Charme.mult_paciencia(charme_estrelas()) * Ambiente.mult_paciencia(self) * Ritmo.mult_paciencia()
	c.paciencia = c.paciencia_max


func caixas_abertos() -> Array:
	return super().filter(func(cx): return not cx is CaixaExpresso) if _sem_expresso else super()


func entrar_na_fila(c: ClienteVarejo) -> void:
	_sem_expresso = c is ClienteCorreios
	super(c)
	_sem_expresso = false


func operador_de(cx: CaixaRegistradora) -> EquipeVarejo:
	return super(cx)
