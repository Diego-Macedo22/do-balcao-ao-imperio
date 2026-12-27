class_name CmdBairro
extends RefCounted
## Mod Menu: cada situação do bairro na hora, sem esperar os dias passarem (Bairro).

const QUEM := "bruno"  # quem faz o papel quando ainda não tem ninguém devendo


static func comandos(loja: Loja) -> Array:
	var r := []
	for c: Array in [["fiado", "moeda", func(): fiado(loja)], ["pagar", "moeda", func(): devedor(loja, "paga")], ["adiar", "relogio", func(): devedor(loja, "adia")],
			["calote", "alerta", func(): calote(loja)], ["volta", "moeda", func(): devedor(loja, "volta")], ["rosto", "conquista_freguesia", func(): rosto(loja)],
			["sempre", "bloquinho", func(): sempre(loja)], ["amigo", "paciencia", func(): amigo(loja)], ["caderninho", "coisa_caderno", func(): Caderninho.abrir(loja)]]:
		r.append({"id": "bairro_" + c[0], "cat": "npcs", "icone": c[1], "nome": "bai_lab_" + c[0], "acao": c[2], "fecha": true, "se": Bairro.ligado()})
	r.append({"id": "bairro_boato", "cat": "npcs", "icone": "app_vendas", "nome": "bai_lab_boato", "se": Bairro.ligado(), "opcoes": func():
		return Bairro.dados()["boatos"].keys().filter(func(k): return k != "_doc").map(func(k): return [Dados.t("bai_boato_" + str(k), {"nome": Bairro.nome(QUEM)}), "alerta", func(): boato(k)])})
	r.append({"id": "bairro_fama", "cat": "npcs", "icone": "estrela", "nome": "bai_lab_fama", "se": Bairro.ligado(), "opcoes": func():
		return Bairro.EIXOS.map(func(k): return [Dados.t("bai_fama_" + str(k)), "estrela", func(): fama(k)])})
	return r


## Esta pessoa entra agora pela porta.
static func _chega(loja: Loja, id: String) -> void:
	if Jogo.fase == "fechada":
		loja.abrir_loja()
	loja.proximo_fixo = id
	loja._novo_cliente()


## Alguém devendo que não está na loja: quem já deve, ou o Bruno com uma conta nova.
static func _devedor(loja: Loja) -> String:
	var aqui := loja.clientes.filter(func(c): return is_instance_valid(c)).map(func(c): return str(c.fixo.get("id", "")))
	for id in Bairro.devedores():
		if not aqui.has(id):
			return id
	var livre := QUEM
	for f in ClientesFixos.lista():
		if not aqui.has(str(f["id"])) and aqui.has(livre):
			livre = str(f["id"])
	Bairro.mudar_vinculo(livre, 4.0)
	Bairro.pessoa(livre).merge({"deve": 18.0, "desde": maxi(Jogo.dia - 3, 0), "vence": Jogo.dia, "fiados": 1}, true)
	return livre


static func fiado(loja: Loja) -> void:
	Bairro.ensaio["fiado"] = true
	Bairro.mudar_vinculo(QUEM, 4.0)
	if float(Bairro.pessoa(QUEM)["deve"]) > 0.0:
		Bairro._limpar_conta(QUEM)
	_chega(loja, QUEM)


static func devedor(loja: Loja, vem: String) -> void:
	var id := _devedor(loja)
	Bairro.pessoa(id).merge({"vem": vem, "sumido_ate": 0, "perdido": false, "cobrado": -1}, true)
	_chega(loja, id)


static func calote(loja: Loja) -> void:
	var id := _devedor(loja)
	Bairro.pessoa(id).merge({"vem": "", "atrasou": true, "sumido_ate": Jogo.dia + 3}, true)
	Acontecimentos.registrar("fiado_calote", {"quem": id, "nome": Bairro.nome(id), "valor": float(Bairro.pessoa(id)["deve"])})
	if Jogo.fase == "fechada":
		loja.abrir_loja()
	Fujao.passar(loja, id)


static func rosto(loja: Loja) -> void:
	var id := "fr_%d" % int(Bairro.estado()["proximo"])
	Bairro.estado()["proximo"] = int(Bairro.estado()["proximo"]) + 1
	var usados: Array = ClientesFixos.lista().map(func(f): return str(f["modelo"])) + Bairro.estado()["pessoas"].values().map(func(p): return str(p.get("modelo", "")))
	var livres := Cliente.modelos_do_tipo("normal").filter(func(m): return not usados.has(m))
	Bairro.estado()["pessoas"][id] = {"v": 1.0, "palavra": 60.0, "deve": 0.0, "fatos": [], "nome": "", "modelo": str((livres if not livres.is_empty() else ["cliente_normal"])[0]),
		"pistas": ["chuva", "combo"], "pedido": {}, "volta": Jogo.dia}
	Jogo.fixos[id] = {"visitas": 1, "dia": Jogo.dia - 1, "ultima_nota": 4.5}
	Bairro.ensaio["rosto"] = true
	_chega(loja, id)


static func sempre(loja: Loja) -> void:
	Bairro.ensaio["sempre"] = true
	var p := Bairro.pessoa(QUEM)
	var receita := str(loja.receitas_pra_pedir()[0])
	# um pedido que os fixos fariam: o favorito dele, do jeito que esta loja consegue fazer
	var q := ClientesFixos.pedido(ClientesFixos.por_id(QUEM), Dados.ramo(Jogo.ramo), loja._rng, loja.fritadeira != null, [receita], loja.sabores_disponiveis(), false)
	p.merge({"pedido": Bairro._guardar(q), "vem": ""}, true)
	Bairro.ensaio["costume"] = true
	_chega(loja, QUEM)


static func amigo(loja: Loja) -> void:
	Bairro.pessoa(QUEM).merge({"v": 6.6, "amigo": false}, true)
	_chega(loja, QUEM)


static func boato(k: String) -> void:
	Bairro.espalhar(k, {"quem": QUEM, "nome": Bairro.nome(QUEM)})
	Bairro.estado()["boatos"][-1]["de"] = Jogo.dia
	Bairro.hoje().erase("fogo")


static func fama(k: String) -> void:
	Bairro.estado()["titulo"] = k
	Bairro.estado()["fama"][k] = 80.0
