class_name CmdCorreios
extends RefCounted
## Mod Menu dos correios: chamar cada tipo de freguês, encher as gaiolas, liberar rotas e aparelhos, adiantar a viagem,
## encomendas especiais, etiquetas erradas e a carga da van.


static func comandos(loja: Loja) -> Array:
	var l := loja as LojaCorreios
	var se := l != null
	return [
		{"id": "correio_mini", "cat": "minigames", "icone": "pacote_correio", "nome": "lab_cor_mini", "se": se, "fecha": true, "opcoes": func():
			return ["pesar", "medir", "caixa", "bolha", "fita", "etiqueta", "carimbo", "furos", "gelo", "lacre"].map(func(m): return [Dados.t("mini_cor_" + m), "pacote_correio", func(): _treinar(l, m)])},
		{"id": "correio_enviar", "cat": "npcs", "icone": "pacote_correio", "nome": "lab_cor_enviar", "se": se, "fecha": true, "opcoes": func():
			return Correio.cfg()["conteudos"].keys().map(func(c): return [Dados.t("cor_cont_" + str(c)), "pacote_correio", func(): _chega(l, "enviar", str(c))])},
		{"id": "correio_retirar", "cat": "npcs", "icone": "ramo_correios", "nome": "lab_cor_retirar", "se": se, "fecha": true, "acao": func(): _chega(l, "retirar")},
		{"id": "correio_rastrear", "cat": "npcs", "icone": "app_correio", "nome": "lab_cor_rastrear", "se": se, "fecha": true, "acao": func():
			if Correio.perguntavel(l._rng).is_empty():
				Correio.anotar(Correio.sortear(l._rng, "meias").merged({"id": 1}), "ok")
			_chega(l, "rastrear")},
		{"id": "correio_etiqueta", "cat": "eventos", "icone": "setor_papelaria", "nome": "lab_cor_etiqueta", "se": se, "acao": func():
			for e in ["num", "cep", "nome"]:
				var p := Correio.receber(Correio.sortear(l._rng, "livros"))
				p.merge({"duvida": true, "erro": e}, true)
				l.por_no_balcao(p, l.balcao_de(null))},
		{"id": "correio_especiais", "cat": "eventos", "icone": "pacote_correio", "nome": "lab_cor_especiais", "se": se, "acao": func():
			for c in ["caracol", "sorvete", "tapete", "mala"]:
				l.por_no_balcao(Correio.receber(Correio.sortear(l._rng, c)), l.balcao_de(null))},
		{"id": "correio_carga", "cat": "eventos", "icone": "app_correio", "nome": "lab_cor_carga", "se": se, "acao": func():
			for i in Correio.cabe_na_van():
				var p := Correio.receber(Correio.sortear(l._rng))
				Correio.embalar(p, p["tam"], p["fragil"], "bom", p["destino"])
				Correio.por(p, "van", p["destino"])},
		{"id": "correio_volume", "cat": "eventos", "icone": "pacote_correio", "nome": "lab_vol_chega", "se": se, "fecha": true, "opcoes": func():
			return Volume.todos().map(func(c): return [Dados.t("cor_cont_" + str(c)), "pacote_correio", func(): l.por_no_balcao(Correio.receber(Correio.sortear(l._rng, str(c), "bairro")), null)])},
		{"id": "correio_volumes_prontos", "cat": "eventos", "icone": "app_correio", "nome": "lab_vol_pronta", "se": se, "acao": func():
			for c in ["sofa", "geladeira"]:
				var p := Correio.receber(Correio.sortear(l._rng, c, "bairro"))
				p.merge({"etapa": "pronto", "selo": "bairro", "protege": 1.0, "cinta": 1.0, "avaliado": true, "postos": range((Volume.item(p)["pontos"] as Array).size())}, true)
				if Volume.cabe(p):
					l.van.carregar({"tipo": "volume", "id": p["id"]})
				else:
					l.por_no_balcao(p, null)},
		{"id": "correio_chegadas", "cat": "eventos", "icone": "setor_embalagens", "nome": "lab_cor_chegadas", "se": se, "acao": func():
			for i in 3:
				Correio.por(Correio.chegar(l._rng), "chao", "", Correio.lugar_na_calcada(Correio.em("chao").size()))},
		{"id": "correio_gaiolas", "cat": "eventos", "icone": "pacote_correio", "nome": "lab_cor_gaiolas", "se": se, "acao": func(): encher(l._rng)},
		{"id": "correio_tudo", "cat": "progressao", "icone": "app_correio", "nome": "lab_cor_tudo", "se": se, "acao": func():
			Correio.estado()["rotas"] = Correio.destinos().keys()
			Correio.estado()["equip"] = (Correio.cfg()["equipamentos"] as Dictionary).keys()
			Correio.estado()["veiculo"] = "furgao"},
		{"id": "correio_voltar", "cat": "eventos", "icone": "relogio", "nome": "lab_cor_voltar", "se": se, "acao": func(): l.van.novo_dia()},
	]


## Um trabalho de mão avulso, com um pacote de mentira: não cobra nem guarda nada.
static func _treinar(l: LojaCorreios, passo: String) -> void:
	var mesas: Array = l.com_papel("embalar")
	var b := l.balcao_de(null)
	if l.tem_tela_aberta() or (b == null if passo in TelaCorreio.DO_BALCAO else mesas.is_empty()):
		return
	var t := TelaCorreio.new()
	t.loja = l
	t.movel = b.palco_movel() if passo in TelaCorreio.DO_BALCAO else mesas[0]
	t.pacote = Correio.sortear(l._rng, {"furos": "caracol", "gelo": "sorvete", "lacre": "mala"}.get(passo, "bule"))
	if passo == "etiqueta":
		t.pacote.merge({"id": l._rng.randi() % 500, "erro": ["num", "cep", "nome", "cidade"].pick_random()}, true)
	if passo in ["fita", "carimbo"]:
		t.pacote["caixa"] = t.pacote["tam"]
	t.passos = [passo]
	t.ao_fim = func(_fez: Dictionary, _notas: Array): pass
	l.abrir_tela(t)


static func _chega(l: LojaCorreios, motivo: String, cont := "") -> void:
	if Jogo.fase == "fechada":
		l.abrir_loja()
	if motivo == "retirar" and not Correio.pacotes().values().any(func(p): return p["etapa"] == "chegada" and not p.has("dono")):
		Correio.por(Correio.chegar(l._rng), "chao", "", Correio.lugar_na_calcada(Correio.em("chao").size()))
	l.proximo_motivo = motivo
	l.proximo_conteudo = cont
	l._novo_cliente()


## Dois pacotes prontos em cada gaiola que existe.
static func encher(rng: RandomNumberGenerator, n := 2) -> void:
	for d in Correio.rotas():
		for i in n:
			var p := Correio.receber(Correio.sortear(rng, "", d))
			p.merge({"etapa": "pronto", "caixa": p["tam"], "bolha": p["fragil"], "fita": "bom", "selo": d, "nota": 4.5}, true)
			Correio.por(p, "gaiola", d)
