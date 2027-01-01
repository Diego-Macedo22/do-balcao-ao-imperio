extends "res://tests/caso.gd"
## Equipamentos de trabalho: bandejas de andares, aspirador e melhorias das motos.
## godot --headless --fixed-fps 60 res://tests/teste_equipamentos.tscn [-- _prova ...]


func provas() -> Array:
	return [_bandejas]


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
