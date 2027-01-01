class_name CmdOficina
extends RefCounted
## Mod Menu: a bancada de serviço. Qualquer serviço, minijogo solto (fácil ou no nível de mestre) e cliente de bancada na hora.


static func comandos(loja: Loja) -> Array:
	var tem := not Servicos.do_ramo().is_empty()
	var ids := Servicos.do_ramo().keys()
	var prova := "cosplay" if Jogo.ramo == "geek" else "moda"
	var provador := ids.any(PedidoEstilo.eh)
	return [
		{"id": "prov_pedido", "cat": "minigames", "icone": "acao_moldar", "nome": "lab_prov_pedido", "fecha": true, "se": provador, "opcoes": func(): return PedidoEstilo.banco(prova).keys().map(func(q):
			return [Dados.t("%s_%s_%s" % ["cos" if prova == "cosplay" else "mod", q, "quem" if prova == "cosplay" else "nome"]), "acao_moldar", func():
				var t := Servicos.criar("montar_cosplay" if prova == "cosplay" else "montar_look")
				t["estilo"] = PedidoEstilo.avulso(t["id"], -1, q)
				jogar(loja, t)])},
		{"id": "prov_acervo", "cat": "progressao", "icone": "estrela", "nome": "lab_prov_acervo", "se": provador, "acao": func():
			for c in Estilo.colecoes(prova):
				Estilo.estado()["colecoes"][c] = Jogo.dia
			Estilo.estado()["feitos"][prova] = maxi(Estilo.feitos(prova), 30)},
		{"id": "prov_limpar", "cat": "progressao", "icone": "estrela", "nome": "lab_prov_limpar", "se": provador, "acao": func(): Jogo.extras.erase("estilo")},
		{"id": "servico", "cat": "minigames", "icone": "acao_moldar", "nome": "lab_servico", "fecha": true, "se": tem, "opcoes": func(): return ids.map(func(id):
			return [Servicos.nome(id), Servicos.icone(id), func(): jogar(loja, Servicos.criar(id))])},
		{"id": "minijogo", "cat": "minigames", "icone": "acao_moldar", "nome": "lab_minijogo", "fecha": true, "se": tem, "opcoes": func(): return soltos(loja, 0.0)},
		{"id": "minijogo_dif", "cat": "minigames", "icone": "acao_moldar", "nome": "lab_minijogo_dif", "fecha": true, "se": tem, "opcoes": func(): return soltos(loja, 1.0)},
		{"id": "cliente_servico", "cat": "npcs", "icone": "chapeu_bone", "nome": "lab_cliente_servico", "se": tem, "opcoes": func(): return ids.filter(func(id): return not Servicos.servico(id)["quem"] in ["encomenda", "vitrine", "casa"]).map(func(id):
			return [Servicos.nome(id), Servicos.icone(id), func(): chamar(loja, id)])},
		{"id": "pratica", "cat": "progressao", "icone": "estrela", "nome": "lab_pratica", "se": tem, "opcoes": func(): return [
			[Dados.t("lab_pratica_max"), "estrela", func():
				for id in ids:
					Servicos.estado()["feitos"][id] = 20],
			[Dados.t("lab_pratica_zero"), "estrela", func(): Servicos.estado()["feitos"] = {}]]},
		{"id": "kits_higiene", "cat": "economia", "icone": "sv_esterilizar", "nome": "lab_kits", "se": Jogo.ramo == "salao", "opcoes": func(): return [
			[Dados.t("lab_kits_usados"), "sv_esterilizar", func(): Higiene.estado().merge({"limpos": 0, "usados": Higiene.TOTAL}, true)],
			[Dados.t("lab_kits_limpos"), "sv_esterilizar", func(): Higiene.estado().merge({"limpos": Higiene.TOTAL, "usados": 0}, true)]]},
		{"id": "usado", "cat": "economia", "icone": "acao_moldar", "nome": "lab_usado", "se": tem, "acao": func():
			for id in ids:
				if Servicos.servico(id)["quem"] == "usado":
					Servicos.guardar_usado("sv_%s_item" % id, 120.0)
					return},
	]


## Um passo de cada tipo que os serviços do ramo usam, sem o resto do serviço em volta.
static func soltos(loja: Loja, dif: float) -> Array:
	var vistos := {}
	var r: Array = []
	for id: String in Servicos.do_ramo():
		var t := Servicos.criar(id, dif)
		for p: Array in t["passos"]:
			if vistos.has(p[0]):
				continue
			vistos[p[0]] = true
			var um := t.duplicate()
			um["passos"] = [p]
			r.append([Dados.t("mini_of_" + str(p[0])), "acao_moldar", func(): jogar(loja, um)])
	return r


## A bancada da loja; se ainda não tem, põe uma no primeiro canto em que couber.
static func bancada(loja: Loja, servico := "") -> BancadaServico:
	var b: BancadaServico = loja.bancada_servico(servico)
	if b != null:
		return b
	var p := loja.ponto_livre_perto(Vector3(1.5, 0, 1.0))
	Jogo.layout["pecas"].append({"id": Servicos.estacao_de(servico) if servico != "" else "bancada_servico", "pos": [snappedf(p.x, 0.1), 0, snappedf(p.z, 0.1)]})
	Eventos.avisar(Dados.t("lab_sem_bancada"), "bom")
	Laboratorio.recarregar(loja)
	return null


static func jogar(loja: Loja, trabalho: Dictionary) -> void:
	var b := bancada(loja, str(trabalho.get("id", "")))
	if b != null:
		b.abrir(null, trabalho)


static func chamar(loja: Loja, id: String) -> void:
	if bancada(loja, id) == null:
		return
	if Jogo.fase != "aberta":
		loja.abrir_loja()
	loja.proximo_servico = id
	loja._novo_cliente()
