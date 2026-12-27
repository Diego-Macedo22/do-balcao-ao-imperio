extends "res://tests/caso.gd"
## O Varal (rede do bairro): cada acontecimento vira post com autor que faz sentido, teto por dia, curtir/responder/publicar, promoção
## com desconto de verdade e freguês que entra pedindo o prato, selfie, boato que perde força, virar o dia, save (novo e antigo) e a tela.
## godot --headless res://tests/teste_social.tscn [-- _nome_da_prova ...]


func provas() -> Array:
	return [_fatos, _autores, _tetos, _curtir_responder, _boatos, _publicar, _dia, _save, _promocao, _visitas, _selfie, _tela, _comandos]


func _limpo(dia := 6) -> void:
	Jogo.novo_jogo("mina", false, "lanchonete", {"preparo": "pronta"})
	Jogo.dia = dia
	Jogo.tutorial_feito = true
	Jogo.receitas_vistas = Dados.ramo(Jogo.ramo)["cardapio"].keys()
	RedeVaral.ensaio.clear()
	RedeVaral.estado()


func _fato(tipo: String, viram: Array = []) -> Dictionary:
	RedeVaral.hoje().merge({"n": 0, "tipos": {}, "autores": []}, true)
	RedeVaral.ensaio["tudo"] = true
	var antes := RedeVaral.posts().size()
	Acontecimentos.registrar(tipo, CmdSocial._dados(tipo), viram)
	RedeVaral.ensaio.erase("tudo")
	return RedeVaral.posts()[0] if RedeVaral.posts().size() > antes else {}


func _texto_ok(t: String) -> bool:
	return t.length() > 2 and not t.contains("{") and not t.begins_with("soc_") and not t.contains("seg_ladrao")


## Todo tipo de fato que o jogo registra, nas três línguas, sem chave crua nem marcador sobrando.
func _fatos() -> void:
	for lingua in ["pt", "en", "es"]:
		Dados.definir_idioma(lingua, false)
		var ruins := []
		for tipo: String in RedeVaral.dados()["fatos"]:
			if tipo == "boato":
				continue
			_limpo()
			for v in RedeVaral._quantas("p_" + tipo):
				var p := _fato(tipo, ["Bia"])
				if p.is_empty() or not _texto_ok(RedeVaral.texto(p)) or not _texto_ok(RedeVaral.nome_autor(p["autor"])):
					ruins.append(tipo)
				for c in p.get("cont", []):
					if not _texto_ok(RedeVaral.frase(c["k"], int(c["v"]))):
						ruins.append(tipo + "/comentário")
			if RedeVaral._quantas("p_" + tipo) == 0:
				ruins.append(tipo + " sem texto")
		for k in ["fogo", "bombeiros", "cobrou", "coracao", "fama"]:
			_limpo()
			Bairro.espalhar(k, {"nome": "Bia"})
			if RedeVaral.posts().is_empty() or not _texto_ok(RedeVaral.texto(RedeVaral.posts()[0])):
				ruins.append("boato " + k)
		for h in ["bom", "ruim", "rival", "papo"]:
			for tom in RedeVaral.TONS:
				for k in ["r_%s_%s" % [h, tom], "a_%s_%s" % [h, tom]]:
					if RedeVaral._quantas(k) == 0:
						ruins.append(k)
			if RedeVaral._quantas("c_" + h) == 0:
				ruins.append("c_" + h)
		checar(ruins.is_empty(), "%s: todo acontecimento vira post legível %s" % [lingua, ruins])
	Dados.definir_idioma("pt", false)
	_limpo()
	Acontecimentos.registrar("furto_desistiu", {"persona": "larica", "nome": "Larica"})
	checar(RedeVaral.posts().is_empty(), "o que ninguém viu não vira post")
	Jogo.dia = 0
	Acontecimentos.registrar("ladrao_pego", {"persona": "larica", "nome": "Larica", "quem": "jogador"})
	checar(RedeVaral.posts().is_empty(), "no Dia 0 a rede fica quieta")


func _autores() -> void:
	_limpo()
	checar(_fato("ladrao_derrubado", ["Bia"])["autor"] == {"t": "gente", "id": "bia"}, "quem viu o ladrão cair é quem conta")
	checar(_fato("veiculo_voou", ["#7"])["autor"] == {"t": "num", "id": "7"}, "freguês sem nome conta como cliente nº 7")
	checar(_fato("furto_evitado")["autor"]["t"] == "viz", "ninguém viu: a vizinhança comenta")
	checar(_fato("bigode_boato")["autor"]["t"] == "big", "boato do Bigode sai de perfil falso")
	checar(_fato("ladrao_devolveu")["autor"] == {"t": "ladrao", "id": CmdSocial.PERSONA}, "o ladrão arrependido fala por si")
	checar(_fato("fiado_pago")["autor"] == {"t": "gente", "id": "bia"}, "quem pagou o fiado é quem conta")
	Bairro.estado()["pessoas"]["fr_9"] = {"v": 3.0, "palavra": 60.0, "deve": 0.0, "fatos": [], "nome": "", "modelo": "cliente_normal"}
	Bairro.batizar("fr_9", "Guardanapo")
	var p: Dictionary = RedeVaral.posts()[0]
	checar(p["autor"]["id"] == "fr_9" and RedeVaral.nome_autor(p["autor"]) == "Guardanapo" and RedeVaral.texto(p).contains("Guardanapo"), "apelidado publica com o apelido")
	Dados.definir_idioma("en", false)
	checar(RedeVaral.texto(p).contains("nickname") or RedeVaral.texto(p).contains("decided"), "trocar o idioma troca o post antigo")
	Dados.definir_idioma("pt", false)


func _tetos() -> void:
	_limpo()
	for k in 40:
		Acontecimentos.registrar("ladrao_pego", {"persona": "larica", "nome": "Larica", "quem": "jogador"}, ["Bia"])
	checar(RedeVaral.posts().size() == 2, "o mesmo assunto não passa de 2 por dia (%d)" % RedeVaral.posts().size())
	for k in 6:
		for tipo: String in RedeVaral.dados()["fatos"]:
			Acontecimentos.registrar(tipo, CmdSocial._dados(tipo), ["Bia"])
	checar(RedeVaral.posts().size() <= 8, "nem num dia maluco passa de 8 posts (%d)" % RedeVaral.posts().size())
	checar(float(RedeVaral.hoje()["seg"]) <= 30.0 and RedeVaral.seguidores() <= 42, "seguidores do dia têm teto (%d)" % RedeVaral.seguidores())
	var vistos := {}
	for k in 3:
		vistos[RedeVaral._vez("p_furto_evitado")] = true
	checar(vistos.size() == 3, "as frases rodam todas antes de repetir")
	for d in 30:
		Jogo.dia += 1
		for tipo in ["ladrao_pego", "bigode_pego", "apelido"]:
			_fato(tipo, ["Bia"])
	checar(RedeVaral.posts().size() == int(RedeVaral.regra("guarda")), "o mural guarda só os últimos %d" % RedeVaral.posts().size())
	RedeVaral.estado().merge({"seguidores": 999999.0, "calor": 1.0}, true)
	RedeVaral.estado()["promo"] = {"dia": Jogo.dia, "loja": Imperio.atual(), "receita": "x_burger", "desc": 30, "gente": 3, "vieram": 0, "dado": 0.0}
	checar(is_equal_approx(RedeVaral.mult_movimento(Imperio.atual()), 1.12), "movimento a mais para em 12%%: %.3f" % RedeVaral.mult_movimento(Imperio.atual()))
	RedeVaral.estado().merge({"seguidores": 0.0, "calor": -1.0, "promo": {}}, true)
	checar(is_equal_approx(RedeVaral.mult_movimento(Imperio.atual()), 0.95), "e a menos, em 5%")
	_limpo()
	checar(is_equal_approx(RedeVaral.mult_movimento(Imperio.atual()), 1.0), "conta nova não mexe em nada")


func _curtir_responder() -> void:
	_limpo()
	var p := _fato("ladrao_derrubado", ["Bia"])
	var antes := Bairro.vinculo("bia")
	RedeVaral.curtir(p["n"])
	RedeVaral.curtir(p["n"])
	checar(is_equal_approx(Bairro.vinculo("bia") - antes, 0.1) and p["curti"], "curtir aproxima um tiquinho, uma vez só")
	var ops := RedeVaral.opcoes(p)
	checar(ops.size() == 3 and ops[0]["texto"] != ops[1]["texto"] and RedeVaral.opcoes(p)[1]["texto"] == ops[1]["texto"], "três tons, frases diferentes e fixas")
	antes = Bairro.vinculo("bia")
	var rep := Jogo.reputacao
	var n_com: int = p["cont"].size()
	checar(RedeVaral.responder(p["n"], "simpatico") and not RedeVaral.responder(p["n"], "engracado"), "responde uma vez")
	checar(Bairro.vinculo("bia") > antes and Jogo.reputacao > rep and p["cont"].size() == n_com + 2, "simpático: vínculo, reputação e a pessoa reage embaixo")
	p = _fato("ladrao_derrubado", ["Bia"])
	antes = Bairro.vinculo("bia")
	RedeVaral.responder(p["n"], "atravessado")
	checar(Bairro.vinculo("bia") < antes, "atravessado: a Bia se ofende")
	var seg := RedeVaral.seguidores()
	p = _fato("furto_evitado")
	RedeVaral.responder(p["n"], "engracado")
	checar(RedeVaral.seguidores() >= seg + 4, "engraçado: seguidores (%d -> %d)" % [seg, RedeVaral.seguidores()])
	Jogo.reputacao = 3.0
	for k in 30:
		RedeVaral.responder(_fato("pancada_inocente")["n"], "simpatico")
	checar(Jogo.reputacao <= 3.051, "nem 30 respostas passam de 0,05 de reputação no dia (%.3f)" % Jogo.reputacao)
	p = _fato("pancada_inocente")
	Jogo.dia += 2
	checar(not RedeVaral.pode_responder(p), "assunto velho não se responde mais")
	Bigode.memoria()["rancor"] = 2
	RedeVaral.responder(_fato("bigode_boato")["n"], "atravessado")
	checar(int(Bigode.memoria()["rancor"]) == 3, "provocar o Bigode dá rancor")
	RedeVaral.responder(_fato("bigode_boato")["n"], "simpatico")
	checar(int(Bigode.memoria()["rancor"]) == 2, "e um café oferecido tira")


func _boatos() -> void:
	_limpo()
	Bairro.espalhar("cobrou", {"nome": "Bia"})
	var b: Dictionary = Bairro.estado()["boatos"][0]
	var mov := float(b["mov"])
	var ate := int(b["ate"])
	var p: Dictionary = RedeVaral.posts()[0]
	checar(p["h"] == "ruim" and p["ref"] == "bai:cobrou", "boato ruim entra no mural como reclamação")
	RedeVaral.responder(p["n"], "simpatico")
	checar(is_equal_approx(float(b["mov"]), mov * 0.4) and int(b["ate"]) == ate - 1, "respondido com calma: %.3f vira %.3f e acaba antes" % [mov, b["mov"]])
	_limpo()
	Bairro.espalhar("cobrou", {"nome": "Bia"})
	b = Bairro.estado()["boatos"][0]
	RedeVaral.responder(RedeVaral.posts()[0]["n"], "atravessado")
	checar(float(b["mov"]) < mov, "respondido atravessado: piora (%.3f)" % float(b["mov"]))
	var pior := RandomNumberGenerator.new()
	var colou := 0
	for k in 60:
		pior.seed = k
		_limpo()
		Bairro.espalhar("cobrou", {"nome": "Bia"})
		RedeVaral.responder(RedeVaral.posts()[0]["n"], "engracado", pior)
		colou += int(float(Bairro.estado()["boatos"][0]["mov"]) > mov + 0.001)
	checar(colou > 20 and colou < 58, "piada com boato é aposta: colou %d de 60" % colou)
	_limpo()
	Bigode.memoria()["boato_ate"] = Jogo.dia + 1
	RedeVaral.responder(_fato("bigode_boato")["n"], "simpatico")
	checar(int(Bigode.memoria()["boato_ate"]) == Jogo.dia, "o boato do Bigode acaba um dia antes")
	Jogo.rival = {"aberto": 3, "jogada": "boato"}
	var antes := DiaEspecial.mult_paciencia()
	RedeVaral._daqui("rival_boato", RedeVaral._bigode())
	RedeVaral.responder(RedeVaral.posts()[0]["n"], "engracado")
	checar(DiaEspecial.mult_paciencia() > antes, "a jogada do boato pega pela metade (%.2f -> %.2f)" % [antes, DiaEspecial.mult_paciencia()])


func _publicar() -> void:
	_limpo()
	checar(RedeVaral.motivo("foto") == "soc_nao_prato" and RedeVaral.motivo("rival") == "soc_nao_rival" and RedeVaral.motivo("obrigado") == "soc_nao_obrigado", "sem prato, sem rival, sem freguês: diz o porquê")
	Jogo.registro["clientes"] = [{"nome": "Bia", "receita": "x_burger", "nota": 4.9}, {"nome": "#2", "receita": "x_salada", "nota": 2.0}]
	checar(RedeVaral.pratos_de_hoje().keys() == ["x_burger"], "só dá pra fotografar o que saiu bem hoje")
	var seg := RedeVaral.seguidores()
	checar(RedeVaral.publicar("foto", {"receita": "x_salada"}).is_empty() and not RedeVaral.publicar("foto", {"receita": "x_burger"}).is_empty(), "foto do prato publicada")
	checar(RedeVaral.seguidores() > seg and RedeVaral.estado()["visitas"].size() == 1, "seguidores e alguém que vem por causa da foto")
	checar(RedeVaral.novas() == 0, "o que é seu não conta como novidade")
	var v := Bairro.vinculo("bia")
	var p := RedeVaral.publicar("obrigado")
	checar(RedeVaral.texto(p).contains("Bia") and Bairro.vinculo("bia") > v, "agradece quem veio, pelo nome")
	checar(RedeVaral.motivo("loja") == "soc_nao_limite" and RedeVaral.publicar("loja").is_empty(), "duas publicações por dia")
	_limpo()
	Jogo.rival = {"aberto": 3, "jogada": "normal"}
	p = RedeVaral.publicar("rival", {"tom": "engracado"})
	checar(p["cont"].size() == 1 and p["cont"][0]["autor"]["t"] == "big" and p["resp"] == "engracado", "recado pro rival: o perfil falso responde")
	checar(RedeVaral.publicar("promo", {"receita": "x_burger", "desc": 95}).is_empty(), "desconto inventado não entra")


func _dia() -> void:
	_limpo()
	RedeVaral.estado()["calor"] = 0.8
	Jogo.registro["clientes"] = [{"nome": "#1", "receita": "x_burger", "nota": 4.9}, {"nome": "#2", "receita": "x_burger", "nota": 4.5}, {"nome": "#3", "receita": "x_burger", "nota": 4.2}]
	RedeVaral.publicar("promo", {"receita": "x_burger", "desc": 20})
	var com := Jogo.preco_receita("x_burger")
	var seg := RedeVaral.seguidores()
	Jogo.fechar_dia({"contas": 0.0})
	checar(RedeVaral.promo().is_empty() and Jogo.preco_receita("x_burger") > com, "a promoção acaba com o dia e o preço volta")
	checar(float(RedeVaral.estado()["calor"]) < 0.6, "a rua esfria de um dia pro outro (%.2f)" % float(RedeVaral.estado()["calor"]))
	checar(RedeVaral.posts().any(func(p): return p["tipo"] == "alta" and int(p["dia"]) == Jogo.dia and p["a"]["receita"] == "x_burger"), "o prato que mais saiu é assunto de manhã")
	checar(RedeVaral.seguidores() >= seg, "ninguém perde seguidor por não publicar")
	for d in 10:
		Jogo.fechar_dia({"contas": 0.0})
	checar(RedeVaral.seguidores() >= seg and absf(float(RedeVaral.estado()["calor"])) < 0.2, "dez dias quieto: nada cai, tudo volta ao normal")
	Jogo.evento_dia = {"tipo": "chuva"}
	Jogo.rival = {"aberto": 3, "jogada": "promocao"}
	RedeVaral.hoje().merge({"n": 0, "tipos": {}}, true)
	RedeVaral.novo_dia()
	var tipos := RedeVaral.posts().slice(0, 2).map(func(p): return p["tipo"])
	checar(tipos.has("chuva") and tipos.has("rival_promocao"), "chuva e promoção do rival viram assunto (%s)" % [tipos])


func _save() -> void:
	_limpo()
	_fato("ladrao_derrubado", ["Bia"])
	RedeVaral.publicar("promo", {"receita": "x_burger", "desc": 10})
	RedeVaral.visita("curioso", Jogo.dia, 2)
	var textos := RedeVaral.posts().map(RedeVaral.texto)
	var preco := Jogo.preco_receita("x_burger")
	Jogo.salvar()
	Jogo.extras = {}
	Jogo.carregar()
	checar(RedeVaral.posts().map(RedeVaral.texto) == textos and is_equal_approx(Jogo.preco_receita("x_burger"), preco) and RedeVaral.estado()["visitas"].size() == 2, "o save guarda mural, promoção e visitas")
	checar(RedeVaral.responder(int(RedeVaral.posts().filter(func(p): return p["autor"]["t"] != "loja")[0]["n"]), "simpatico"), "e dá pra responder depois de carregar")
	for k in 200:
		_fato("ladrao_derrubado", ["Bia"])
	checar(JSON.stringify(RedeVaral.estado()).length() < 24000, "cheio, ocupa %d letras no save" % JSON.stringify(RedeVaral.estado()).length())
	Jogo.extras.erase("social")
	Jogo.salvar()
	Jogo.carregar()
	checar(RedeVaral.novas() == 0 and is_equal_approx(RedeVaral.mult_movimento(Imperio.atual()), 1.0) and RedeVaral.promo().is_empty(), "save antigo abre sem a rede")
	Jogo.fechar_dia({"contas": 0.0})
	checar(Jogo.extras.has("social"), "e ela começa no dia seguinte")


# --- Na loja de verdade -----------------------------------------------------------------------------

func _loja() -> Loja:
	var loja := await nova_loja()
	Jogo.dia = 6
	Jogo.reputacao = 3.5
	Jogo.receitas_vistas = Dados.ramo(Jogo.ramo)["cardapio"].keys()
	Bairro.estado()
	RedeVaral.ensaio.clear()
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	return loja


## Entra gente até alguém vir pela rede. {} se ninguém veio.
func _da_rede(loja: Loja) -> Cliente:
	for k in 25:
		RedeVaral.ensaio["visita"] = true
		loja._novo_cliente()
		loja._proximo_cliente = 9999.0
		var c: Cliente = loja.clientes[-1]
		if c.pedido.has_meta("varal"):
			RedeVaral.ensaio.clear()
			return c
	RedeVaral.ensaio.clear()
	return null


func _servir(c: Cliente) -> void:
	c.estado = "esperando"
	c.pedido.viagem = false
	c.pedido.extra = ""
	c.paciencia = c.paciencia_max
	var lanche := {"tipo": "lanche", "ingredientes": c.pedido.esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"], "fritas": "ponto" if c.pedido.fritas else "", "bebida": c.pedido.bebida}
	c.receber_lanche(lanche, 1.0)


func _promocao() -> void:
	var loja := await _loja()
	var r := str(loja.receitas_pra_pedir().filter(Cardapio.ativo)[0])
	var cheio := Jogo.preco_receita(r)
	var ritmo := Jogo.intervalo_clientes()
	RedeVaral.publicar("promo", {"receita": r, "desc": 30})
	checar(is_equal_approx(Jogo.preco_receita(r), snappedf(cheio * 0.7, 0.5)), "o preço cai de verdade: %.2f -> %.2f" % [cheio, Jogo.preco_receita(r)])
	checar(Jogo.intervalo_clientes() < ritmo, "e vem um pouco mais de gente (%.1f s -> %.1f s)" % [ritmo, Jogo.intervalo_clientes()])
	var c := await _da_rede(loja)
	checar(c != null and c.pedido.receita == r, "entra um freguês pedindo o prato da promoção")
	if c == null:
		return
	checar(["f_promo_1", "f_promo_2", "f_promo_3"].any(func(k): return c.pedido.fala.begins_with(Dados.t("soc_" + k))) and c.pedido.fala.length() > 30, "e ele conta que viu na rede: “%s”" % c.pedido.fala)
	_servir(c)
	checar(float(RedeVaral.promo()["dado"]) > 0.0, "o desconto dado fica na conta (R$ %.2f)" % float(RedeVaral.promo()["dado"]))
	if float(c.avaliacao.get("nota_final", 0.0)) >= 4.0:
		checar(RedeVaral.posts().any(func(p): return p["tipo"] == "promo_veio" and p["autor"]["id"] == str(c.numero)), "bem servido, ele publica")
	else:
		checar(false, "nota do lanche certo devia ser alta (%s)" % c.avaliacao)
	var gente := int(RedeVaral.promo()["gente"])
	for k in 30:
		RedeVaral.ensaio["visita"] = true
		RedeVaral.quem_vem(loja._rng, [r])
	checar(int(RedeVaral.promo()["vieram"]) == gente and gente <= 10, "não passa de %d pessoas" % gente)
	checar(RedeVaral.quem_vem(loja._rng, ["outra"]).is_empty(), "sem o ingrediente, ninguém vem pedir")


func _visitas() -> void:
	var loja := await _loja()
	_fato("veiculo_voou", ["Bia"])
	var c := await _da_rede(loja)
	checar(c != null and c.pedido.get_meta("varal") == "curioso", "moto voou, alguém vem ver de perto: “%s”" % (c.pedido.fala if c != null else ""))
	RedeVaral.estado()["visitas"] = []
	var p := _fato("pancada_inocente")
	RedeVaral.responder(p["n"], "simpatico")
	checar((await _da_rede(loja)) == null, "quem reclamou não volta no mesmo dia")
	Jogo.dia += 1
	c = await _da_rede(loja)
	checar(c != null and c.pedido.get_meta("varal") == "desculpa", "volta no dia seguinte dar outra chance")


func _selfie() -> void:
	var loja := await _loja()
	loja._novo_cliente()
	var c: Cliente = loja.clientes[-1]
	c.global_position = loja.ponto_pedido
	c._rota.clear()
	RedeVaral.hoje()["selfie"] = 0
	RedeVaral.ensaio["selfie"] = true
	_servir(c)
	var antes := RedeVaral.posts().filter(func(p): return p["tipo"] == "selfie").size()
	checar(antes == 0, "a foto não vai pro mural antes do clique")
	checar(await ate(func(): return is_instance_valid(c) and c.has_node("Selfie"), 6.0), "ele levanta o celular (nota %.1f)" % float(c.avaliacao.get("nota_final", 0.0)))
	checar(await ate(func(): return RedeVaral.posts().any(func(p): return p["tipo"] == "selfie"), 5.0), "o flash pisca e a selfie vai pro mural")


# --- A tela -----------------------------------------------------------------------------------------

func _b(pc: TelaComputador, nome: String) -> Button:
	for n in pc.find_children(nome, "Button", true, false):
		var p: Node = n
		while p != null and p != pc and not p.is_queued_for_deletion():
			p = p.get_parent()
		if p == pc:
			return n
	return null


func _toca(pc: TelaComputador, nome: String) -> bool:
	var b := _b(pc, nome)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	await esperar(0.08)
	return true


func _tela() -> void:
	var loja := await _loja()
	Jogo.registro["clientes"] = [{"nome": "Bia", "receita": "x_burger", "nota": 4.9}]
	RedeVaral.ler()
	_fato("ladrao_derrubado", ["Bia"])
	_fato("bigode_boato")
	var pc := TelaComputador.new()
	pc.loja = loja
	loja.abrir_tela(pc)
	await esperar(0.3)
	var selo := pc.find_child("Icone_varal", true, false).get_node("Selo") as Label
	checar(selo.visible and selo.text == "2", "o ícone mostra 2 novidades")
	pc.abrir_app("varal")
	await esperar(0.2)
	checar(not selo.visible and RedeVaral.novas() == 0, "abriu, leu: o número some")
	var n := int(RedeVaral.posts()[0]["n"])
	checar(await _toca(pc, "Curtir%d" % n) and bool(RedeVaral.post(n)["curti"]), "curtir")
	checar(await _toca(pc, "Responder%d" % n) and _b(pc, "Tom_simpatico") != null and _b(pc, "Tom_engracado") != null and _b(pc, "Tom_atravessado") != null, "responder abre os três tons")
	checar(_b(pc, "Tom_simpatico").size.y >= 56.0 and _b(pc, "Curtir%d" % n).size.y >= 56.0, "botões do tamanho do dedo")
	checar(await _toca(pc, "Tom_engracado") and RedeVaral.post(n)["resp"] == "engracado" and _b(pc, "Responder%d" % n) == null, "respondido")
	checar(await _toca(pc, "Pub_promo"), "abre a promoção")
	var r := str(RedeVaral.pratos(loja)[0])
	checar(await _toca(pc, "Prato_" + r) and await _toca(pc, "Desc_20") and await _toca(pc, "PublicarPromo"), "prato, desconto e publicar")
	checar(int(RedeVaral.promo().get("desc", 0)) == 20 and RedeVaral.posts().any(func(p): return p["tipo"] == "meu_promo"), "a promoção está no ar")
	checar(_b(pc, "Pub_promo").disabled, "e não dá pra fazer outra hoje")
	checar(await _toca(pc, "Pub_foto") and await _toca(pc, "Prato_x_burger") and RedeVaral.posts()[0]["tipo"] == "meu_foto", "foto do prato pela tela")
	pc._mostrar_aba("navegador")
	AppNavegador.ir(pc, "rede")
	await esperar(0.1)
	checar(pc.find_child("Mural*", true, false) != null, "o site da rede na Janelinha é o mesmo mural")
	loja.fechar_tela()
	get_tree().paused = false
	await esperar(0.1)
	Jogo.ramo = "lanchonete"


func _comandos() -> void:
	var loja := await _loja()
	var l := CmdSocial.comandos(loja)
	checar(l.size() == 8 and l.all(func(c): return Dados.textos.has(c["nome"])), "8 comandos com nome")
	checar((l[0]["opcoes"] as Callable).call().all(func(o): return _texto_ok(str(o[0]))), "a lista de acontecimentos é legível")
	CmdSocial.promo(loja)
	checar(loja.clientes.any(func(c): return is_instance_valid(c) and c.pedido.get_meta("varal", "") == "promo"), "comando da promoção: o freguês entra")
	CmdSocial.boato()
	checar(RedeVaral.posts()[0]["tipo"] == "boato", "comando do boato")
	CmdSocial.abrir(loja)
	await esperar(0.2)
	checar(loja.get_tree().root.find_child("Janela_varal", true, false) != null, "comando abre o aplicativo")
	loja.fechar_tela()
	get_tree().paused = false
