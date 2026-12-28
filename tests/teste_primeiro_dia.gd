extends Node
## A carreira nova jogada por um robô que NUNCA jogou: ele só faz o que o professor manda (o passo e o alvo do cartão, a mão
## dentro da bancada), erra de propósito e, sem professor, atende devagar. Confere o primeiro dia inteiro, as visitas dos dias
## seguintes, a curva (gente, paciência, duração) e o caminho de quem já sabe jogar.
## godot --headless res://tests/teste_primeiro_dia.tscn                  (sai com 1 se algo falhou)
## xvfb-run godot --rendering-method gl_compatibility --resolution 1600x900 --fixed-fps 60 res://tests/teste_primeiro_dia.tscn -- <pasta> [toque]
##   (com pasta: tira um print de cada passo novo do primeiro dia)

const DIAS := 6
const PENSA := 1.6  # s que o novato leva pra entender e andar até o lugar, com o relógio do jogo correndo
const CLIQUE := 0.9

var _total := 0
var _falhas := 0
var loja: Loja
var j: Jogador
var pasta := ""
var parte := ""  # só uma das quatro, pra rodar em paralelo
var dias := DIAS
var debug := false
var fotos_da_mae := true
var _marcas := {}
var _fotos := {}
var passos_vistos: Array = []
var resumo: Array = []


func checar(certo: bool, nome: String) -> void:
	_total += 1
	if certo:
		print("  ok  ", nome)
	else:
		_falhas += 1
		printerr("  FALHOU  ", nome)


func _ready() -> void:
	Jogo.caminho_save = "user://teste_primeiro_dia_%d.json" % OS.get_process_id()
	Dados.arquivo_opcoes = "user://opcoes_primeiro_dia_%d.cfg" % OS.get_process_id()
	Dados.definir_idioma("pt", false)
	Acesso.ler()
	Dados.config["cidade"] = {"ligada": false}
	Dados.config["tutorial"] = true
	Jogo.controles_toque = 2
	for a in OS.get_cmdline_user_args():
		if a == "toque":
			Jogo.controles_toque = 1
		elif a in ["contas", "telas", "novato", "experiente"]:
			parte = a
		elif a == "sem_mae":  # menos prints, pra chegar logo nas outras visitas
			fotos_da_mae = false
		elif a == "debug":
			debug = true
		elif a.begins_with("dias="):
			dias = int(a.trim_prefix("dias="))
		else:
			pasta = a
	seed(7)
	if pasta != "":  # só desenha na hora do print: precisa de --fixed-fps 60 (e tem de sair se o jogo passar a usar GPUParticles)
		RenderingServer.render_loop_enabled = false
	for t: Callable in [_contas, _telas, _novato, _experiente]:
		if parte != "" and not t.get_method().ends_with(parte):
			continue
		print(t.get_method())
		await t.call()
		if is_instance_valid(loja):
			loja.free()
		await get_tree().process_frame
	print("\n%d/%d testes passaram" % [_total - _falhas, _total])
	for l in resumo:
		print(l)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit(1 if _falhas > 0 else 0)


# --- As contas, sem loja -----------------------------------------------------------------------------

func _contas() -> void:
	for id in ["vo", "tio"]:  # corpo próprio, em pé e sentado, com a paleta dele (nada de repintar)
		var m := str(Escola.pessoa(id)["modelo"])
		checar(m == "familia_" + id and not Escola.visita(id).has("tinta"), "%s usa o modelo da família" % id)
		var em_pe := Visuais.modelo("personagem", m, "", Vector3.ONE)
		var sentado := Visuais.modelo("personagem_sentado", m, "", Vector3.ONE)
		var ap := em_pe.find_child("AnimationPlayer", true, false) as AnimationPlayer
		checar(ap != null and ap.has_animation("walk") and ap.has_animation("idle"), "%s anda e fica parado" % id)
		checar(sentado.find_child("AnimationPlayer", true, false) != null and not em_pe.find_children("*", "Skeleton3D", true, false).is_empty(), "%s senta e come" % id)
		em_pe.free()
		sentado.free()
	Jogo.novo_jogo("mina")
	checar(is_equal_approx(Ritmo.experiencia(), 1.0) and is_equal_approx(Ritmo.calma(), 1.0), "fora da escola: ritmo cheio (save antigo não muda)")
	Escola.matricular()
	var dia1 := Ritmo.duracao_dia()
	var pac1 := Ritmo.mult_paciencia()
	checar(dia1 >= 400.0 and is_equal_approx(pac1, 1.5), "começo: dia de %d s e paciência +50%%" % int(dia1))
	checar(Ritmo.max_clientes(4) == 2, "começo: no máximo 2 clientes ao mesmo tempo")
	Jogo.dia = 12  # só o calendário andou: quem não serviu ninguém continua iniciante
	Ritmo.novo_dia()
	checar(Ritmo.experiencia() < 0.2, "calendário sozinho não aperta (exp %.2f)" % Ritmo.experiencia())
	Jogo.contadores["atendidos"] = 60
	Jogo.maestria = {"burger": 9, "x_burger": 9, "x_salada": 9, "a": 3, "b": 3}
	Jogo.nivel = 5
	Ritmo.novo_dia()
	checar(is_equal_approx(Ritmo.experiencia(), 1.0) and Ritmo.max_clientes(4) == 4 and is_equal_approx(Ritmo.calma(), 1.0), "com prática: movimento cheio")
	Ritmo.fechar_dia({"notas": [2.0, 3.0]})
	checar(Ritmo.calma() > 1.05, "dia ruim: amanhã mais calmo")
	var normal := [Ritmo.duracao_dia(), Ritmo.mult_paciencia()]
	Ritmo.definir_modo("relaxado")
	checar(Ritmo.duracao_dia() > normal[0] and Ritmo.mult_paciencia() > normal[1] and Ritmo.confere(), "relaxado: dia e paciência maiores, sempre confere")
	Ritmo.definir_modo("desafiador")
	checar(Ritmo.duracao_dia() < normal[0] and Ritmo.mult_paciencia() < normal[1] and not Ritmo.confere(), "desafiador: dia e paciência menores")
	var p := Pedido.new()
	p.receita = "x_salada"
	p.sem = ["tomate"]
	var tipos := func(l): return GuiaPedido.diagnostico(p, l).map(func(e): return e["tipo"])
	checar(tipos.call({"ingredientes": ["pao", "carne", "queijo", "alface"], "pontos_carne": ["ponto"]}) == [], "diagnóstico: certo")
	checar(tipos.call({"ingredientes": ["pao", "carne", "queijo", "alface", "tomate"], "pontos_carne": ["ponto"]}) == ["errado"], "diagnóstico: ingrediente que não era pra ter")
	checar(tipos.call({"ingredientes": ["pao", "carne", "alface"], "pontos_carne": ["cru"]}) == ["falta", "cru"], "diagnóstico: falta e carne crua, separados")
	p.fritas = true
	checar(tipos.call({"ingredientes": ["pao", "carne", "queijo", "alface"], "pontos_carne": ["ponto"]}) == ["etapa"], "diagnóstico: falta uma etapa")


# --- As telas onde se escolhe ---------------------------------------------------------------------------

func _telas() -> void:
	Jogo.demo = false
	var t := TelaInicio.new()
	add_child(t)
	await _s(0.5)
	t.mostrar(3)
	await _s(0.6)
	await _foto("inicio_preparo")
	for par in [["Aulas_nao", "aprender"], ["Ritmo_relaxado", "ritmo"], ["Preparo_pronta", "preparo"]]:
		var b := t.find_child(par[0], true, false) as Button
		checar(b != null, "a carreira nova pergunta: " + par[0])
		b.pressed.emit()
		await _s(0.3)
	t.avancar()
	checar(Jogo.tutorial_feito and Ritmo.modo() == "relaxado", "“já sei jogar” e o ritmo escolhido entram na carreira")
	var guardado := Jogo.para_dict()
	Jogo.novo_jogo("mina")
	checar(Ritmo.modo() == "normal", "outra carreira começa no normal")
	Jogo.de_dict(guardado)
	checar(Ritmo.modo() == "relaxado", "o ritmo vai no save")
	t.queue_free()
	await _nova(true)
	var o := TelaOpcoes.new()
	o.loja = loja
	loja.abrir_tela(o)
	await _s(0.3)
	(o.find_child("Ritmo_desafiador", true, false) as Button).pressed.emit()
	await _s(0.3)
	checar(Ritmo.modo() == "desafiador", "dá pra trocar o ritmo no meio da carreira")
	await _foto("opcoes")
	get_tree().paused = false


# --- Quem nunca jogou ----------------------------------------------------------------------------------

func _nova(pular := false) -> void:
	Jogo.demo = false
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = pular
	loja = Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.3).timeout
	j = loja.jogador


func _novato() -> void:
	await _nova()
	var prof := loja.professor()
	checar(prof != null and prof.id_passo() == "andar", "carreira nova começa pelo primeiro passo: andar")
	var rep := Jogo.reputacao
	await _seguir_professor(true)
	checar(Jogo.tutorial_feito, "o primeiro dia ensina tudo e o professor se despede")
	for id in ["mae", "vo", "tio"]:
		checar(Escola.feita(id), "%s veio, foi servida e ensinou" % Escola.nome(id))
	for passo in ["andar", "conhecer_bancada", "conhecer_chapa", "conhecer_balcao", "abrir", "anotar", "pao", "chapa", "esperar", "virar", "tirar", "levar_carne", "por", "embrulhar", "entregar", "dinheiro", "guardar", "louca", "pia", "lavar", "vassoura", "varrer", "guardar_vassoura"]:
		checar(passos_vistos.has(passo), "passo ensinado: " + passo)
	checar(Jogo.registro["notas"].size() == 3 and Jogo.registro["notas"].min() >= 4.0, "família satisfeita, sem castigo pelos erros: %s" % str(Jogo.registro["notas"]))
	checar(Jogo.reputacao >= rep, "aprender não custou reputação")
	checar(loja.fracao_do_dia() < 0.5, "depois das aulas ainda tem mais de metade do dia (%.0f%%)" % (loja.fracao_do_dia() * 100.0))
	for d in dias:
		await _jogar_ate_fechar()
	var perdidos := 0
	for l: Dictionary in _dias:
		perdidos += l["perdidos"]
	checar(_dias[0]["max"] <= 2, "dia 1: nunca mais de 2 clientes juntos (%d)" % _dias[0]["max"])
	# quem espera demais não vai embora neste jogo: fica zangado e a nota cai. Um lanche por vez, o robô é mais lento que gente.
	checar(_dias[0]["paciencia"] > 0.0 and perdidos == 0, "dia 1: ninguém esperou além da paciência (sobrou %d%%)" % (_dias[0]["paciencia"] * 100.0))
	checar(_dias.slice(1, 3).all(func(l): return l["max"] <= 4), "dias 2 e 3: nenhum grupo de surpresa enquanto aprende")
	checar(_dias.all(func(l): return l["nota"] >= 4.0), "nota média de cada dia: %s" % str(_dias.map(func(l): return snappedf(l["nota"], 0.1))))
	if dias < DIAS:
		return  # rodada curta: a curva só aparece com os dias todos
	checar(_dias[-1]["exp"] > 0.4 and _dias[-1]["max"] > _dias[0]["max"], "a cozinha enche aos poucos: %s juntos" % str(_dias.map(func(l): return l["max"])))
	checar(Escola.feita("primo") and Escola.feita("prima"), "as visitas seguintes vieram na hora: %s" % str(Escola.estado()["feitas"]))
	var feitas: Array = Escola.estado()["feitas"].values().filter(func(d): return int(d) > 1)
	var unicas := {}
	for d in feitas:
		unicas[d] = true
	checar(feitas.size() == unicas.size(), "no máximo uma lição nova por dia")


## Faz o que o professor manda até ele ir embora. `erra`: comete os erros de quem está aprendendo.
func _seguir_professor(erra := false) -> void:
	var limite := Time.get_ticks_msec() + 400000
	var travado := 0
	while loja.professor() != null and Time.get_ticks_msec() < limite:
		var prof := loja.professor()
		var id := prof.id_passo()
		if not passos_vistos.has(id):
			passos_vistos.append(id)
		if not id.begins_with("esperar") and (fotos_da_mae or not prof.quem() in ["mae", "tio"]):
			await _foto("%s_%s" % [prof.quem() if prof.quem() != "" else "0", id])
		if not is_instance_valid(prof):
			break
		var s: Dictionary = prof._passo_agora
		if loja._tela_aberta != null:
			loja.fechar_tela()
			await _s(0.3)
		if id == "andar":
			j.global_position += Vector3(1.0, 0, 0)
			await _s(0.4)
		elif id.begins_with("conhecer_"):
			await _ir_ate(s["alvo"])
			for k in 5:
				await _s(0.45)
				if not is_instance_valid(prof) or prof.id_passo() != id:
					break
		elif bool(s.get("dentro", false)):
			await _ir_ate(loja.bancada)
			j.interagir()
			await _s(1.0)
			checar(loja._tela_aberta is TelaMontagem, "a bancada abre (%s)" % id) if not loja._tela_aberta is TelaMontagem else null
			await _na_bancada(erra)
			erra = false
		elif s.get("alvo") is Node3D and is_instance_valid(s["alvo"]) and not id.begins_with("esperar"):
			await _ir_ate(s["alvo"])
			var antes := id
			if j.acao_atual != "" and not j.acao_atual.begins_with("!"):
				j.interagir()
			await _s(0.5)
			travado = travado + 1 if is_instance_valid(prof) and prof.id_passo() == antes else 0
			if travado > 12:
				checar(false, "travou em %s (mira em %s, ação '%s', mão %s)" % [antes, j.alvo, j.acao_atual, j.segurando])
				return
		else:
			if id == "esperar" and not passos_vistos.has("mexeu_cedo"):  # curioso: mexe na carne antes da hora
				passos_vistos.append("mexeu_cedo")
				await _ir_ate(loja.chapa)
				checar(j.acao_atual.begins_with("!") and j.acao_atual.contains("cozinhar"), "carne crua: a chapa explica em vez de deixar (%s)" % j.acao_atual)
			await _s(0.4)
	checar(loja.professor() == null, "o professor terminou")


## Dentro da bancada: segue a mão do GuiaBancada. Com `erra`, tenta o ingrediente errado, a carne/recheio antes do pão e embrulhar cedo.
func _na_bancada(erra := false) -> void:
	var tela := loja._tela_aberta as TelaMontagem
	if tela == null:
		return
	await _foto("bancada_%s_a" % str(tela.guia.passo().get("id", "")) + str(tela.bancada.montagem.size()))
	if erra:
		await _soltar_na_tela(tela, "queijo")
		checar(tela.bancada.montagem.is_empty() and tela.guia._aviso == Dados.t("diag_errado"), "ingrediente errado volta pro pote: %s" % tela.guia._aviso)
		await _foto("bancada_erro")
		var p := tela.ticket_atual()
		checar(tela._filtro("carne") == Dados.t("diag_pao_primeiro"), "carne antes do pão: %s" % tela._filtro("carne"))
		checar(p != null and not tela.bancada.montagem.has("queijo"), "o pedido continua limpo")
	for k in 30:
		if not is_instance_valid(tela) or loja._tela_aberta != tela:
			return
		var s := tela.guia.passo() if tela.guia.ligado else GuiaPedido.passo(loja, tela.ticket_atual())
		if not bool(s.get("dentro", false)):
			if erra and tela.bancada.montagem == ["pao"]:
				tela._on_embrulhar()
				checar(tela.bancada.montagem == ["pao"] and tela.guia._aviso.contains("Falta"), "embrulhar cedo: %s" % tela.guia._aviso)
			break
		match str(s["id"]):
			"cortar":
				if not tela.bancada.cortando:
					await _foto("bancada_cortar")
					tela.modo.clicar(tela.modo._na_tela(tela.bancada._faca.position))
			"embrulhar": tela._on_embrulhar()
			"sobra": tela._on_lixo()
			_: await _soltar_na_tela(tela, str(s["ing"]))
		await _s(CLIQUE)
	if is_instance_valid(tela) and loja._tela_aberta == tela:
		tela._on_fechar()
	await _s(0.8)


func _soltar_na_tela(tela: TelaMontagem, ing: String) -> void:
	for p in tela.modo._potes:
		if p["ing"] == ing:
			tela.modo._pegar(tela.modo._potes.find(p))
			await _s(0.4)
			if tela.modo.segurando() == ing:
				tela.modo._soltar_em(tela.modo.alvo_de(ing))
			await _s(0.3)
			return
	checar(false, "não achei o pote de " + ing)


# --- O dia comum, sem professor ----------------------------------------------------------------------------

var _dias: Array = []


func _jogar_ate_fechar() -> void:
	var limite := Time.get_ticks_msec() + 90000
	var maior := 0
	var menor := 1.0
	var aula := ""
	var dia := Jogo.dia
	var visitas_antes: Array = Escola.estado().get("feitas", {}).keys()
	while Time.get_ticks_msec() < limite and Jogo.dia == dia:
		if Jogo.fase == "balanco":
			if loja._tela_aberta is TelaBalanco:
				var tela := loja._tela_aberta as TelaBalanco
				if dia == 1:
					checar(tela.find_child("BilheteFamilia", true, false) != null, "fim do primeiro dia: bilhete da família")
				await _foto("balanco_dia%d" % dia)
				_dias.append({"dia": dia, "atendidos": Jogo.registro["atendidos"], "perdidos": Jogo.registro["perdidos"], "max": maior, "nota": Jogo.registro["notas"].reduce(func(a, b): return a + b, 0.0) / maxf(Jogo.registro["notas"].size(), 1), "paciencia": menor, "duracao": Ritmo.duracao_dia(), "exp": Ritmo.experiencia()})
				resumo.append("dia %d: %s atendidos, %s perdidos, até %d juntos, menor paciência %d%%, dia de %d s, exp %.2f, nota %.1f, caixa R$ %.0f, aula: %s" % [dia, Jogo.registro["atendidos"], Jogo.registro["perdidos"], maior, menor * 100.0,
					Ritmo.duracao_dia(), Ritmo.experiencia(), Jogo.registro["notas"].reduce(func(a, b): return a + b, 0.0) / maxf(Jogo.registro["notas"].size(), 1), Jogo.dinheiro, str(Escola.estado().get("feitas", {}).keys().filter(func(v): return not visitas_antes.has(v)))])
				tela._on_proximo()
			elif loja._tela_aberta is TelaLousa:  # do 2º fechamento em diante você escolhe que dia vai ser amanhã
				await _foto("lousa_dia%d" % dia)
				(loja._tela_aberta as TelaLousa)._on_abrir()
			await _s(1.0)
			continue
		if Jogo.dia != dia:
			break
		if loja.professor() != null:
			aula = loja.professor().quem()
			await _seguir_professor()
			continue
		if debug and dia == 2 and int(loja.tempo_dia / 30.0) != int(_marcas.get("t", -1)):
			_marcas["t"] = int(loja.tempo_dia / 30.0)
			print("    d2 t=%d próxima '%s' clientes %s dinheiros %d mão %s tela %s fase %s" % [loja.tempo_dia, Escola.proxima(loja), loja.clientes.map(func(c): return c.estado), loja.dinheiros.size(), j.segurando.get("tipo", ""), loja.tem_tela_aberta(), Jogo.fase])
		maior = maxi(maior, loja.clientes.filter(func(c): return is_instance_valid(c) and c.estado in ["fila", "balcao", "esperando"]).size())
		for c in loja.clientes:
			if is_instance_valid(c) and c.estado in ["balcao", "fila", "esperando"]:
				menor = minf(menor, c.paciencia / c.paciencia_max)
				var marca := int(floorf(c.paciencia / c.paciencia_max * 4.0))
				if debug and marca < int(_marcas.get(c, 4)):
					_marcas[c] = marca
					print("    t=%d %s %s paciência %d/%d mão %s tickets %d passo %s" % [loja.tempo_dia, c.name, c.estado, c.paciencia, c.paciencia_max, j.segurando.get("tipo", ""), loja.tickets.size(), str(GuiaPedido.passo(loja, loja.tickets[0]).get("id")) if not loja.tickets.is_empty() else "-"])
		if loja._tela_aberta != null and not loja._tela_aberta is TelaMontagem:
			loja.fechar_tela()
			await _s(0.4)
			continue
		await _trabalhar()
	checar(Jogo.dia == dia + 1, "dia %d fechou e virou" % dia)
	if Jogo.dia == dia:
		print("    parou: fase %s, hora %.2f, clientes %s, mão %s, tela %s, mira %s '%s', tickets %d, sujeiras %d, pia %d, passo %s" % [Jogo.fase, loja.fracao_do_dia(), str(loja.clientes.map(func(c): return [c.estado, c.pedido.receita, c.global_position.snappedf(0.1)])), j.segurando, loja._tela_aberta, j.alvo, j.acao_atual, loja.tickets.size(), loja.sujeiras.size(), loja.pia.suja,
			str(GuiaPedido.passo(loja, loja.tickets[0])) if not loja.tickets.is_empty() else "-"])
	for k in 40:  # a folhinha do dia novo espera um toque
		var folha := get_tree().root.find_child("TransicaoDia", true, false) as TransicaoDia
		if folha == null:
			break
		if folha._pode_sair:
			folha._sair()
		await _s(0.4)


## Uma coisa por vez, devagar, na ordem que o jogo ensinou.
func _trabalhar() -> void:
	if Jogo.fase == "fechada":
		for ing in Jogo.estoque_estacao:  # as compras não são o assunto deste teste
			Jogo.estoque_estacao[ing] = maxi(int(Jogo.estoque_estacao[ing]), 20)
		await _fazer(loja.porta)
		if debug:
			print("    abriu dia %d: próxima '%s' dá pra servir %s estoque %s receitas %s" % [Jogo.dia, Escola.proxima(loja), Escola.da_pra_servir("primo", loja), Jogo.estoque_estacao, loja.receitas_possiveis()])
		await _s(0.5)
		return
	var alvo: Node3D = null
	if j.segura("dinheiro"):
		alvo = loja.caixa
	elif j.segura("louca"):
		alvo = loja.pia
	elif j.segura("vassoura"):
		var chao := loja.sujeiras.filter(func(s): return is_instance_valid(s) and not s.eh_mancha())
		alvo = chao[0] if not chao.is_empty() else loja.suporte_vassoura
	elif j.mao_vazia():
		var r: Recepcao = loja.recepcao
		for g: GrupoMesa in r.grupos:  # grupo na porta: chama, leva até a mesa marcada e anota lá
			if g == r.conduzindo:
				alvo = r.melhor_mesa(g)
			elif g.fase == "pedir" or (g.fase == "esperando" and not g.grande_demais and r.melhor_mesa(g) != null):
				alvo = g.lider()
			if alvo != null:
				await _fazer(alvo)
				return
		for c: Cliente in loja.clientes:
			if c.estado == "balcao" and c.chegou() and c.pedido.responsavel == "":
				alvo = c
				break
		if alvo == null:
			for d in loja.dinheiros:
				if is_instance_valid(d):
					alvo = d
	if alvo != null:
		await _fazer(alvo)
		return
	var p: Pedido = null
	for t in loja.tickets:
		if t is Pedido:
			p = t
			break
	if p == null:
		var folga := _arrumacao()
		if folga != null:
			await _fazer(folga)
		else:
			await _s(0.4)
		return
	var dono: Cliente = null
	for c: Cliente in loja.clientes:
		if c.pedido == p:
			dono = c
	var s := GuiaPedido.passo(loja, p, dono)
	if bool(s.get("dentro", false)):
		await _ir_ate(loja.bancada)
		await _s(PENSA)
		j.interagir()
		await _s(0.8)
		var tela := loja._tela_aberta as TelaMontagem
		if tela != null:
			tela._indice_ticket = maxi(loja.tickets.find(p), 0)
			await _na_bancada()
	elif s.get("alvo") is Node3D and not str(s["id"]).begins_with("esperar"):
		await _fazer(s["alvo"])
	else:
		await _s(0.4)


func _arrumacao() -> Node3D:
	for p in loja.pratos_na_mesa:
		if is_instance_valid(p) and p.sujo:
			return p
	if loja.pia.suja > 0:
		return loja.pia
	for s in loja.sujeiras:
		if is_instance_valid(s) and not s.eh_mancha():
			return loja.suporte_vassoura._ganchos.get("vassoura")
	return loja.porta if Jogo.fase == "fechando" and loja.hora_da_limpeza else null


func _fazer(a: Node3D) -> void:
	await _s(PENSA)
	if not is_instance_valid(a):
		return
	await _ir_ate(a)
	if j.acao_atual != "" and not j.acao_atual.begins_with("!"):
		j.interagir()
	await _s(0.4)


# --- Quem já joga ------------------------------------------------------------------------------------------

func _experiente() -> void:
	await _nova(true)
	checar(loja.professor() == null and not Escola.ativa(), "“já sei jogar”: sem professor")
	checar(is_equal_approx(Ritmo.calma(), 1.0) and is_equal_approx(Ritmo.margem_fogo(), 1.0) and not Ritmo.confere(), "e no ritmo cheio desde o primeiro dia")
	checar(not Escola.acompanha(Escola.pedido("mae")), "a mão não aparece na bancada pra quem já sabe")
	# rever uma aula quando quiser
	var ajuda := TelaAjuda.new()
	ajuda.loja = loja
	loja.abrir_tela(ajuda)
	await _s(0.2)
	(ajuda.find_child("AulasFamilia", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	await _foto("ajuda_aulas")
	var bt := ajuda.find_child("Aula_mae", true, false) as Button
	checar(bt != null, "a ajuda guarda as aulas pra rever")
	bt.pressed.emit()
	await _s(0.6)
	get_tree().paused = false
	Jogo.estoque_estacao["carne"] = 0
	checar(not Escola.da_pra_servir("mae", loja), "sem carne a aula espera (o relógio não fica preso)")
	Jogo.estoque_estacao["carne"] = 8
	loja.abrir_loja()
	for k in 40:
		await _s(0.5)
		if loja.professor() != null:
			break
	checar(loja.professor() != null and loja.professor().quem() == "mae", "a mãe volta pra refazer a aula")
	loja.professor().pular_tutorial()
	await _s(0.3)
	checar(loja.professor() == null and loja.find_child("RealceObjeto", true, false) == null, "e dá pra pular no meio")
	loja.free()
	# pular no meio do primeiro dia: continua calmo, sem aula
	await _nova()
	loja.professor().pular_tutorial()
	await _s(0.3)
	checar(Jogo.tutorial_feito and Escola.ativa() and Escola.do_primeiro_dia().is_empty() and Ritmo.max_clientes(4) == 2, "pulou no primeiro dia: sem aulas, mas o movimento continua de iniciante")


# --- Corpo do robô --------------------------------------------------------------------------------------------

func _s(t: float) -> void:
	await get_tree().create_timer(t).timeout


## Para num lugar livre perto do alvo, de frente pra ele, e tenta até a mira pegar (quem não consegue mirar não joga).
func _ir_ate(a: Node3D) -> void:
	var alto := 0.95 if not a is Cliente else 1.2
	if not a is ObjetoLoja and not a is Cliente:
		alto = 0.0
	var p := a.global_position
	var livres: Array = loja.nav.celulas_livres_em(loja.retangulo_lote().grow(-0.35)).filter(func(c):
		var d := Vector2(c.x - p.x, c.z - p.z).length()
		return d > 0.7 and d < 2.6)
	livres.sort_custom(func(m, n): return absf(Vector2(m.x - p.x, m.z - p.z).length() - 1.25) < absf(Vector2(n.x - p.x, n.z - p.z).length() - 1.25))
	for k in mini(livres.size(), 40):
		if not is_instance_valid(a):
			return
		j.global_position = livres[k] + Vector3(0, 0.05, 0)
		for h in [alto, 0.4, 1.1]:
			var v := a.global_position + Vector3(0, h, 0) - (j.global_position + Vector3(0, 1.35, 0))
			j.rotation.y = atan2(-v.x, -v.z)
			j._pitch = atan2(v.y, Vector2(v.x, v.z).length())
			j.camera.rotation.x = j._pitch
			for q in 2:
				await get_tree().physics_frame
			await get_tree().process_frame
			if not is_instance_valid(a):
				return
			if j.alvo == a or (j.alvo != null and a.is_ancestor_of(j.alvo)):
				return
			if j.alvo is Recepcao.AlvoMesa and (j.alvo as Recepcao.AlvoMesa).mesa == a:  # levando um grupo, a mira devolve a mesa por aqui
				return


func _foto(nome: String) -> void:
	if pasta == "" or DisplayServer.get_name() == "headless" or _fotos.has(nome):
		return
	_fotos[nome] = true
	await _s(0.75)
	RenderingServer.render_loop_enabled = true
	for k in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	RenderingServer.render_loop_enabled = false
