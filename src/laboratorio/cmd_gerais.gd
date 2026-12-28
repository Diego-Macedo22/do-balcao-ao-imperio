class_name CmdGerais
extends RefCounted
## Mod Menu: personagem, dinheiro e progressão.


static func comandos(loja: Loja) -> Array:
	return [
		{"id": "veloz", "cat": "personagem", "icone": "lab_veloz", "nome": "lab_veloz", "fecha": true,
			"acao": func(): _ritmo(loja, 1.0 if loja.jogador.turbo > 1.0 else 2.4)},
		{"id": "fantasma", "cat": "personagem", "icone": "lab_fantasma", "nome": "lab_fantasma", "fecha": true, "acao": func(): _fantasma(loja)},
		{"id": "maos", "cat": "personagem", "icone": "mao_gesto", "nome": "lab_maos", "acao": func():
			loja.jogador.esvaziar_mao()
			loja.jogador.esvaziar_mao_caixas()},
		{"id": "personagem", "cat": "personagem", "icone": "chapeu_chef", "nome": "lab_personagem", "opcoes": func(): return ["mina", "masculino"].map(func(p):
			return [Dados.t("personagem_" + p), "chapeu_chef", func():
				Jogo.personagem = p
				Laboratorio.recarregar(loja)])},
		{"id": "chapeu", "cat": "personagem", "icone": "chapeu_coroa", "nome": "lab_chapeu", "opcoes": func(): return Dados.progressao.get("chapeus", []).map(func(c):
			return [Dados.t("chapeu_" + str(c["id"])), "chapeu_" + str(c["id"]), func(): Jogo.chapeu = str(c["id"])])},
		{"id": "mil", "cat": "economia", "icone": "lab_dinheiro", "nome": "lab_mil", "acao": func(): Jogo.receber(1000.0, "aporte")},
		{"id": "cem_mil", "cat": "economia", "icone": "lab_dinheiro", "nome": "lab_cem_mil", "acao": func(): Jogo.receber(100000.0, "aporte")},
		{"id": "sem_dinheiro", "cat": "economia", "icone": "moeda", "nome": "lab_sem_dinheiro", "acao": func(): Jogo.dinheiro = 0.0},
		{"id": "dividas", "cat": "economia", "icone": "certo", "nome": "lab_dividas", "acao": func():
			for e in Banco.emprestimos().duplicate():
				Banco.lancar("aporte", Banco.valor_pra_quitar(e))
				Banco.quitar(e)},
		{"id": "estoque", "cat": "economia", "icone": "estoque_cheio", "nome": "lab_estoque", "acao": func(): encher(loja)},
		{"id": "nivel_mais", "cat": "progressao", "icone": "lab_nivel", "nome": "lab_nivel_mais", "acao": func(): nivel(Jogo.nivel + 1)},
		{"id": "nivel_max", "cat": "progressao", "icone": "lab_nivel", "nome": "lab_nivel_max", "acao": func(): nivel(99)},
		{"id": "nivel_um", "cat": "progressao", "icone": "estrela_vazia", "nome": "lab_nivel_um", "acao": func(): nivel(1)},
		{"id": "receitas", "cat": "progressao", "icone": "livro_receitas", "nome": "lab_receitas", "se": not Negocio.atual().eh_varejo(), "acao": func():
			ModoTeste.equipar(loja)
			ModoTeste.encher()},
		{"id": "setores", "cat": "progressao", "icone": "app_mercadoria", "nome": "lab_setores", "se": Negocio.atual().eh_varejo(), "acao": func():
			Mercadoria.estado()["setores"] = (Mercadoria.dados()["setores"] as Dictionary).keys()
			Eventos.imperio_mudou.emit()},
		{"id": "reputacao", "cat": "progressao", "icone": "estrela", "nome": "lab_reputacao", "opcoes": func(): return [1.0, 3.0, 5.0].map(func(n):
			return [Dados.t("lab_estrelas", {"n": int(n)}), "estrela", func():
				Jogo.reputacao = n
				Eventos.reputacao_mudou.emit(n)])},
	]


static func _ritmo(loja: Loja, v: float) -> void:
	loja.jogador.turbo = v
	Eventos.avisar(Dados.t("lab_veloz_sim" if v > 1.0 else "lab_veloz_nao"), "bom")


## Atravessa paredes e móveis (o chão continua).
static func _fantasma(loja: Loja) -> void:
	var j := loja.jogador
	if not j.has_meta("mascara"):
		j.set_meta("mascara", j.collision_mask)
		j.collision_mask = 0
		j.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	else:
		j.collision_mask = int(j.get_meta("mascara"))
		j.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
		j.remove_meta("mascara")
	Eventos.avisar(Dados.t("lab_fantasma_sim" if j.has_meta("mascara") else "lab_fantasma_nao"), "bom")


static func nivel(n: int) -> void:
	n = clampi(n, 1, (Dados.progressao.get("niveis", [0]) as Array).size())
	Jogo.xp = Jogo.xp_do_nivel(n)
	Jogo.nivel = n
	Progressao.conferir_obra()
	Eventos.xp_mudou.emit(Jogo.xp, n)
	Eventos.imperio_mudou.emit()
	Eventos.avisar(Dados.t("lab_nivel", {"n": n}), "bom")


static func encher(loja: Loja) -> void:
	if not Negocio.atual().eh_varejo():
		ModoTeste.encher()
		return
	Mercadoria.recolher()
	Mercadoria.estado()["verba_inicial"] = 9000.0
	(Negocio.atual() as NegocioVarejo).preparar_unidade()
