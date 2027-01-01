class_name CmdRobotica
extends RefCounted
## Mod Menu: a oficina de robôs. Peças, robô pronto, qualquer prova ou rival na hora, a marca, o convite e a porta do clube.


static func comandos(loja: Loja) -> Array:
	var tem := Jogo.ramo == Robotica.RAMO
	return [
		{"id": "robotica", "cat": "minigames", "icone": "acao_moldar", "nome": "lab_robotica", "fecha": true, "se": tem, "opcoes": func(): return TelaRobotica.ABAS.map(func(a): return [Dados.t("rob_aba_" + str(a)), "acao_moldar", abrir.bind(loja, a)])},
		{"id": "robo_prova", "cat": "minigames", "icone": "acao_moldar", "nome": "lab_robo_prova", "fecha": true, "se": tem, "opcoes": func(): return TelaRobotica.PROVAS.map(func(p): return [Dados.t("rob_prova_" + str(p)), "acao_moldar", func(): prova(loja, p)])},
		{"id": "robo_rival", "cat": "minigames", "icone": "conquista_freguesia", "nome": "lab_robo_rival", "fecha": true, "se": tem, "opcoes": func(): return rivais(loja)},
		{"id": "robo_pecas", "cat": "economia", "icone": "acao_moldar", "nome": "lab_robo_pecas", "se": tem, "opcoes": func(): return [
			[Dados.t("lab_robo_todas"), "acao_moldar", func(): dar(Robotica.comuns() + Robotica.raras())], [Dados.t("lab_robo_raras"), "estrela", func(): dar(Robotica.raras())]]},
		{"id": "robo_marca", "cat": "progressao", "icone": "estrela", "nome": "lab_robo_marca", "se": tem, "acao": func(): Robotica.falar_da_marca(60)},
		{"id": "robo_convite", "cat": "progressao", "icone": "cadeado", "nome": "lab_robo_convite", "se": tem, "acao": Robotica.convidar},
		{"id": "robo_porta", "cat": "mundo", "icone": "icone_mapa", "nome": "lab_robo_porta", "fecha": true, "se": tem and loja.cidade != null, "acao": func(): ir(loja, Sucatas.porta_da_arena())},
		{"id": "robo_sucata", "cat": "mundo", "icone": "icone_mapa", "nome": "lab_robo_sucata", "fecha": true, "se": tem and loja.cidade != null, "acao": func():
			Robotica.dar_kit()
			Robotica.sucatas_de_hoje()["pegas"] = []
			ir(loja, Sucatas.lugares()[0])},
	]


static func dar(ids: Array) -> void:
	Robotica.dar_kit()
	for m: String in ids:
		Robotica.guardar(m, 1.0)


static func abrir(loja: Loja, aba: String) -> TelaRobotica:
	if aba == "clube":
		Robotica.achar_clube()
	var t := TelaRobotica.new()
	t.loja = loja
	t.bancada = loja.bancada_servico("robo_brinquedo")
	t.aba = aba
	loja.abrir_tela(t)
	return t


## Um robô inteiro na mão, pra disputar sem montar.
static func pronto(t: TelaRobotica) -> void:
	if Robotica.completo(t.robo):
		return
	for m: String in ["roda_grande", "motor_passo", "eng_simples", "bat_litio", "placa_dupla", "cabo_flex", "car_plastico", "sen_ultra", "braco_garra"]:
		Robotica.encaixar(t.robo, Robotica.guardar(m, 1.0))


static func prova(loja: Loja, p: String) -> void:
	var t := abrir(loja, "provas")
	pronto(t)
	t.testar(p)


static func rivais(loja: Loja) -> Array:
	var r := []
	for p: String in TelaRobotica.LIGAS:
		for d: Dictionary in Robotica.rivais(p):
			r.append(["%s · %s" % [Dados.t("rob_prova_" + p), d["quem"]], "conquista_freguesia", func(): disputar(loja, p, d)])
	for d: Dictionary in Robotica.degraus():
		r.append(["%s · %s" % [Dados.t("rob_aba_clube"), d["quem"]], "estrela", func(): disputar(loja, str(d["provas"][0]), d)])
	return r


static func disputar(loja: Loja, p: String, d: Dictionary) -> void:
	var t := abrir(loja, "provas")
	pronto(t)
	t._disputa = {"tipo": "teste", "prova": p}
	t._jogar(p, d, d.has("id"))


static func ir(loja: Loja, p: Array) -> void:
	if not p.is_empty():
		CmdMundo.levar(loja, Missoes.lugar(p) + Vector3(1.8, 0, 1.8))
