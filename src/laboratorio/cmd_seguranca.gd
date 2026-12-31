class_name CmdSeguranca
extends RefCounted
## Mod Menu: ladrões, arruaceiros, o Seu Bigode, o vigia e os equipamentos, na hora (Seguranca).


static func comandos(loja: Loja) -> Array:
	return [
		{"id": "seg_ladrao", "cat": "npcs", "icone": "alerta", "nome": "lab_seg_ladrao", "fecha": true, "opcoes": func():
			return (Seguranca.cfg()["ladroes"] as Dictionary).keys().map(func(p): return [Dados.t("seg_ladrao_" + str(p)), "alerta", func(): _aberta(loja); loja.seguranca.chamar_ladrao(p)])},
		{"id": "seg_arruaceiro", "cat": "npcs", "icone": "alerta", "nome": "lab_seg_arruaceiro", "fecha": true, "acao": func(): _aberta(loja); loja.seguranca.chamar_arruaceiro()},
		{"id": "seg_bigode", "cat": "npcs", "icone": "alerta", "nome": "lab_seg_bigode", "fecha": true, "opcoes": func():
			return (Bigode.cfg()["planos"] as Dictionary).keys().map(func(p): return [Dados.t("lab_seg_plano_" + str(p)), "alerta", func(): _aberta(loja); loja.seguranca.chamar_bigode(p)])},
		{"id": "bg_ponta", "cat": "npcs", "icone": "alerta", "nome": "lab_bg_ponta", "fecha": true, "opcoes": func():
			return (Bigode.cfg()["pontas"] as Dictionary).keys().map(func(p): return [str(p).capitalize(), "alerta", func(): _aberta(loja); loja.seguranca.chamar_ponta(p)])},
		{"id": "bg_estrago", "cat": "npcs", "icone": "alerta", "nome": "lab_bg_estrago", "fecha": true, "opcoes": func():
			return (Bigode.cfg()["estragos"] as Dictionary).keys().map(func(p): return [str(p).capitalize(), "alerta", func(): _aberta(loja); EstragoBigode.por(loja, p)])},
		{"id": "bg_golpe", "cat": "npcs", "icone": "alerta", "nome": "lab_bg_golpe", "fecha": true, "opcoes": func():
			return (Bigode.cfg()["golpes"] as Dictionary).keys().map(func(p): return [Dados.t("bg_g_%s_nome" % p), "alerta", func(): _aberta(loja); loja.seguranca.chamar_golpe(p)])},
		{"id": "bg_fase", "cat": "npcs", "icone": "alerta", "nome": "lab_bg_fase", "opcoes": func():
			return ["inimigo", "rival", "respeito"].map(func(f): return [Dados.t("lab_bg_fase_" + f), "certo", func(): Bigode.memoria()["respeito"] = int(Bigode.cfg()["respeito"].get(f, 0))])},
		{"id": "seg_devolve", "cat": "npcs", "icone": "moeda", "nome": "lab_seg_devolve", "fecha": true, "acao": func():
			_aberta(loja)
			loja.seguranca.gente.append(Arrependido.entrar(loja, {"persona": "larica", "valor": 20.0, "coisa": Dados.t("seg_saque_lanche")}))},
		{"id": "seg_vigia", "cat": "npcs", "icone": "certo", "nome": "lab_seg_vigia", "fecha": true, "acao": func(): contratar(loja), "se": Jogo.do_cargo("vigia").is_empty()},
		{"id": "seg_kit", "cat": "construcao", "icone": "grupo_seguranca", "nome": "lab_seg_kit", "fecha": true, "acao": func(): kit(loja)},
		{"id": "seg_pifar", "cat": "eventos", "icone": "alerta", "nome": "lab_seg_pifar", "fecha": true, "acao": func(): pifar(loja)},
		{"id": "seg_copia", "cat": "eventos", "icone": "livro_receitas", "nome": "lab_seg_copia", "fecha": true, "acao": func(): copia(loja)},
		{"id": "arr_kit", "cat": "personagem", "icone": "vassoura", "nome": "lab_arr_kit", "fecha": true, "acao": func(): coisas(loja)},
	]


static func _aberta(loja: Loja) -> void:
	if Jogo.fase == "fechada":
		loja.abrir_loja()


static func contratar(loja: Loja) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var f := Jogo.gerar_candidato(rng, "vigia")
	Jogo.funcionarios.append(f)
	loja._criar_funcionario(f)


## Câmera e alarme na parede do fundo do salão, a antena na porta.
static func kit(loja: Loja) -> void:
	var p := loja.porta_entrada
	var l := loja.retangulo_lote()
	for d: Array in [["camera_seguranca", Vector3(l.position.x + 0.3, 0, l.end.y - 1.6), 90.0], ["alarme_loja", Vector3(l.end.x - 0.25, 0, l.end.y - 1.6), -90.0], ["antena_porta", Vector3(p.x, 0, p.z - 0.55), 0.0]]:
		if Seguranca.equipamentos(d[0], false).is_empty():
			var e := {"id": d[0], "pos": [d[1].x, d[1].y, d[1].z], "giro": d[2]}
			(loja.layout["pecas"] as Array).append(e)
			loja.colocar_peca(e)
	loja.layout_mudou()


static func pifar(loja: Loja) -> void:
	for e: Dictionary in Seguranca.equipamentos():
		if (Seguranca.cfg()["equipamento"][str(e["id"])] as Dictionary).has("dura"):
			e["pifou"] = true
	loja.seguranca._atualizar_pecas()


static func copia(loja: Loja) -> void:
	var c: Dictionary = Dados.ramo(Jogo.ramo).get("cardapio", {})
	if c.is_empty():
		return
	if not DiaEspecial.rival_aberto():
		Jogo.rival = {"jogada": "normal"}
		loja._montar_rival()
	(Bigode.memoria()["copias"] as Array).append({"receita": c.keys()[0], "ate": Jogo.dia + 3})
	if loja.rival != null:
		loja.rival.atualizar()


static func coisas(loja: Loja) -> void:
	var base := loja.jogador.global_position
	for i in 4:
		ItemSolto.largar(loja, {"tipo": "carne", "ponto": "cru", "ingrediente": "carne"}, [Arremessaveis.visual({"tipo": "carne", "ponto": "cru", "ingrediente": "carne"})], base + Vector3(-0.6 + i * 0.4, 0, 0.9), 0.0)
