extends "res://tests/caso.gd"
## Equipamentos de trabalho: bandejas de andares, aspirador e melhorias das motos.
## godot --headless --fixed-fps 60 res://tests/teste_equipamentos.tscn [-- _prova ...]


func provas() -> Array:
	return [_bandejas, _aspirador, _zelador_aspira]


func _bandejas() -> void:
	for id in ["bandeja_dupla", "bandeja_tripla"]:
		for k in ["eq_", "eqd_"]:
			checar(Dados.t(k + id) != k + id, "%s%s tem texto" % [k, id])
		var m := Ferramentas.modelo(id)
		checar(m.find_children("*", "MeshInstance3D", true, false).size() >= 4, "foto da " + id)
		m.free()
	var loja := await nova_loja("lanchonete", 12)
	Jogo.nivel = 30
	Jogo.xp = Jogo.xp_do_nivel(30)
	Jogo.dinheiro = 9000.0
	var j := loja.jogador
	for caso in [["", 1], ["bandeja_dupla", 2], ["bandeja_tripla", 3]]:
		if caso[0] != "":
			checar(Jogo.desbloquear("equipamento", caso[0]), "compra a " + str(caso[0]))
			await esperar(0.1)
		var n: int = caso[1]
		checar(Bandeja.maximo() == 3 * n, "%d andar(es): cabem %d" % [n, 3 * n])
		loja.suporte_vassoura.pegar(j, "bandeja_garcom")
		checar(j.segura("bandeja"), "pega a bandeja no lugar dela")
		for i in 3 * n:
			checar(j.bandeja_com_espaco(), "cabe o %dº" % (i + 1))
			j.receber_lanche({"tipo": "lanche", "ingredientes": ["pao", "carne"], "pontos_carne": ["ponto"], "numero": i + 1})
		checar(not j.bandeja_com_espaco() and not Bandeja.cabe(j.segurando["itens"], {"tipo": "lanche"}), "e não cabe mais nenhum")
		checar(j.lanche_da_bandeja(3 * n, true).get("numero", 0) == 3 * n, "entrega o do andar de cima")
		var antes := Jogo.equipamentos.duplicate()
		j.soltar_item()
		await esperar(0.4)
		var no: ItemSolto = null
		for s in loja.get_children():
			if s is ItemSolto and not s.is_queued_for_deletion():
				no = s
		checar(no != null and no.eh_bandeja() and (no.item["itens"] as Array).size() == 3 * n - 1, "largada cheia, guarda tudo")
		if no != null:
			no.interagir(j)
			checar(j.segura("bandeja") and (j.segurando["itens"] as Array).size() == 3 * n - 1, "e volta pra mão com tudo")
		j.segurando["itens"].clear()
		loja.suporte_vassoura.interagir(j)
		checar(j.mao_vazia() and antes == Jogo.equipamentos, "guardou")
	# o save leva as bandejas
	Jogo.salvar()
	Jogo.equipamentos.clear()
	Jogo.carregar()
	checar(Bandeja.maximo() == 9, "o save guarda a bandeja tripla")


func _suja(loja: Loja, tipo: String, onde: Vector3) -> Sujeira:
	var s := Sujeira.new()
	loja.add_child(s)
	s.preparar(loja, tipo)
	s.global_position = onde
	loja.sujeiras.append(s)
	return s


func _aspirador() -> void:
	var loja := await nova_loja("lanchonete", 12)
	var j := loja.jogador
	loja.sujeiras.clear()
	checar(not loja.suporte_vassoura._ganchos.has("aspirador"), "antes de comprar, não aparece no canto")
	checar(Jogo.desbloquear("equipamento", "aspirador"), "compra nas Melhorias")
	await esperar(0.2)
	checar(loja.suporte_vassoura._ganchos.has("aspirador"), "chega no canto da limpeza")
	loja.suporte_vassoura.pegar(j, "aspirador")
	var a := Aspirador.do_jogador(j)
	checar(a != null and not a.ligado, "na mão, desligado")
	j.global_position = loja.ponto_pedido + loja.frente_balcao * 1.2
	j.look_at(j.global_position + loja.frente_balcao)
	await esperar(0.2)
	var s := _suja(loja, "sujeira", a.boca())
	await esperar(1.5)
	checar(loja.sujeiras.has(s), "desligado não limpa nada")
	s.interagir(j)
	checar(a.ligado, "o botão de ação liga")
	var xp := Jogo.xp
	var t := await _ate_s(func(): return not loja.sujeiras.has(s), 4.0)
	checar(t < 1.2 and a.po() == 1, "ligado, a sujeira some pela boca (%.1f s)" % t)
	checar(Jogo.xp > xp, "e vale a experiência de quem varre")
	var m := _suja(loja, "mancha", a.boca())
	checar(m.acao(j).begins_with("!"), "mancha: " + m.acao(j))
	await esperar(1.5)
	checar(loja.sujeiras.has(m), "mancha não sai com ele")
	loja.sujeiras.erase(m)
	m.queue_free()
	var longe := _suja(loja, "sujeira", a.boca() - j.global_basis.z * 2.2)
	await esperar(1.2)
	checar(loja.sujeiras.has(longe), "longe da boca, não puxa: tem que andar até lá")
	Input.action_press("mover_frente")
	await _ate_s(func(): return not loja.sujeiras.has(longe), 4.0)
	Input.action_release("mover_frente")
	checar(not loja.sujeiras.has(longe), "passando por cima, vai")
	for i in Aspirador.CABE - 2:
		var x := _suja(loja, "sujeira", a.boca())
		await _ate_s(func(): return not loja.sujeiras.has(x), 4.0)
	checar(a.cheio() and not a.ligado, "encheu: para sozinho (%d)" % a.po())
	a.alternar()
	checar(not a.ligado and a.acao().begins_with("!"), "cheio não liga: " + a.acao())
	# guardar e pegar de novo não esvazia
	loja.suporte_vassoura.interagir(j)
	loja.suporte_vassoura.pegar(j, "aspirador")
	a = Aspirador.do_jogador(j)
	checar(a.cheio(), "guardar não esvazia o copo")
	j.soltar_item()
	checar(j.mao_vazia() and not loja.suporte_vassoura.fora.has("aspirador"), "largar devolve pro canto")
	loja.suporte_vassoura.pegar(j, "aspirador")
	a = Aspirador.do_jogador(j)
	checar(a.cheio(), "e continua cheio")
	var lx: Lixeira = loja.lixeira
	var tinha := lx.itens
	checar(lx.acao(j) == Dados.t("asp_esvaziar", {"n": Aspirador.CABE, "t": Aspirador.CABE}), "na lixeira: " + lx.acao(j))
	lx.interagir(j)
	checar(a.po() == 0 and lx.itens == tinha + 1, "esvaziou na lixeira")
	checar(lx.acao(j) == "", "vazio, a lixeira não pede nada")
	a.alternar()
	checar(a.ligado, "e liga de novo")
	loja.suporte_vassoura.interagir(j)
	checar(j.mao_vazia(), "guardado")
	# parado no canto, ninguém limpa: não é robô
	var n := _suja(loja, "sujeira", loja.suporte_vassoura.global_position + Vector3(0, 0, 0.5))
	await esperar(3.0)
	checar(loja.sujeiras.has(n), "no canto, ele não limpa sozinho")
	loja.queue_free()
	await esperar(0.1)
	var vj := await nova_loja("roupas", 20)
	Jogo.equipamentos.append("aspirador")
	vj.suporte_vassoura.atualizar()
	vj.suporte_vassoura.pegar(vj.jogador, "aspirador")
	checar(vj.jogador.segura("aspirador"), "serve também na loja de prateleira")
	if not vj.pecas.any(func(o): return o is Lixeira):
		vj.jogador.segurando["po"] = Aspirador.CABE
		vj.suporte_vassoura.interagir(vj.jogador)
		vj.suporte_vassoura.pegar(vj.jogador, "aspirador")
		checar(Aspirador.do_jogador(vj.jogador).po() == 0, "sem lixeira na casa, esvazia no canto da limpeza")


func _ate_s(f: Callable, limite: float) -> float:
	var t := 0.0
	while t < limite and not f.call():
		await get_tree().physics_frame
		t += 1.0 / 60.0
	return t


func _zelador_aspira() -> void:
	var tempos: Array[float] = []
	for com in [false, true]:
		var loja := await nova_loja("lanchonete", 12)
		loja.sujeiras.clear()
		if com:
			Jogo.equipamentos.append("aspirador")
			loja.suporte_vassoura.atualizar()
		seed(5)
		var cand := Jogo.gerar_candidato(RandomNumberGenerator.new(), "zelador")
		cand["trait"] = "cantor"
		Jogo.contratar(cand)
		await esperar(0.3)
		var z: Ajudante = loja.funcionarios_nos[0]
		var s := _suja(loja, "sujeira", z.global_position + Vector3(0.9, 0, 0))
		var usou := [false]
		await _ate_s(func(): return z.estado == "varrendo", 20.0)
		var t := await _ate_s(func():
			usou[0] = usou[0] or z._na_mao_id["direito"] == "aspirador"
			return not loja.sujeiras.has(s), 20.0)
		tempos.append(t)
		checar(not loja.sujeiras.has(s) and usou[0] == com, "zelador %s: %.1f s" % ["com o aspirador" if com else "com a vassoura", t])
		await esperar(0.3)
		checar(z._na_mao_id["direito"] == "vassoura", "depois volta pra vassoura")
		loja.queue_free()
		await esperar(0.1)
	checar(tempos[1] < tempos[0], "o zelador limpa mais rápido com ele")
