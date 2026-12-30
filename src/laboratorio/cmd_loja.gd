class_name CmdLoja
extends RefCounted
## Mod Menu: construção, negócios, clientes e o andamento do dia.

const HORAS := {"lab_manha": 0.02, "lab_meio_dia": 0.35, "lab_tarde": 0.75, "lab_noite": 0.97}


static func comandos(loja: Loja) -> Array:
	var varejo := Negocio.atual().eh_varejo()
	return [
		{"id": "obra", "cat": "construcao", "icone": "grupo_obra", "nome": "lab_obra", "fecha": true, "acao": func():
			loja.fechar_tela()
			loja.abrir_obra()},
		{"id": "obras_todas", "cat": "construcao", "icone": "certo", "nome": "lab_obras_todas", "acao": func():
			var cfg: Dictionary = Dados.cfg("demo_imperio", {})
			Jogo.obra = {"feitas": cfg.get("obra_feitas", []).duplicate(), "liberados": cfg.get("obra_liberados", []).duplicate()}},
		{"id": "tamanho", "cat": "construcao", "icone": "aumentar", "nome": "lab_tamanho", "opcoes": func(): return [0, 1, 2].map(func(a):
			return [Dados.t("lab_tamanho_%d" % a), "aumentar", func():
				loja.guardar_soltos()
				if varejo:
					Mercadoria.recolher()
				Jogo.layout = Jogo.layout_ampliado(a)
				Laboratorio.recarregar(loja)])},
		{"id": "terrenos", "cat": "construcao", "icone": "icone_mapa", "nome": "lab_terrenos", "acao": func():
			var n := 0
			for t: String in Imperio.terrenos():
				if Imperio.situacao(t) == "livre" and not Imperio.eh_praia(t) and n < 3:
					Imperio.meus_terrenos()[t] = {"dia": Jogo.dia, "preco": float(Imperio.terreno(t)["preco"]), "obra": {}}
					n += 1
			Eventos.imperio_mudou.emit()},
		{"id": "ramo", "cat": "negocios", "icone": "app_vendas", "nome": "lab_ramo", "fecha": true, "opcoes": func(): return Negocio.todos(true).map(func(r):
			return [Negocio.de(r).nome(), str(Negocio.de(r).dados.get("icone", "")), func(): Laboratorio.ir_pro_ramo(loja, r)])},
		{"id": "filial", "cat": "negocios", "icone": "app_vendas", "nome": "lab_filial", "opcoes": func(): return Negocio.todos(true).map(func(r):
			return [Negocio.de(r).nome(), str(Negocio.de(r).dados.get("icone", "")), func(): _filial(r)])},
		{"id": "computador", "cat": "negocios", "icone": "app_mercadoria", "nome": "lab_computador", "fecha": true, "acao": func(): loja.abrir_computador()},
		{"id": "abrir", "cat": "negocios", "icone": "certo", "nome": "lab_abrir", "fecha": true, "se": Jogo.fase == "fechada", "acao": func(): loja.abrir_loja()},
		{"id": "fechar", "cat": "negocios", "icone": "relogio", "nome": "lab_fechar", "fecha": true, "se": Jogo.fase == "aberta", "acao": func(): loja.encerrar_dia()},
		{"id": "contratar", "cat": "npcs", "icone": "chapeu_bone", "nome": "lab_contratar", "opcoes": func(): return Negocio.atual().cargos().map(func(c):
			return [Dados.t("funcao_" + str(c)), "chapeu_bone", func(): contratar(str(c))])},
		{"id": "equipe", "cat": "npcs", "icone": "chapeu_bone", "nome": "lab_equipe", "acao": func():
			for c: String in Negocio.atual().cargos():
				if not Jogo.funcionarios.any(func(f): return str(f["funcao"]) == c):
					contratar(c)},
		{"id": "sem_equipe", "cat": "npcs", "icone": "fechar", "nome": "lab_sem_equipe", "acao": func():
			for f in Jogo.funcionarios.duplicate():
				Jogo.demitir(f)},
		{"id": "cliente", "cat": "npcs", "icone": "paciencia", "nome": "lab_cliente", "fecha": true, "acao": func(): cliente(loja)},
		{"id": "fixo", "cat": "npcs", "icone": "conquista_freguesia", "nome": "lab_fixo", "fecha": true, "se": not varejo, "opcoes": func(): return ClientesFixos.lista().map(func(f):
			return [str(f.get("nome", "")), "conquista_freguesia", func():
				loja.proximo_fixo = str(f["id"])
				cliente(loja)])},
		{"id": "perfil", "cat": "npcs", "icone": "conquista_freguesia", "nome": "lab_perfil", "fecha": true, "se": varejo, "opcoes": func(): return (Mercadoria.dados().get("perfis", {}) as Dictionary).keys().map(func(k):
			return [Dados.t("vperfil_" + str(k)), "conquista_freguesia", func():
				loja.set("proximo_perfil", str(k))
				cliente(loja)])},
		{"id": "grupo", "cat": "npcs", "icone": "paciencia", "nome": "lab_grupo", "fecha": true, "se": not varejo, "opcoes": func(): return [2, 3, 4, 5, 6, 8].map(func(n):
			return [Dados.t("lab_grupo_n", {"n": n}), "paciencia", func():
				_abrir(loja)
				if loja.recepcao.chegar(n, loja._rng) == null:
					Eventos.avisar(Dados.t("gr_nao_cabem", {"n": n}), "info")])},
		{"id": "vip", "cat": "npcs", "icone": "conquista_freguesia", "nome": "lab_vip", "fecha": true, "se": not varejo, "opcoes": func(): return (GrupoMesa.regra_vip("perfis", {}) as Dictionary).keys().map(func(k):
			return [Dados.t("gr_vip_" + str(k)), "conquista_freguesia", func():
				_abrir(loja)
				if loja.recepcao.chegar_vip(str(k), loja._rng) == null:
					Eventos.avisar(Dados.t("gr_nao_cabem", {"n": GrupoMesa.regra_vip("perfis", {})[k].size()}), "info")])},
		{"id": "drive", "cat": "npcs", "icone": "bloquinho", "nome": "lab_drive", "fecha": true, "se": not varejo and loja.drive.ativo(), "acao": func():
			_abrir(loja)
			loja.drive.chegar()},
		{"id": "drive_instalar", "cat": "construcao", "icone": "novo", "nome": "lab_drive_instalar", "fecha": true, "se": not varejo and not loja.drive.tem(), "acao": func():
			var m := loja.drive.motivo_instalar()
			if m != "":
				Eventos.avisar(Dados.t(m), "ruim")
				return
			Jogo.dinheiro += DriveThru.preco()
			loja.drive.instalar(true)},
		{"id": "encher", "cat": "npcs", "icone": "chapeu_bone", "nome": "lab_encher", "fecha": true, "acao": func():
			_abrir(loja)
			for k in maxi(loja.max_clientes() - loja.clientes.size(), 0):
				loja._novo_cliente()},
		{"id": "sujar", "cat": "npcs", "icone": "esfregao", "nome": "lab_sujar", "fecha": true, "acao": func():
			for k in 5:
				loja.criar_sujeira()},
		{"id": "dia_especial", "cat": "eventos", "icone": "alerta", "nome": "lab_dia_especial", "fecha": true, "se": not varejo, "opcoes": func(): return DiaEspecial.EVENTOS.map(func(e):
			return [Dados.t("lab_ev_" + str(e)), "alerta", func():
				Jogo.evento_dia = {"tipo": e}
				if e == "festival" and not loja.receitas_possiveis().is_empty():
					Jogo.evento_dia["receita"] = str(loja.receitas_possiveis()[0])
				if e == "critico":
					loja._critico_vem = true
					cliente(loja)
				Eventos.avisar(Dados.t("lab_ev_" + str(e)), "bom")])},
		{"id": "fiscal", "cat": "eventos", "icone": "bloquinho", "nome": "lab_fiscal", "fecha": true, "se": not varejo, "acao": func():
			_abrir(loja)
			loja.chamar_fiscal()},
		{"id": "hora", "cat": "mundo", "icone": "relogio", "nome": "lab_hora", "fecha": true, "opcoes": func(): return HORAS.keys().map(func(h):
			return [Dados.t(h), "relogio", func(): loja.tempo_dia = float(HORAS[h]) * Ritmo.duracao_dia()])},
		{"id": "fps", "cat": "mundo", "icone": "lab_fps", "nome": "lab_fps", "fecha": true, "acao": func(): Jogo.mostrar_desempenho = not Jogo.mostrar_desempenho},
	]


static func _abrir(loja: Loja) -> void:
	if Jogo.fase == "fechada":
		loja.abrir_loja()


static func cliente(loja: Loja) -> void:
	_abrir(loja)
	loja._novo_cliente()


static func contratar(cargo: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	Jogo.contratar(Jogo.gerar_candidato(rng, cargo))


static func _filial(ramo: String) -> void:
	var t := Laboratorio.lote_livre(ramo)
	if t != "":
		Imperio.montar_demo(t, str(Negocio.de(ramo).portes()[0]))
		Eventos.avisar(Dados.t("lab_filial_feita", {"nome": Imperio.nome(t)}), "bom")
		return
	Eventos.avisar(Dados.t("lab_sem_terreno"), "ruim")
